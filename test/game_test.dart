import 'package:dart_scorer/game/engine.dart';
import 'package:dart_scorer/game/models.dart';
import 'package:dart_scorer/services/online.dart';
import 'package:dart_scorer/services/stats.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const t20 = Throw(20, 3), s20 = Throw(20), miss = Throw.miss;

MatchConfig cfg(
  GameMode mode, {
  int start = 501,
  InRule inRule = InRule.single,
  OutRule out = OutRule.double,
  int legs = 1,
  int players = 2,
}) => MatchConfig(
  mode: mode,
  players: List.generate(players, (i) => 'P$i'),
  startScore: start,
  inRule: inRule,
  outRule: out,
  legs: legs,
  killerNumbers: const [1, 2, 3],
  hammerTargets: const [20, 19, 18, 17, 16, 15, 12, 25],
);

void main() {
  test('9-Darter gewinnt 501 Double Out', () {
    final m = Match(cfg(GameMode.x01, players: 1), const [
      t20, t20, t20, t20, t20, t20, t20, Throw(19, 3), Throw(12, 2), //
    ]);
    expect(m.winners, [0]);
    expect(m.player.stats.s180, 2);
    expect(m.player.stats.highestCheckout, 141);
    expect(m.player.stats.checkouts, 1);
  });

  test('Double In zählt erst ab einem Double', () {
    final m = Match(cfg(GameMode.x01, inRule: InRule.double), const [
      t20,
      Throw(10, 2),
      s20,
    ]);
    expect(m.players[0].score, 461);
  });

  test('Ausstiegsregeln', () {
    int rest(OutRule out, Throw last) => Match(
      cfg(GameMode.x01, start: 120, out: out, players: 1),
      [t20, last],
    ).players[0].score;
    Match play(OutRule out, Throw last) =>
        Match(cfg(GameMode.x01, start: 120, out: out, players: 1), [t20, t20]);
    expect(play(OutRule.double, t20).finished, false); // Triple: überworfen
    expect(play(OutRule.double, t20).players[0].score, 120);
    expect(play(OutRule.master, t20).finished, true);
    expect(play(OutRule.single, t20).finished, true);
    // Rest 1 ist bei Double Out überworfen, bei Single Out erlaubt.
    final one = cfg(GameMode.x01, start: 21, players: 1);
    expect(Match(one, const [s20]).players[0].score, 21);
    expect(rest(OutRule.single, s20), 40);
  });

  test('Legs: Startspieler wechselt', () {
    final m = Match(cfg(GameMode.x01, start: 40, legs: 2), const [
      Throw(20, 2),
    ]);
    expect(m.players[0].legsWon, 1);
    expect(m.current, 1);
    expect(m.players[0].score, 40);
  });

  test('Cricket: schließen und punkten', () {
    final m = Match(cfg(GameMode.cricket), const [t20, t20, miss]);
    expect(m.players[0].marks[20], 3);
    expect(m.players[0].score, 60);
    expect(m.players[0].stats.marks, 6);
  });

  test('Around the Clock läuft bis Bull', () {
    final m = Match(cfg(GameMode.clock, players: 1), [
      for (var n = 1; n <= 20; n++) Throw(n),
      const Throw(25),
    ]);
    expect(m.finished, true);
  });

  test('Shanghai gewinnt sofort', () {
    final m = Match(cfg(GameMode.shanghai), const [
      Throw(1),
      Throw(1, 2),
      Throw(1, 3),
    ]);
    expect(m.winners, [0]);
  });

  test('Shanghai endet nach 7 Runden, Gleichstand teilt den Sieg', () {
    final m = Match(cfg(GameMode.shanghai), List.filled(42, miss));
    expect(m.winners, [0, 1]);
  });

  test('Killer', () {
    final m = Match(cfg(GameMode.killer), const [
      Throw(1, 2), Throw(2, 2), Throw(2, 2), //
      miss, miss, miss, Throw(2, 2),
    ]);
    expect(m.winners, [0]);
  });

  test('Hammer-Cricket: Multiplikator und Hammer', () {
    final m = Match(cfg(GameMode.hammer), const [
      s20,
      s20,
      s20,
      miss,
      miss,
      miss,
    ]);
    expect(m.players[0].score, 120);
    expect(m.players[1].score, -60);
  });

  test('Zufällige Spiele laufen ohne Fehler', () {
    for (final mode in GameMode.values) {
      final config = MatchConfig.create(mode: mode, players: ['A', 'B', 'C']);
      final m = Match(config);
      for (var i = 0; i < 20000 && !m.finished; i++) {
        final base = [
          ...List.generate(21, (n) => n),
          25,
        ][(i * 7 + i ~/ 5) % 22];
        m.add(Throw(base, base == 0 ? 1 : 1 + (i ~/ 3) % (base == 25 ? 2 : 3)));
      }
      final copy = MatchConfig.fromJson(config.toJson());
      expect(copy.hammerTargets, config.hammerTargets);
    }
  });

  test('Statistik', () {
    final m = Match(cfg(GameMode.x01, start: 100, players: 1), const [
      t20,
      Throw(20, 2),
    ]);
    final s = summarize([recordOf(m, 0)])['P0']!;
    expect(s.average, 150);
    expect(s.checkoutRate, 100);
    expect(s.winRate, 100);
  });

  test('Online: nur wer dran ist, darf werfen und zurücknehmen', () async {
    final service = OnlineService(FakeFirebaseFirestore());
    final code = await service.create(cfg(GameMode.x01), 'a');
    await service.join(code, 'b', 'Bea');
    await expectLater(service.join(code, 'c', 'Cem'), throwsStateError);
    Future<OnlineGame> game() async => (await service.load(code))!;

    await service.addThrow(code, 'b', t20); // nicht dran
    expect((await game()).darts, isEmpty);
    for (var i = 0; i < 3; i++) {
      await service.addThrow(code, 'a', t20);
    }
    await service.undo(code, 'b'); // nicht sein Pfeil
    expect((await game()).darts.length, 3);
    await service.undo(code, 'a');
    expect((await game()).match.current, 0);
    expect((await game()).config.players, ['P0', 'Bea']);
  });
}
