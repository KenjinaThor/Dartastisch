import 'dart:math';

/// Ein geworfener Pfeil. base: 0 = daneben, 1..20, 25 = Bull.
class Throw {
  final int base;
  final int mult;
  const Throw(this.base, [this.mult = 1])
    : assert(mult >= 1 && mult <= 3),
      assert((base >= 0 && base <= 20) || (base == 25 && mult < 3));
  static const miss = Throw(0);

  int get value => base * mult;
  bool get isDouble => mult == 2;
  String get label => base == 0
      ? 'Daneben'
      : base == 25
      ? (mult == 2 ? 'Bull' : '25')
      : '${const ['', '', 'D', 'T'][mult]}$base';

  int encode() => base * 10 + mult;
  static Throw decode(int c) => Throw(c ~/ 10, c % 10);
}

enum GameMode {
  x01('01er'),
  cricket('Cricket'),
  clock('Around the Clock'),
  shanghai('Shanghai'),
  killer('Killer'),
  hammer('Hammer-Cricket');

  final String title;
  const GameMode(this.title);
}

enum InRule {
  single('Single In'),
  double('Double In');

  final String title;
  const InRule(this.title);
}

enum OutRule {
  single('Single Out'),
  double('Double Out'),
  master('Master Out');

  final String title;
  const OutRule(this.title);
}

class MatchConfig {
  final GameMode mode;
  final List<String> players;
  final int startScore;
  final InRule inRule;
  final OutRule outRule;
  final int legs; // benötigte Legs zum Sieg (nur 01er)
  final int lives; // Killer
  final List<int> killerNumbers;
  final List<int> hammerTargets;

  const MatchConfig({
    required this.mode,
    required this.players,
    this.startScore = 501,
    this.inRule = InRule.single,
    this.outRule = OutRule.double,
    this.legs = 1,
    this.lives = 3,
    this.killerNumbers = const [],
    this.hammerTargets = const [],
  });

  /// Lost die Zufallswerte einmalig aus, damit beide Online-Geräte sie teilen.
  factory MatchConfig.create({
    required GameMode mode,
    required List<String> players,
    int startScore = 501,
    InRule inRule = InRule.single,
    OutRule outRule = OutRule.double,
    int legs = 1,
    int lives = 3,
    Random? random,
  }) {
    final r = random ?? Random();
    final numbers = List.generate(20, (i) => i + 1)..shuffle(r);
    int wild() {
      final n = 12 + r.nextInt(10); // 12..20 oder Bull
      return n == 21 ? 25 : n;
    }

    return MatchConfig(
      mode: mode,
      players: players,
      startScore: startScore,
      inRule: inRule,
      outRule: outRule,
      legs: legs,
      lives: lives,
      killerNumbers: numbers.take(players.length).toList(),
      hammerTargets: [20, 19, 18, 17, 16, 15, wild(), wild()],
    );
  }

  MatchConfig withPlayers(List<String> p) => MatchConfig(
    mode: mode,
    players: p,
    startScore: startScore,
    inRule: inRule,
    outRule: outRule,
    legs: legs,
    lives: lives,
    killerNumbers: killerNumbers,
    hammerTargets: hammerTargets,
  );

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'players': players,
    'startScore': startScore,
    'inRule': inRule.name,
    'outRule': outRule.name,
    'legs': legs,
    'lives': lives,
    'killerNumbers': killerNumbers,
    'hammerTargets': hammerTargets,
  };

  factory MatchConfig.fromJson(Map<String, dynamic> j) => MatchConfig(
    mode: GameMode.values.byName(j['mode'] as String),
    players: List<String>.from(j['players'] as List),
    startScore: j['startScore'] as int,
    inRule: InRule.values.byName(j['inRule'] as String),
    outRule: OutRule.values.byName(j['outRule'] as String),
    legs: j['legs'] as int,
    lives: j['lives'] as int,
    killerNumbers: List<int>.from(j['killerNumbers'] as List),
    hammerTargets: List<int>.from(j['hammerTargets'] as List),
  );
}
