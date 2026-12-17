import 'package:material_ui/material_ui.dart';

import 'services/auth.dart';
import 'ui/home.dart';
import 'ui/lock_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Auth.init();
  runApp(const DartApp());
}

class DartApp extends StatelessWidget {
  const DartApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Dart Scorer',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF1B7F4B),
      brightness: Brightness.dark,
    ),
    builder: (context, child) => LockGate(child: child!),
    home: const HomeScreen(),
  );
}
