import 'dart:math';

import 'models.dart';

const cricketNumbers = [20, 19, 18, 17, 16, 15, 25];

class PlayerStats {
  int darts = 0;
  int points = 0; // 01er: gewertete Punkte (ohne Überwerfen)
  int first9Points = 0;
  int first9Darts = 0;
  int checkoutTries = 0;
  int checkouts = 0;
  int highestCheckout = 0;
  int s100 = 0, s140 = 0, s180 = 0;
  int marks = 0; // Cricket
}

class PlayerState {
  final String name;
  int score = 0;
  bool isIn = false;
  int legsWon = 0;
  int legDarts = 0;
  Map<int, int> marks = {for (final n in cricketNumbers) n: 0};
  int progress = 0; // Around the Clock: 0..20 = 1..20 + Bull
  int number = 0; // Killer
  int lives = 0;
  bool killer = false;
  final stats = PlayerStats();
  PlayerState(this.name);
}

/// Der Spielstand wird immer komplett aus der Wurfliste berechnet.
/// Dadurch sind Rückgängig und Online-Abgleich trivial und fehlerfrei.
class Match {
  final MatchConfig config;
  final List<PlayerState> players;
  final List<int> throwers = []; // Spielerindex je Pfeil
  List<Throw> turn = [];
  List<Throw> lastTurn = [];
  String message = '';
  int current = 0;
  int round = 0; // ab 0
  List<int> winners = [];

  int _legStarter = 0;
  int _turnStartScore = 0;
  bool _turnStartIn = false;
  int _turnPoints = 0;
  int _turnsInRound = 0;
  final Set<int> _shanghai = {};

  bool get finished => winners.isNotEmpty;

  Match(this.config, [Iterable<Throw> darts = const []])
    : players = [for (final n in config.players) PlayerState(n)] {
    for (var i = 0; i < players.length; i++) {
      final p = players[i];
      if (config.mode == GameMode.x01) p.score = config.startScore;
      if (config.mode == GameMode.killer) {
        p.number = config.killerNumbers[i];
        p.lives = config.lives;
      }
    }
    _startTurn();
    for (final d in darts) {
      add(d);
    }
  }

  PlayerState get player => players[current];

  /// Aktuelles Ziel als Text (leer, wenn es keines gibt).
  String get target {
    switch (config.mode) {
      case GameMode.shanghai:
        return 'Runde ${min(round + 1, 7)}/7: Ziel ${min(round + 1, 7)}';
      case GameMode.hammer:
        final i = min(round, config.hammerTargets.length - 1);
        final t = config.hammerTargets[i];
        return 'Runde ${i + 1}/8: Ziel ${t == 25 ? 'Bull' : t}';
      case GameMode.clock:
        return 'Ziel: ${player.progress >= 20 ? 'Bull' : player.progress + 1}';
      case GameMode.killer:
        return player.killer
            ? 'Du bist Killer: triff gegnerische Doubles'
            : 'Triff Double ${player.number}';
      default:
        return '';
    }
  }

  void _startTurn() {
    turn = [];
    _turnStartScore = player.score;
    _turnStartIn = player.isIn;
    _turnPoints = 0;
  }

  /// Nimmt einen Pfeil an. Nach Spielende wird nichts mehr angenommen.
  bool add(Throw t) {
    if (finished) return false;
    final p = player;
    message = '';
    turn.add(t);
    throwers.add(current);
    p.stats.darts++;
    p.legDarts++;
    var endTurn = false;
    switch (config.mode) {
      case GameMode.x01:
        endTurn = _x01(p, t);
      case GameMode.cricket:
        _cricket(p, t);
      case GameMode.clock:
        _clock(p, t);
      case GameMode.shanghai:
        _shanghaiThrow(p, t);
      case GameMode.killer:
        _killer(p, t);
      case GameMode.hammer:
        _hammer(p, t);
    }
    if (!finished && (endTurn || turn.length == 3)) _endTurn();
    return true;
  }

  bool _canFinishWithOne(int score) => switch (config.outRule) {
    OutRule.double => score == 50 || (score <= 40 && score.isEven && score > 0),
    OutRule.master =>
      score == 50 ||
          (score <= 40 && score.isEven && score > 0) ||
          (score <= 60 && score % 3 == 0 && score > 0),
    OutRule.single => false,
  };

  bool _x01(PlayerState p, Throw t) {
    final first9 = p.legDarts <= 9;
    if (first9) p.stats.first9Darts++;
    if (_canFinishWithOne(p.score) &&
        (p.isIn || config.inRule == InRule.single)) {
      p.stats.checkoutTries++;
    }
    if (!p.isIn) {
      if (config.inRule == InRule.double && !t.isDouble) return false;
      p.isIn = true;
    }
    final rest = p.score - t.value;
    final validOut = switch (config.outRule) {
      OutRule.single => true,
      OutRule.double => t.isDouble,
      OutRule.master => t.mult >= 2,
    };
    final bust =
        rest < 0 ||
        (rest == 0 && !validOut) ||
        (rest == 1 && config.outRule != OutRule.single);
    if (bust) {
      p.score = _turnStartScore;
      p.isIn = _turnStartIn;
      p.stats.points -= _turnPoints;
      // Die Punkte dieser Aufnahme zählen auch nicht für die ersten 9.
      if (first9) p.stats.first9Points -= _turnPoints;
      _turnPoints = 0;
      message = '${p.name}: Überworfen!';
      return true;
    }
    p.score = rest;
    _turnPoints += t.value;
    p.stats.points += t.value;
    if (first9) p.stats.first9Points += t.value;
    if (rest == 0) {
      if (config.outRule != OutRule.single) p.stats.checkouts++;
      p.stats.highestCheckout = max(p.stats.highestCheckout, _turnStartScore);
      _countHighScore(p);
      _winLeg(current);
      return false;
    }
    return false;
  }

  void _countHighScore(PlayerState p) {
    if (_turnPoints == 180) {
      p.stats.s180++;
    } else if (_turnPoints >= 140) {
      p.stats.s140++;
    } else if (_turnPoints >= 100) {
      p.stats.s100++;
    }
  }

  void _winLeg(int i) {
    final w = players[i];
    w.legsWon++;
    if (w.legsWon >= config.legs) {
      winners = [i];
      return;
    }
    message = '${w.name} gewinnt das Leg!';
    lastTurn = turn;
    for (final p in players) {
      p.score = config.startScore;
      p.isIn = false;
      p.legDarts = 0;
    }
    _legStarter = (_legStarter + 1) % players.length;
    current = _legStarter;
    _turnsInRound = 0;
    round = 0;
    _startTurn();
  }

  void _cricket(PlayerState p, Throw t) {
    if (cricketNumbers.contains(t.base)) {
      final before = p.marks[t.base]!;
      final added = min(3 - before, t.mult);
      p.marks[t.base] = before + added;
      final extra = t.mult - added;
      final open = players.any((o) => o != p && o.marks[t.base]! < 3);
      final scoring = open ? extra : 0;
      p.score += scoring * t.base;
      p.stats.marks += added + scoring;
    }
    final closed = p.marks.values.every((m) => m >= 3);
    if (closed && players.every((o) => o.score <= p.score)) winners = [current];
  }

  void _clock(PlayerState p, Throw t) {
    final goal = p.progress >= 20 ? 25 : p.progress + 1;
    if (t.base == goal) p.progress++;
    if (p.progress > 20) winners = [current];
  }

  void _shanghaiThrow(PlayerState p, Throw t) {
    if (turn.length == 1) _shanghai.clear();
    if (t.base != round + 1) return;
    p.score += t.value;
    _shanghai.add(t.mult);
    if (_shanghai.length == 3) winners = [current];
  }

  void _killer(PlayerState p, Throw t) {
    if (!t.isDouble) return;
    if (!p.killer) {
      if (t.base == p.number) p.killer = true;
      return;
    }
    for (final o in players) {
      if (o.number == t.base && o.lives > 0) {
        o.lives--;
        message = '${o.name} verliert ein Leben';
      }
    }
    final alive = [
      for (var i = 0; i < players.length; i++)
        if (players[i].lives > 0) i,
    ];
    if (players.length > 1 && alive.length == 1) winners = alive;
  }

  void _hammer(PlayerState p, Throw t) {
    final goal = config.hammerTargets[round];
    final last = round == config.hammerTargets.length - 1;
    final factor = (last ? const [1, 3, 5] : const [1, 2, 3])[turn.length - 1];
    if (t.base == goal) p.score += t.value * factor;
    if (turn.length == 3 && turn.every((d) => d.base != goal)) {
      p.score -= goal * 3;
      message = '${p.name}: Der Hammer fällt! -${goal * 3}';
    }
  }

  void _endTurn() {
    if (config.mode == GameMode.x01) _countHighScore(player);
    lastTurn = turn;
    _turnsInRound++;
    var next = current;
    do {
      next = (next + 1) % players.length;
      // Ausgeschiedene Killer-Spieler werden übersprungen.
    } while (config.mode == GameMode.killer && players[next].lives == 0);
    final active = config.mode == GameMode.killer
        ? players.where((p) => p.lives > 0).length
        : players.length;
    if (_turnsInRound >= active) {
      _turnsInRound = 0;
      round++;
      final limit = switch (config.mode) {
        GameMode.shanghai => 7,
        GameMode.hammer => config.hammerTargets.length,
        _ => null,
      };
      // Bei Gleichstand teilen sich die Besten den Sieg.
      if (limit != null && round >= limit) {
        final best = players.map((p) => p.score).reduce(max);
        winners = [
          for (var i = 0; i < players.length; i++)
            if (players[i].score == best) i,
        ];
        return;
      }
    }
    current = next;
    _startTurn();
  }
}
