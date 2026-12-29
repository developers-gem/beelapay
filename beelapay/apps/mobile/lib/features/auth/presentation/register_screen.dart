import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/beelapay_widgets.dart';
import '../../../core/widgets/pin_dots_input.dart';
import '../../../core/network/network_exception.dart';
import '../../../core/security/app_lock_controller.dart';
import '../application/auth_providers.dart';

/// Screens 3 & 4 — Registration, and OTP verification as its second step.
/// The brief lists these as two screens; here they are the two states of
/// one real, stateful flow (`AuthStatus.awaitingOtp`) rather than two
/// disconnected screens, since a standalone "OTP verification" screen with
/// no registration (or login) behind it would have nothing real to verify.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _legalNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _countryController = TextEditingController(text: 'SS');
  final _passwordController = TextEditingController();
  bool _obscure = true;

  bool _submitting = false;
  String? _errorMessage;
  String? _devCode;

  @override
  void dispose() {
    _legalNameController.dispose();
    _phoneController.dispose();
    _countryController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final devCode = await ref.read(authControllerProvider.notifier).register(
            phone: _phoneController.text.trim(),
            legalName: _legalNameController.text.trim(),
            residenceCountry: _countryController.text.trim().toUpperCase(),
            password: _passwordController.text,
          );
      if (mounted) setState(() => _devCode = devCode);
    } catch (error) {
      setState(() => _errorMessage = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitOtp(String code) async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).verifyRegistrationOtp(code);
      if (!mounted) return;
      final hasPin = ref.read(authControllerProvider).profile?['hasPin'] == true;
      if (hasPin) {
        ref.read(appLockControllerProvider.notifier).unlockForFreshSession();
        context.go('/');
      } else {
        context.go('/pin-setup');
      }
    } catch (error) {
      setState(() => _errorMessage = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(authControllerProvider).status;
    final showOtpStep = status == AuthStatus.awaitingOtp;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: showOtpStep ? _buildOtpStep(context) : _buildRegisterForm(context),
        ),
      ),
    );
  }

  Widget _buildRegisterForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text('Create your account', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text('Multi-currency family finance, built for South Sudan.', style: TextStyle(color: BeelapayColors.ink500)),
          const SizedBox(height: 24),
          TextFormField(
            controller: _legalNameController,
            decoration: const InputDecoration(labelText: 'Legal name'),
            validator: (value) => (value == null || value.trim().length < 2) ? 'Enter your legal name' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number', hintText: '+211900000000'),
            validator: (value) => (value == null || value.trim().length < 8) ? 'Enter a valid phone number' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _countryController,
            decoration: const InputDecoration(labelText: 'Residence country (ISO code)'),
            validator: (value) => (value == null || value.trim().length != 2) ? 'Use a 2-letter country code' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (value) => (value == null || value.length < 10) ? 'At least 10 characters' : null,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(_errorMessage!, style: const TextStyle(color: BeelapayColors.danger)),
          ],
          const SizedBox(height: 24),
          PrimaryButton(label: 'Create account', loading: _submitting, onPressed: _submitRegister),
          const SizedBox(height: 16),
          TextButton(onPressed: () => context.go('/login'), child: const Text('Already have an account? Sign in')),
        ],
      ),
    );
  }

  Widget _buildOtpStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text('Verify your phone', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text('We sent a 6-digit code to ${_phoneController.text.trim()}.', style: const TextStyle(color: BeelapayColors.ink500)),
        if (_devCode != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: BeelapayColors.emerald100, borderRadius: BorderRadius.circular(BeelapayRadii.sm)),
            child: Text(
              'Sandbox mode — your code is $_devCode. This is never shown outside development/test environments.',
              style: const TextStyle(color: BeelapayColors.emerald700, fontSize: 12),
            ),
          ),
        ],
        const SizedBox(height: 28),
        Center(child: PinDotsInput(length: 6, onCompleted: _submitOtp)),
        if (_submitting) ...[const SizedBox(height: 20), const LoadingView()],
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: BeelapayColors.danger)),
        ],
      ],
    );
  }
}
