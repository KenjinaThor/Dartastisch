import 'package:material_ui/material_ui.dart';

import '../game/models.dart';
import '../services/auth.dart';
import 'game_screen.dart';

/// Regeln wählen. Mit [onDone] (online) entfällt die Spielerliste.
class SetupScreen extends StatefulWidget {
  final void Function(MatchConfig config)? onDone;
  const SetupScreen({super.key, this.onDone});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  GameMode mode = GameMode.x01;
  int startScore = 501, legs = 1, lives = 3;
  InRule inRule = InRule.single;
  OutRule outRule = OutRule.double;
  final names = <TextEditingController>[
    TextEditingController(text: Auth.user?.displayName ?? 'Spieler 1'),
    TextEditingController(text: 'Spieler 2'),
  ];

  @override
  void dispose() {
    for (final c in names) {
      c.dispose();
    }
    super.dispose();
  }

  Widget choice<T>(
    String label,
    T value,
    List<T> values,
    String Function(T) text,
    void Function(T) set,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        Wrap(
          spacing: 8,
          children: [
            for (final v in values)
              ChoiceChip(
                label: Text(text(v)),
                selected: v == value,
                onSelected: (_) => setState(() => set(v)),
              ),
          ],
        ),
      ],
    ),
  );

  void start() {
    final online = widget.onDone != null;
    final players = online
        ? [Auth.user?.displayName ?? 'Spieler 1', 'Gegner']
        : [
            for (var i = 0; i < names.length; i++)
              names[i].text.trim().isEmpty
                  ? 'Spieler ${i + 1}'
                  : names[i].text.trim(),
          ];
    if (mode == GameMode.killer && players.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Killer braucht mindestens 2 Spieler')),
      );
      return;
    }
    final config = MatchConfig.create(
      mode: mode,
      players: players,
      startScore: startScore,
      inRule: inRule,
      outRule: outRule,
      legs: legs,
      lives: lives,
    );
    if (online) {
      widget.onDone!(config);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => GameScreen(config: config)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Neues Spiel')),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        choice('Modus', mode, GameMode.values, (m) => m.title, (v) => mode = v),
        if (mode == GameMode.x01) ...[
          choice(
            'Punkte',
            startScore,
            const [301, 501, 701],
            (v) => '$v',
            (v) => startScore = v,
          ),
          choice(
            'Einstieg',
            inRule,
            InRule.values,
            (v) => v.title,
            (v) => inRule = v,
          ),
          choice(
            'Ausstieg',
            outRule,
            OutRule.values,
            (v) => v.title,
            (v) => outRule = v,
          ),
          choice(
            'Legs zum Sieg',
            legs,
            const [1, 2, 3, 5],
            (v) => '$v',
            (v) => legs = v,
          ),
        ],
        if (mode == GameMode.killer)
          choice('Leben', lives, const [3, 5], (v) => '$v', (v) => lives = v),
        if (widget.onDone == null) ...[
          for (var i = 0; i < names.length; i++)
            TextField(
              controller: names[i],
              maxLength: 20,
              decoration: InputDecoration(
                labelText: 'Spieler ${i + 1}',
                counterText: '',
                suffixIcon: names.length > 1
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () =>
                            setState(() => names.removeAt(i).dispose()),
                      )
                    : null,
              ),
            ),
          if (names.length < 8)
            TextButton.icon(
              onPressed: () => setState(
                () => names.add(
                  TextEditingController(text: 'Spieler ${names.length + 1}'),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Spieler hinzufügen'),
            ),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: start, child: const Text('Start')),
      ],
    ),
  );
}
