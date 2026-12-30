import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/money_format.dart';
import '../../wallet/application/wallet_providers.dart';
import '../application/payments_providers.dart';
import 'bank_picker.dart';

const _beneficiaryTypes = ['internal', 'bank_ssipss', 'mobile_money_momo', 'mobile_money_mgurush'];
const _paymentTypes = ['wallet_transfer', 'p2p_transfer', 'external_payout'];

/// Payment Orchestration (Module M07): beneficiaries, initiate/confirm a
/// payment, payment status + receipts, and in-app notifications. Mirrors
/// apps/web/src/features/payments/PaymentsPage.jsx.
class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  List<Map<String, dynamic>> _wallets = [];
  List<Map<String, dynamic>> _beneficiaries = [];
  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;
  String? _message;

  // Payment form state.
  String _type = 'wallet_transfer';
  String? _sourceWalletId;
  String _destinationWalletId = '';
  String? _beneficiaryId;
  final _amountController = TextEditingController();
  final _memoController = TextEditingController();
  bool _sending = false;

  // Beneficiary form state.
  String _newBeneficiaryType = 'internal';
  final _labelController = TextEditingController();
  final _phoneController = TextEditingController();
  final _accountRefController = TextEditingController();
  String? _bankCode;
  final _beneficiaryCurrencyController = TextEditingController(text: 'SSP');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    _labelController.dispose();
    _phoneController.dispose();
    _accountRefController.dispose();
    _beneficiaryCurrencyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(paymentsApiProvider);
      final results = await Future.wait([
        ref.read(walletApiProvider).listWallets(),
        api.listBeneficiaries(),
        api.listPayments(),
        api.listNotifications(),
      ]);
      if (mounted) {
        setState(() {
          _wallets = results[0];
          _beneficiaries = results[1];
          _payments = results[2];
          _notifications = results[3];
        });
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not load payments.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _internalBeneficiaries =>
      _beneficiaries.where((b) => b['type'] == 'internal').toList();
  List<Map<String, dynamic>> get _externalBeneficiaries =>
      _beneficiaries.where((b) => b['type'] != 'internal').toList();

  Future<void> _sendPayment() async {
    final amountMajor = double.tryParse(_amountController.text);
    if (amountMajor == null || _sourceWalletId == null) return;
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      final sourceWallet = _wallets.firstWhere((w) => w['id'] == _sourceWalletId);
      await ref.read(paymentsApiProvider).initiatePayment(
            type: _type,
            sourceWalletId: _sourceWalletId!,
            destinationWalletId: _type != 'external_payout' && _destinationWalletId.isNotEmpty ? _destinationWalletId : null,
            beneficiaryId: _type != 'wallet_transfer' ? _beneficiaryId : null,
            amountMinor: (amountMajor * 100).round().toString(),
            currency: sourceWallet['currency'] as String,
            memo: _memoController.text,
            idempotencyKey: const Uuid().v4(),
          );
      _amountController.clear();
      _memoController.clear();
      setState(() {
        _destinationWalletId = '';
        _beneficiaryId = null;
        _message = 'Payment initiated — confirm it with your PIN below.';
      });
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not initiate payment.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _addBeneficiary() async {
    try {
      await ref.read(paymentsApiProvider).createBeneficiary(
            type: _newBeneficiaryType,
            label: _labelController.text,
            phone: _newBeneficiaryType == 'internal' ? _phoneController.text : null,
            accountRef: _newBeneficiaryType == 'internal' ? null : _accountRefController.text,
            bankCode: _newBeneficiaryType == 'bank_ssipss' ? _bankCode : null,
            currency: _beneficiaryCurrencyController.text.toUpperCase(),
          );
      _labelController.clear();
      _phoneController.clear();
      _accountRefController.clear();
      _bankCode = null;
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not save beneficiary.');
    }
  }

  Future<void> _confirmPayment(Map<String, dynamic> payment) async {
    final pin = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Enter your transaction PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (paymentCostNote(payment) case final note?) Text(note),
              TextField(
                controller: controller,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Confirm')),
          ],
        );
      },
    );
    if (pin == null || pin.isEmpty) return;
    try {
      await ref.read(paymentsApiProvider).confirmPayment(payment['id'] as String, pin);
      await _load();
    } catch (_) {
      setState(() => _message = 'Confirmation failed — check your PIN.');
    }
  }

  Future<void> _showReceipt(String paymentId) async {
    try {
      final receipt = await ref.read(paymentsApiProvider).getReceipt(paymentId);
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Receipt ${receipt['receiptNumber']}'),
          content: Text(
            '${minorToDisplay(receipt['amountMinor'] as String?)} ${receipt['currency']} '
            '(fee ${minorToDisplay(receiptFeeMinor(receipt))} ${receipt['currency']}) via ${receipt['rail']}',
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        ),
      );
    } catch (_) {
      setState(() => _message = 'Receipt not available yet.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payments')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_message != null) ...[
                    Text(_message!, style: const TextStyle(color: Colors.blueGrey)),
                    const SizedBox(height: 12),
                  ],
                  if (_notifications.any((n) => n['readAt'] == null)) ...[
                    Text('Notifications', style: Theme.of(context).textTheme.titleMedium),
                    for (final n in _notifications.where((n) => n['readAt'] == null))
                      Card(
                        child: ListTile(
                          title: Text(n['title'] as String? ?? ''),
                          subtitle: Text(n['body'] as String? ?? ''),
                          trailing: TextButton(
                            onPressed: () async {
                              await ref.read(paymentsApiProvider).markNotificationRead(n['id'] as String);
                              await _load();
                            },
                            child: const Text('Mark read'),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                  Text('Send a payment', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _type,
                    decoration: const InputDecoration(labelText: 'Payment type'),
                    items: _paymentTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (value) => setState(() {
                      _type = value ?? _type;
                      _destinationWalletId = '';
                      _beneficiaryId = null;
                    }),
                  ),
                  DropdownButtonFormField<String>(
                    value: _sourceWalletId,
                    decoration: const InputDecoration(labelText: 'From wallet'),
                    items: _wallets
                        .map((w) => DropdownMenuItem(
                              value: w['id'] as String,
                              child: Text('${w['currency']} ${w['visibility'] == 'shared' ? '(family shared)' : '(private)'}'),
                            ))
                        .toList(),
                    onChanged: (value) => setState(() => _sourceWalletId = value),
                  ),
                  if (_type == 'wallet_transfer')
                    TextField(
                      decoration: const InputDecoration(labelText: 'To wallet ID (your own, or family shared)'),
                      onChanged: (value) => _destinationWalletId = value,
                    ),
                  if (_type == 'p2p_transfer') ...[
                    DropdownButtonFormField<String>(
                      value: _beneficiaryId,
                      decoration: const InputDecoration(labelText: 'Saved beneficiary (optional)'),
                      items: _internalBeneficiaries
                          .map((b) => DropdownMenuItem(value: b['id'] as String, child: Text(b['label'] as String)))
                          .toList(),
                      onChanged: (value) => setState(() => _beneficiaryId = value),
                    ),
                    if (_beneficiaryId == null)
                      TextField(
                        decoration: const InputDecoration(labelText: 'Destination wallet ID'),
                        onChanged: (value) => _destinationWalletId = value,
                      ),
                  ],
                  if (_type == 'external_payout')
                    DropdownButtonFormField<String>(
                      value: _beneficiaryId,
                      decoration: const InputDecoration(labelText: 'Beneficiary'),
                      items: _externalBeneficiaries
                          .map((b) => DropdownMenuItem(value: b['id'] as String, child: Text('${b['label']} (${b['type']})')))
                          .toList(),
                      onChanged: (value) => setState(() => _beneficiaryId = value),
                    ),
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Amount'),
                  ),
                  TextField(
                    controller: _memoController,
                    decoration: const InputDecoration(labelText: 'Memo (optional)'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _sending || _sourceWalletId == null ? null : _sendPayment,
                    child: const Text('Initiate payment'),
                  ),
                  const Divider(height: 32),
                  Text('Beneficiaries', style: Theme.of(context).textTheme.titleMedium),
                  for (final b in _beneficiaries)
                    ListTile(
                      title: Text(b['label'] as String? ?? ''),
                      subtitle: Text(b['type'] as String? ?? ''),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await ref.read(paymentsApiProvider).removeBeneficiary(b['id'] as String);
                          await _load();
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _newBeneficiaryType,
                    decoration: const InputDecoration(labelText: 'New beneficiary type'),
                    items: _beneficiaryTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (value) => setState(() => _newBeneficiaryType = value ?? _newBeneficiaryType),
                  ),
                  TextField(controller: _labelController, decoration: const InputDecoration(labelText: 'Label')),
                  if (_newBeneficiaryType == 'internal')
                    TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Their phone number'))
                  else ...[
                    TextField(
                      controller: _accountRefController,
                      decoration: InputDecoration(
                        labelText: _newBeneficiaryType == 'bank_ssipss' ? 'Bank account number' : 'Mobile money number',
                      ),
                    ),
                    if (_newBeneficiaryType == 'bank_ssipss')
                      BankPicker(value: _bankCode, onChanged: (code) => setState(() => _bankCode = code)),
                  ],
                  TextField(controller: _beneficiaryCurrencyController, decoration: const InputDecoration(labelText: 'Currency')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: _addBeneficiary, child: const Text('Save beneficiary')),
                  const Divider(height: 32),
                  Text('Your payments', style: Theme.of(context).textTheme.titleMedium),
                  for (final p in _payments)
                    Card(
                      child: ListTile(
                        title: Text('${p['type']} / ${p['rail']} — ${minorToDisplay(p['amountMinor'] as String?)} ${p['currency']}'),
                        subtitle: Text('Status: ${p['status']}'),
                        trailing: p['status'] == 'validated'
                            ? TextButton(onPressed: () => _confirmPayment(p), child: const Text('Confirm'))
                            : p['status'] == 'settled'
                                ? TextButton(onPressed: () => _showReceipt(p['id'] as String), child: const Text('Receipt'))
                                : null,
                      ),
                    ),
                  if (_payments.isEmpty) const Text('No payments yet.'),
                ],
              ),
            ),
    );
  }
}
