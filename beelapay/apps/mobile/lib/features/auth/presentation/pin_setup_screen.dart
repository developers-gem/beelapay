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
  String? _info;

  // Changing a PIN needs the current one, or a texted reset code if it was
  // forgotten. A plain text field, because PINs set on the web can be up to
  // six digits long.
  final _proofController = TextEditingController();
  bool _proofEntered = false;
  bool _isResetting = false;

  @override
  void dispose() {
    _proofController.dispose();
    super.dispose();
  }

  void _submitProof() {
    final pattern = _isResetting ? RegExp(r'^\d{6}$') : RegExp(r'^\d{4,6}$');
    if (!pattern.hasMatch(_proofController.text)) {
      setState(() => _error = _isResetting ? 'Enter the 6-digit code.' : 'Enter your current PIN.');
      return;
    }
    setState(() {
      _proofEntered = true;
      _error = null;
      _info = null;
    });
  }

  Future<void> _requestResetCode() async {
    final phone = ref.read(authControllerProvider).profile?['phone'] as String?;
    if (phone == null) return;
    try {
      final result = await ref.read(authApiProvider).requestOtp(phone: phone, purpose: 'pin_reset');
      if (!mounted) return;
      _proofController.clear();
      setState(() {
        _isResetting = true;
        _error = null;
        final devCode = result['devCode'];
        _info = 'We sent a code to your phone.${devCode != null ? ' Sandbox code: $devCode' : ''}';
      });
    } catch (error) {
      if (mounted) setState(() => _error = describeNetworkError(error).message);
    }
  }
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
      await ref.read(authApiProvider).createPin(
            confirmPin,
            currentPin: widget.isChange && !_isResetting ? _proofController.text : null,
            resetCode: widget.isChange && _isResetting ? _proofController.text : null,
          );
      ref.read(appLockControllerProvider.notifier).unlockForFreshSession();
      if (mounted) {
        if (widget.isChange) {
          context.pop();
        } else {
          context.go('/');
        }
      }
    } catch (error) {
      if (!mounted) return;
      _proofController.clear();
      setState(() {
        _error = describeNetworkError(error).message;
        _firstEntry = null;
        _proofEntered = false;
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isChange && !_proofEntered) return _buildProofStep(context);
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

  Widget _buildProofStep(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change transaction PIN')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_info != null) ...[Text(_info!, textAlign: TextAlign.center), const SizedBox(height: 16)],
              TextField(
                controller: _proofController,
                autofocus: true,
                obscureText: !_isResetting,
                maxLength: 6,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: _isResetting ? 'Reset code' : 'Current PIN', counterText: ''),
                onSubmitted: (_) => _submitProof(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: BeelapayColors.danger)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(label: 'Continue', onPressed: _submitProof),
              if (!_isResetting)
                TextButton(onPressed: _requestResetCode, child: const Text('Forgot your PIN?')),
            ],
          ),
        ),
      ),
    );
  }
}
