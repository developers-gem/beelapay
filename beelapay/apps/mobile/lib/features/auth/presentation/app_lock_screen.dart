import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/pin_dots_input.dart';
import '../../../core/security/app_lock_controller.dart';
import '../application/auth_providers.dart';

/// The re-authentication gate shown whenever [AppLockState.locked] is
/// active (brief: "Automatic session expiry" + biometric/PIN unlock). The
/// router keeps the person here until they succeed — there is no way to
/// dismiss it without unlocking, since the content behind it is their
/// financial data.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String? _error;
  bool _checking = false;
  final _pinKey = GlobalKey<PinDotsInputState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometricFirst());
  }

  Future<void> _tryBiometricFirst() async {
    final ok = await ref.read(appLockControllerProvider.notifier).tryBiometricUnlock();
    if (!ok && mounted) setState(() {});
  }

  Future<void> _onPinEntered(String pin) async {
    setState(() {
      _checking = true;
      _error = null;
    });
    final ok = await ref.read(appLockControllerProvider.notifier).unlockWithPin(pin);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _error = 'Incorrect PIN. Please try again.';
        _checking = false;
      });
      _pinKey.currentState?.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final biometricEnabled = ref.watch(appPreferencesProvider).biometricEnabled;
    final legalName = ref.watch(authControllerProvider).profile?['legalName'] as String?;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: BeelapayGradients.heroDark),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_rounded, color: Colors.white, size: 40),
                  const SizedBox(height: 16),
                  Text(
                    legalName == null ? 'Welcome back' : 'Welcome back, ${legalName.split(' ').first}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text('Enter your PIN to continue', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 36),
                  PinDotsInput(key: _pinKey, length: 4, onCompleted: _onPinEntered),
                  if (_checking) ...[
                    const SizedBox(height: 20),
                    const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, style: const TextStyle(color: Color(0xFFFCA5A5))),
                  ],
                  if (biometricEnabled) ...[
                    const SizedBox(height: 24),
                    TextButton.icon(
                      onPressed: _tryBiometricFirst,
                      icon: const Icon(Icons.fingerprint_rounded, color: Colors.white),
                      label: const Text('Use biometrics', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                    child: const Text('Not you? Sign out', style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
