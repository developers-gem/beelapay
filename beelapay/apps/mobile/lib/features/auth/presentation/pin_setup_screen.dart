import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/beelapay_widgets.dart';
import '../../../core/widgets/pin_dots_input.dart';
import '../../../core/network/network_exception.dart';
import '../../../core/security/app_lock_controller.dart';
import '../application/auth_providers.dart';

/// Screen 6 — PIN setup (brief: "Transaction PIN"). Reachable right after
/// registration/login when the profile's `hasPin` is false, and from
/// Security settings as "Change PIN" (`isChange: true`). Two-step entry
/// (choose, then confirm) exactly like setting a device passcode, so a
/// typo doesn't lock the person out of their own first payment.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key, this.isChange = false});
  final bool isChange;

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String? _firstEntry;
  bool _submitting = false;
  String? _error;
  final _confirmKey = GlobalKey<PinDotsInputState>();

  void _onFirstEntered(String pin) {
    setState(() {
      _firstEntry = pin;
      _error = null;
    });
  }

  Future<void> _onConfirmEntered(String confirmPin) async {
    if (_firstEntry == null) return;
    if (confirmPin != _firstEntry) {
      setState(() => _error = "That didn't match. Let's try again.");
      _confirmKey.currentState?.clear();
      setState(() => _firstEntry = null);
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(authApiProvider).createPin(confirmPin);
      ref.read(appLockControllerProvider.notifier).unlockForFreshSession();
      if (mounted) {
        if (widget.isChange) {
          context.pop();
        } else {
          context.go('/');
        }
      }
    } catch (error) {
      setState(() => _error = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _firstEntry == null ? 1 : 2;
    return Scaffold(
      appBar: widget.isChange ? AppBar(title: const Text('Change transaction PIN')) : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Icon(Icons.lock_outline_rounded, size: 40, color: BeelapayColors.emerald600),
              const SizedBox(height: 16),
              Text(
                step == 1 ? 'Create a transaction PIN' : 'Confirm your PIN',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                step == 1
                    ? 'You will use this 4-digit PIN to confirm every payment and to unlock the app.'
                    : 'Enter the same 4 digits again.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: BeelapayColors.ink500),
              ),
              const SizedBox(height: 40),
              if (step == 1)
                PinDotsInput(length: 4, onCompleted: _onFirstEntered)
              else
                PinDotsInput(key: _confirmKey, length: 4, onCompleted: _onConfirmEntered),
              if (_submitting) ...[const SizedBox(height: 24), const LoadingView()],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: BeelapayColors.danger)),
              ],
              if (step == 2 && !_submitting) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => setState(() => _firstEntry = null),
                  child: const Text('Start over'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
