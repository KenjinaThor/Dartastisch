import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool lock = false;

  @override
  void initState() {
    super.initState();
    BiometricLock.enabled.then((v) {
      if (mounted) setState(() => lock = v);
    });
  }

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Fehlgeschlagen: $e')));
      }
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = Auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Konto & Sicherheit')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.account_circle),
            title: Text(user?.displayName ?? 'Nicht angemeldet'),
            subtitle: Text(
              user?.email ??
                  (Auth.available
                      ? ''
                      : 'Firebase ist noch nicht eingerichtet'),
            ),
            trailing: Auth.available
                ? FilledButton(
                    onPressed: () => run(
                      user == null ? Auth.signInWithGoogle : Auth.signOut,
                    ),
                    child: Text(user == null ? 'Mit Google' : 'Abmelden'),
                  )
                : null,
          ),
          if (!kIsWeb)
            SwitchListTile(
              title: const Text('App mit Face ID sperren'),
              subtitle: const Text('Oder Fingerabdruck / Gerätecode'),
              value: lock,
              onChanged: (v) => run(() async {
                if (await BiometricLock.setEnabled(v)) lock = v;
              }),
            ),
        ],
      ),
    );
  }
}
