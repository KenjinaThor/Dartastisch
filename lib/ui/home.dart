import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';
import 'online_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String title, String sub, Widget page) => Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: Text(sub),
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('🎯 Dart Scorer')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          item(
            Icons.people,
            'Lokal spielen',
            'An einer Scheibe',
            const SetupScreen(),
          ),
          item(
            Icons.public,
            'Online-Duell',
            Auth.available ? 'Gegen Kameraden' : 'Firebase fehlt noch',
            const OnlineScreen(),
          ),
          item(
            Icons.bar_chart,
            'Statistiken',
            'Average, Checkout, 180er',
            const StatsScreen(),
          ),
          item(
            Icons.settings,
            'Konto & Sicherheit',
            'Google-Login, Face ID',
            const SettingsScreen(),
          ),
        ],
      ),
    );
  }
}
