import 'package:material_ui/material_ui.dart';

import '../services/stats.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Statistiken')),
    body: FutureBuilder(
      future: StatsStore.load(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = summarize(snap.data!);
        if (all.isEmpty) {
          return const Center(child: Text('Noch keine beendeten Spiele.'));
        }
        String f(double v) => v.toStringAsFixed(1);
        return ListView(
          children: [
            for (final e in all.entries)
              Card(
                child: ExpansionTile(
                  initiallyExpanded: all.length == 1,
                  title: Text(e.key),
                  subtitle: Text(
                    '${e.value.games} Spiele · ${f(e.value.winRate)} % Siege',
                  ),
                  children: [
                    for (final row in {
                      '3-Dart-Average (01er)': f(e.value.average),
                      'Erste 9 Darts': f(e.value.first9),
                      'Checkout-Quote': '${f(e.value.checkoutRate)} %',
                      'Höchstes Finish': '${e.value.highest}',
                      '100+ / 140+ / 180':
                          '${e.value.s100} / ${e.value.s140} / ${e.value.s180}',
                      'Cricket: Marks pro Runde': f(e.value.marksPerRound),
                    }.entries)
                      ListTile(
                        dense: true,
                        title: Text(row.key),
                        trailing: Text(row.value),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}
