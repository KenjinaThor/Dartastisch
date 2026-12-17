import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';
import '../services/online.dart';
import '../services/stats.dart';
import 'board_view.dart';
import 'setup_screen.dart';

class OnlineScreen extends StatefulWidget {
  const OnlineScreen({super.key});
  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen> {
  final code = TextEditingController();

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  void open(String c) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => OnlineGameScreen(code: c)),
  );

  Future<void> guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Online-Duell')),
      body: user == null
          ? Center(
              child: Text(
                Auth.available
                    ? 'Bitte zuerst unter „Konto“ mit Google anmelden.'
                    : 'Firebase ist noch nicht eingerichtet (siehe README).',
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (setup) => SetupScreen(
                        onDone: (config) => guard(() async {
                          final c = await OnlineService().create(
                            config,
                            user.uid,
                          );
                          if (!setup.mounted) return;
                          Navigator.pop(setup);
                          open(c);
                        }),
                      ),
                    ),
                  ),
                  child: const Text('Spiel erstellen'),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Spielcode'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => guard(() async {
                    final c = code.text.trim().toUpperCase();
                    if (c.isEmpty) return;
                    await OnlineService().join(
                      c,
                      user.uid,
                      user.displayName ?? 'Gast',
                    );
                    if (mounted) open(c);
                  }),
                  child: const Text('Beitreten'),
                ),
              ],
            ),
    );
  }
}

class OnlineGameScreen extends StatefulWidget {
  final String code;
  const OnlineGameScreen({super.key, required this.code});
  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  final service = OnlineService();
  late final stream = service.watch(widget.code);
  bool saved = false;

  @override
  Widget build(BuildContext context) {
    final uid = Auth.user!.uid;
    return Scaffold(
      appBar: AppBar(title: Text('Code: ${widget.code}')),
      body: StreamBuilder<OnlineGame?>(
        stream: stream,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          final g = snap.data;
          if (g == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!g.full) {
            return Center(
              child: SelectableText(
                'Schick deinem Kameraden den Code\n${widget.code}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            );
          }
          final m = g.match;
          final me = g.uids.indexOf(uid);
          if (m.finished && !saved && me >= 0) {
            saved = true;
            StatsStore.add([recordOf(m, me)]);
          }
          final mine = m.throwers.isNotEmpty && m.throwers.last == me;
          return BoardView(
            match: m,
            enabled: m.current == me,
            onThrow: (t) => service.addThrow(widget.code, uid, t),
            onUndo: mine && !m.finished
                ? () => service.undo(widget.code, uid)
                : null,
          );
        },
      ),
    );
  }
}
