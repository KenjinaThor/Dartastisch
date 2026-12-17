import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../services/stats.dart';
import 'board_view.dart';

class GameScreen extends StatefulWidget {
  final MatchConfig config;
  const GameScreen({super.key, required this.config});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final darts = <Throw>[];
  late Match match = Match(widget.config);
  bool saved = false;

  void rebuild() => setState(() => match = Match(widget.config, darts));

  /// Gespeichert wird erst beim Verlassen, damit der Siegpfeil korrigierbar ist.
  void save() {
    if (saved || !match.finished) return;
    saved = true;
    StatsStore.add([
      for (var i = 0; i < match.players.length; i++) recordOf(match, i),
    ]);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) save();
    },
    child: Scaffold(
      appBar: AppBar(title: Text(widget.config.mode.title)),
      body: BoardView(
        match: match,
        onThrow: (t) {
          darts.add(t);
          rebuild();
        },
        onUndo: darts.isEmpty
            ? null
            : () {
                darts.removeLast();
                rebuild();
              },
      ),
    ),
  );
}
