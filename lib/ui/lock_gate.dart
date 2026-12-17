import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';

/// Verdeckt die App beim Start und nach dem Hintergrund, falls die Sperre an ist.
class LockGate extends StatefulWidget {
  final Widget child;
  const LockGate({super.key, required this.child});
  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  bool locked = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused && !busy) {
      if (await BiometricLock.enabled && mounted) setState(() => locked = true);
    } else if (state == AppLifecycleState.resumed && locked) {
      _check();
    }
  }

  Future<void> _check() async {
    if (busy) return;
    busy = true;
    final ok = !await BiometricLock.enabled || await BiometricLock.unlock();
    busy = false;
    if (mounted) setState(() => locked = !ok);
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // Die App bleibt erhalten, damit ein laufendes Spiel nicht verloren geht.
      Offstage(offstage: locked, child: widget.child),
      if (locked)
        Material(
          child: Center(
            child: FilledButton.icon(
              onPressed: _check,
              icon: const Icon(Icons.face),
              label: const Text('Entsperren'),
            ),
          ),
        ),
    ],
  );
}
