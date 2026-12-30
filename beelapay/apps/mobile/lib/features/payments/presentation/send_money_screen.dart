import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/beelapay_widgets.dart';
import '../../../core/widgets/pin_dots_input.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/network/network_exception.dart';
import '../../../core/utils/submission_guard.dart';
import '../../wallet/application/wallet_providers.dart';
import '../application/payments_providers.dart';

enum _Destination { ownWallet, beneficiary, external }

/// Screen 12 — Send money. A single, dedicated flow for every payment
/// type Module M07 supports (own-wallet transfer, saved-beneficiary
/// transfer, external payout), replacing the generic type dropdown that
/// used to live inside PaymentsScreen. Never shows the payment as
/// succeeded until the backend has actually settled it — a `validated`
/// payment still requires the PIN-confirm step below before it is final.
class SendMoneyScreen extends ConsumerStatefulWidget {
  const SendMoneyScreen({super.key, this.initialSourceWalletId, this.prefillDestinationWalletId});
  final String? initialSourceWalletId;

  /// Pre-fills the "my wallet" destination field — set when this screen is
  /// reached from the QR scanner (screen 21) after scanning another
  /// user's `beelapay://wallet/<id>` receive-money code.
  final String? prefillDestinationWalletId;

  @override
  ConsumerState<SendMoneyScreen> createState() => _SendMoneyScreenState();
}

class _SendMoneyScreenState extends ConsumerState<SendMoneyScreen> {
  List<Map<String, dynamic>> _wallets = [];
  List<Map<String, dynamic>> _beneficiaries = [];
  bool _loading = true;
  String? _error;
  bool _submitting = false;

  String? _sourceWalletId;
  _Destination _destination = _Destination.ownWallet;
  final _ownWalletIdController = TextEditingController();
  String? _beneficiaryId;
  final _amountController = TextEditingController();
  final _memoController = TextEditingController();
  final _guard = SubmissionGuardNotifier();

  Map<String, dynamic>? _pendingPayment; // 'validated' — awaiting PIN confirm
  Map<String, dynamic>? _settledPayment;

  @override
  void initState() {
    super.initState();
    _sourceWalletId = widget.initialSourceWalletId;
    if (widget.prefillDestinationWalletId != null) {
      _destination = _Destination.ownWallet;
      _ownWalletIdController.text = widget.prefillDestinationWalletId!;
    }
    _load();
  }

  @override
  void dispose() {
    _ownWalletIdController.dispose();
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        ref.read(walletApiProvider).listWallets(),
        ref.read(paymentsApiProvider).listBeneficiaries(),
      ]);
      if (!mounted) return;
      setState(() {
        _wallets = results[0];
        _beneficiaries = (results[1]).where((b) => b['type'] == 'internal').toList();
        _sourceWalletId ??= _wallets.isNotEmpty ? _wallets.first['id'] as String : null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _paymentType => switch (_destination) {
        _Destination.ownWallet => 'wallet_transfer',
        _Destination.beneficiary => 'p2p_transfer',
        _Destination.external => 'external_payout',
      };

  Future<void> _submit() async {
    final amountMajor = double.tryParse(_amountController.text);
    if (amountMajor == null || amountMajor <= 0 || _sourceWalletId == null) {
      setState(() => _error = 'Enter a valid amount.');
      return;
    }
    if (_destination == _Destination.ownWallet && _ownWalletIdController.text.trim().isEmpty) {
      setState(() => _error = 'Enter the destination wallet ID.');
      return;
    }
    if (_destination != _Destination.ownWallet && _beneficiaryId == null) {
      setState(() => _error = 'Choose a beneficiary.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final source = _wallets.firstWhere((w) => w['id'] == _sourceWalletId);
      final payment = await _guard.run(() => ref.read(paymentsApiProvider).initiatePayment(
            type: _paymentType,
            sourceWalletId: _sourceWalletId!,
            destinationWalletId: _destination == _Destination.ownWallet ? _ownWalletIdController.text.trim() : null,
            beneficiaryId: _destination != _Destination.ownWallet ? _beneficiaryId : null,
            amountMinor: (amountMajor * 100).round().toString(),
            currency: source['currency'] as String,
            memo: _memoController.text,
            idempotencyKey: _guard.idempotencyKey,
          ));
      if (mounted && payment != null) setState(() => _pendingPayment = payment);
    } catch (error) {
      setState(() => _error = describeNetworkError(error).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _confirmWithPin(String pin) async {
    final paymentId = _pendingPayment!['id'] as String;
    setState(() => _error = null);
    try {
      final result = await ref.read(paymentsApiProvider).confirmPayment(paymentId, pin);
      if (mounted) {
        setState(() {
          _settledPayment = result;
          _pendingPayment = null;
        });
      }
    } catch (error) {
      setState(() => _error = describeNetworkError(error).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: LoadingView());

    if (_settledPayment != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Send money')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_rounded, color: BeelapayColors.success, size: 56),
                const SizedBox(height: 16),
                Text('Payment ${_settledPayment!['status']}', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Done', onPressed: () => context.go('/')),
              ],
            ),
          ),
        ),
      );
    }

    if (_pendingPayment != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Confirm payment'),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _pendingPayment = null)),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                AmountText(
                  minorToDisplay(_pendingPayment!['amountMinor'] as String?),
                  currency: _pendingPayment!['currency'] as String? ?? '',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (paymentCostNote(_pendingPayment!) case final note?) ...[
                  const SizedBox(height: 8),
                  Text(note, textAlign: TextAlign.center),
                ],
                const SizedBox(height: 8),
                const Text('Enter your transaction PIN to send this payment.', textAlign: TextAlign.center),
                const SizedBox(height: 32),
                PinDotsInput(length: 4, onCompleted: _confirmWithPin),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: BeelapayColors.danger)),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Send money')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                value: _sourceWalletId,
                decoration: const InputDecoration(labelText: 'From wallet'),
                items: _wallets
                    .map((w) => DropdownMenuItem(value: w['id'] as String, child: Text('${w['currency']} wallet')))
                    .toList(),
                onChanged: (value) => setState(() => _sourceWalletId = value),
              ),
              const SizedBox(height: 16),
              SegmentedButton<_Destination>(
                segments: const [
                  ButtonSegment(value: _Destination.ownWallet, label: Text('My wallet'), icon: Icon(Icons.wallet_rounded)),
                  ButtonSegment(value: _Destination.beneficiary, label: Text('Person'), icon: Icon(Icons.person_rounded)),
                  ButtonSegment(value: _Destination.external, label: Text('External'), icon: Icon(Icons.account_balance_rounded)),
                ],
                selected: {_destination},
                onSelectionChanged: (set) => setState(() {
                  _destination = set.first;
                  _beneficiaryId = null;
                }),
              ),
              const SizedBox(height: 16),
              if (_destination == _Destination.ownWallet)
                TextField(
                  controller: _ownWalletIdController,
                  decoration: const InputDecoration(labelText: 'Destination wallet ID'),
                )
              else
                DropdownButtonFormField<String>(
                  value: _beneficiaryId,
                  decoration: InputDecoration(
                    labelText: _destination == _Destination.beneficiary ? 'Send to' : 'Beneficiary',
                  ),
                  items: _beneficiaries
                      .map((b) => DropdownMenuItem(value: b['id'] as String, child: Text(b['label'] as String? ?? '')))
                      .toList(),
                  onChanged: (value) => setState(() => _beneficiaryId = value),
                ),
              if (_destination != _Destination.ownWallet && _beneficiaries.isEmpty) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.push('/beneficiaries'),
                  child: const Text('Add a beneficiary first'),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _memoController,
                decoration: const InputDecoration(labelText: 'Memo (optional)'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: BeelapayColors.danger)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(label: 'Review & send', loading: _submitting, onPressed: _sourceWalletId == null ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}
