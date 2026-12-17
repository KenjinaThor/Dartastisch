import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/engine.dart';

/// Ein Spieler in einem beendeten Spiel.
Map<String, dynamic> recordOf(Match m, int i, {DateTime? date}) {
  final p = m.players[i];
  final s = p.stats;
  return {
    'date': (date ?? DateTime.now()).toIso8601String(),
    'name': p.name,
    'mode': m.config.mode.name,
    'won': m.winners.contains(i),
    'darts': s.darts,
    'points': s.points,
    'first9Points': s.first9Points,
    'first9Darts': s.first9Darts,
    'checkoutTries': s.checkoutTries,
    'checkouts': s.checkouts,
    'highestCheckout': s.highestCheckout,
    's100': s.s100,
    's140': s.s140,
    's180': s.s180,
    'marks': s.marks,
  };
}

class Summary {
  int games = 0, wins = 0;
  int x01Darts = 0, x01Points = 0, f9Darts = 0, f9Points = 0;
  int tries = 0, checkouts = 0, highest = 0;
  int s100 = 0, s140 = 0, s180 = 0;
  int cricketDarts = 0, marks = 0;

  double get winRate => games == 0 ? 0 : 100 * wins / games;
  double get average => x01Darts == 0 ? 0 : 3 * x01Points / x01Darts;
  double get first9 => f9Darts == 0 ? 0 : 3 * f9Points / f9Darts;
  double get checkoutRate => tries == 0 ? 0 : 100 * checkouts / tries;
  double get marksPerRound => cricketDarts == 0 ? 0 : 3 * marks / cricketDarts;
}

Map<String, Summary> summarize(Iterable<Map<String, dynamic>> records) {
  final out = <String, Summary>{};
  for (final r in records) {
    final s = out.putIfAbsent(r['name'] as String, Summary.new);
    s.games++;
    if (r['won'] == true) s.wins++;
    if (r['mode'] == 'x01') {
      s.x01Darts += r['darts'] as int;
      s.x01Points += r['points'] as int;
      s.f9Darts += r['first9Darts'] as int;
      s.f9Points += r['first9Points'] as int;
      s.tries += r['checkoutTries'] as int;
      s.checkouts += r['checkouts'] as int;
      if ((r['highestCheckout'] as int) > s.highest) {
        s.highest = r['highestCheckout'] as int;
      }
      s.s100 += r['s100'] as int;
      s.s140 += r['s140'] as int;
      s.s180 += r['s180'] as int;
    } else if (r['mode'] == 'cricket') {
      s.cricketDarts += r['darts'] as int;
      s.marks += r['marks'] as int;
    }
  }
  return out;
}

class StatsStore {
  static const _key = 'records';

  static Future<List<Map<String, dynamic>>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final s in prefs.getStringList(_key) ?? const <String>[])
        jsonDecode(s) as Map<String, dynamic>,
    ];
  }

  static Future<void> add(Iterable<Map<String, dynamic>> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      ...prefs.getStringList(_key) ?? const <String>[],
      ...records.map(jsonEncode),
    ]);
  }
}
