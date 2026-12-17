import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/models.dart';

/// Spielstand und Eingabefeld, für lokal und online gleich.
class BoardView extends StatefulWidget {
  final Match match;
  final bool enabled;
  final void Function(Throw) onThrow;
  final VoidCallback? onUndo;
  const BoardView({
    super.key,
    required this.match,
    required this.onThrow,
    this.onUndo,
    this.enabled = true,
  });
  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> {
  int mult = 1;

  void hit(int base) {
    widget.onThrow(Throw(base, base == 0 ? 1 : mult));
    setState(() => mult = 1);
  }

  String detail(PlayerState p) {
    final m = widget.match;
    switch (m.config.mode) {
      case GameMode.x01:
        final avg = p.stats.darts == 0 ? 0 : 3 * p.stats.points / p.stats.darts;
        return 'Ø ${avg.toStringAsFixed(1)}'
            '${m.config.legs > 1 ? ' · Legs ${p.legsWon}' : ''}';
      case GameMode.cricket:
        return [
          for (final n in cricketNumbers)
            '${n == 25 ? 'B' : n}:${const ['–', '/', 'X', 'Ⓧ'][p.marks[n]!]}',
        ].join('  ');
      case GameMode.killer:
        return 'Zahl ${p.number} · ${'♥' * p.lives}${p.killer ? ' · KILLER' : ''}';
      default:
        return '';
    }
  }

  String big(PlayerState p) => switch (widget.match.config.mode) {
    GameMode.clock =>
      p.progress > 20 ? '✓' : (p.progress == 20 ? 'Bull' : '${p.progress + 1}'),
    GameMode.killer => '${p.lives}',
    _ => '${p.score}',
  };

  Widget key(String text, VoidCallback? onTap) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: onTap,
        child: FittedBox(child: Text(text)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final active = widget.enabled && !m.finished;
    final theme = Theme.of(context);
    final shown = m.turn.isNotEmpty ? m.turn : m.lastTurn;
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                for (var i = 0; i < m.players.length; i++)
                  Card(
                    color: i == m.current && !m.finished
                        ? theme.colorScheme.primaryContainer
                        : null,
                    child: ListTile(
                      title: Text(m.players[i].name),
                      subtitle: Text(detail(m.players[i])),
                      trailing: Text(
                        big(m.players[i]),
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (m.finished)
            Text(
              '🏆 ${m.winners.map((i) => m.players[i].name).join(' & ')} gewinnt!',
              style: theme.textTheme.titleLarge,
            )
          else ...[
            if (m.target.isNotEmpty) Text(m.target),
            if (m.message.isNotEmpty)
              Text(m.message, style: TextStyle(color: theme.colorScheme.error)),
            Text(
              '${m.turn.isEmpty && shown.isNotEmpty ? 'Letzte Aufnahme: ' : ''}'
              '${shown.map((t) => t.label).join(' · ')}',
              style: theme.textTheme.titleMedium,
            ),
          ],
          Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('Single')),
                    ButtonSegment(value: 2, label: Text('Double')),
                    ButtonSegment(value: 3, label: Text('Triple')),
                  ],
                  selected: {mult},
                  onSelectionChanged: (s) => setState(() => mult = s.first),
                ),
                for (var row = 0; row < 4; row++)
                  Row(
                    children: [
                      for (var n = row * 5 + 1; n <= row * 5 + 5; n++)
                        key('$n', active ? () => hit(n) : null),
                    ],
                  ),
                Row(
                  children: [
                    key(
                      mult == 2 ? 'Bull' : '25',
                      active && mult < 3 ? () => hit(25) : null,
                    ),
                    key('Daneben', active ? () => hit(0) : null),
                    key('↶ Zurück', widget.onUndo),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
