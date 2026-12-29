import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/beelapay_widgets.dart';
import '../../../core/network/network_exception.dart';
import '../application/auth_providers.dart';

/// Reachable from Login's "Forgot password?" — a real two-step flow
/// (request a reset code by phone, then set a new password with it), not a
/// placeholder link. Mirrors apps/web's forgot/reset-password pages.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  bool _codeRequested = false;
  bool _done = false;
  bool _submitting = false;
  String? _error;
  String? _devCode;

  Future<void> _requestCode() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref.read(authApiProvider).forgotPassword(_phoneController.text.trim());
      setState(() {
        _codeRequested = true;
        _devCode = result['devCode'] as String?;
      });
    } catch (error) {
      setState(() => _error = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetPassword() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authApiProvider).resetPassword(
            phone: _phoneController.text.trim(),
            code: _codeController.text.trim(),
            newPassword: _newPasswordController.text,
          );
      setState(() => _done = true);
    } catch (error) {
      setState(() => _error = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: _done
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: BeelapayColors.success, size: 48),
                    const SizedBox(height: 16),
                    Text('Password reset', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    const Text('You can now sign in with your new password.', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    PrimaryButton(label: 'Back to sign in', onPressed: () => context.go('/login')),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _codeRequested ? 'Enter the code we sent you' : 'Enter your phone number',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _codeRequested
                          ? 'Enter the code and choose a new password.'
                          : "We'll text you a code to reset your password.",
                      style: const TextStyle(color: BeelapayColors.ink500),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _phoneController,
                      enabled: !_codeRequested,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone number', hintText: '+211900000000'),
                    ),
                    if (_codeRequested) ...[
                      const SizedBox(height: 16),
                      if (_devCode != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Sandbox mode — your code is $_devCode.',
                            style: const TextStyle(color: BeelapayColors.emerald700, fontSize: 12),
                          ),
                        ),
                      TextField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(labelText: 'Reset code'),
                      ),
                      TextField(
                        controller: _newPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'New password'),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: BeelapayColors.danger)),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: _codeRequested ? 'Reset password' : 'Send code',
                      loading: _submitting,
                      onPressed: _codeRequested ? _resetPassword : _requestCode,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
