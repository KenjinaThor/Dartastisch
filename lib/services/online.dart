import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../game/engine.dart';
import '../game/models.dart';

class OnlineGame {
  final MatchConfig config;
  final List<String> uids;
  final List<Throw> darts;
  OnlineGame(this.config, this.uids, this.darts);
  bool get full => uids.length == 2;
  Match get match => Match(config, darts);
}

/// Online-Duell: beide Geräte teilen sich Regeln und Wurfliste in Firestore.
class OnlineService {
  final FirebaseFirestore db;
  OnlineService([FirebaseFirestore? db])
    : db = db ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String code) =>
      db.collection('games').doc(code);

  Future<String> create(MatchConfig config, String uid) async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final code = List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
    await _doc(code).set({
      'config': config.toJson(),
      'uids': [uid],
      'darts': <int>[],
    });
    return code;
  }

  Future<void> join(String code, String uid, String name) =>
      db.runTransaction((tx) async {
        final data = (await tx.get(_doc(code))).data();
        if (data == null) throw StateError('Spiel nicht gefunden');
        final uids = List<String>.from(data['uids'] as List);
        if (uids.contains(uid)) return;
        if (uids.length >= 2) throw StateError('Spiel ist schon voll');
        final config = data['config'] as Map<String, dynamic>;
        final players = List<String>.from(config['players'] as List);
        tx.update(_doc(code), {
          'uids': [...uids, uid],
          'config': {
            ...config,
            'players': [players.first, name],
          },
        });
      });

  static OnlineGame? _parse(Map<String, dynamic>? d) => d == null
      ? null
      : OnlineGame(
          MatchConfig.fromJson(d['config'] as Map<String, dynamic>),
          List<String>.from(d['uids'] as List),
          [for (final c in d['darts'] as List) Throw.decode(c as int)],
        );

  Stream<OnlineGame?> watch(String code) =>
      _doc(code).snapshots().map((s) => _parse(s.data()));

  /// Einmalige, frische Abfrage (der Stream kann kurz nach einem Schreiben
  /// noch den alten Stand liefern).
  Future<OnlineGame?> load(String code) async =>
      _parse((await _doc(code).get()).data());

  Future<void> _change(String code, List<int>? Function(OnlineGame g) change) =>
      db.runTransaction((tx) async {
        final g = _parse((await tx.get(_doc(code))).data());
        if (g == null) throw StateError('Spiel nicht gefunden');
        final darts = change(g);
        if (darts != null) tx.update(_doc(code), {'darts': darts});
      });

  /// Nur wer am Zug ist, darf werfen.
  Future<void> addThrow(String code, String uid, Throw t) => _change(code, (g) {
    final m = g.match;
    if (!g.full || m.finished || g.uids[m.current] != uid) return null;
    return [...g.darts.map((d) => d.encode()), t.encode()];
  });

  /// Eigenen letzten Pfeil zurücknehmen, solange der Gegner nicht geworfen hat.
  Future<void> undo(String code, String uid) => _change(code, (g) {
    final m = g.match;
    if (g.darts.isEmpty || m.finished || g.uids[m.throwers.last] != uid) {
      return null;
    }
    return [for (final d in g.darts.take(g.darts.length - 1)) d.encode()];
  });
}
