import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/network/network_exception.dart';
import '../../../core/utils/money_format.dart';
import '../application/wallet_providers.dart';

/// Wallet details & transaction history (Modules M04/M05). Mirrors
/// apps/web/src/features/wallet/WalletDetailPage.jsx.
class WalletDetailScreen extends ConsumerStatefulWidget {
  const WalletDetailScreen({super.key, required this.walletId});

  final String walletId;

  @override
  ConsumerState<WalletDetailScreen> createState() => _WalletDetailScreenState();
}

class _WalletDetailScreenState extends ConsumerState<WalletDetailScreen> {
  Map<String, dynamic>? _wallet;
  Map<String, dynamic>? _balance;
  List<Map<String, dynamic>> _history = [];
  bool _loading = true;
  String? _message;

  final _destinationController = TextEditingController();
  final _amountController = TextEditingController();
  final _memoController = TextEditingController();
  final _pinController = TextEditingController();
  final _freezeReasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _amountController.dispose();
    _memoController.dispose();
    _pinController.dispose();
    _freezeReasonController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(walletApiProvider);
      final results = await Future.wait([
        api.getWallet(widget.walletId),
        api.getBalance(widget.walletId),
        api.getHistory(widget.walletId),
      ]);
      if (mounted) {
        setState(() {
          _wallet = results[0] as Map<String, dynamic>;
          _balance = results[1] as Map<String, dynamic>;
          _history = results[2] as List<Map<String, dynamic>>;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not load this wallet.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _freeze() async {
    try {
      await ref.read(walletApiProvider).freezeWallet(widget.walletId, reason: _freezeReasonController.text);
      _freezeReasonController.clear();
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not freeze this wallet.');
    }
  }

  Future<void> _unfreeze() async {
    try {
      await ref.read(walletApiProvider).unfreezeWallet(widget.walletId);
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not unfreeze this wallet.');
    }
  }

  Future<void> _transfer() async {
    final amountMajor = double.tryParse(_amountController.text);
    if (amountMajor == null || _destinationController.text.isEmpty) return;
    final pin = _pinController.text;
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _message = 'Enter your transaction PIN to send.');
      return;
    }
    _pinController.clear();
    final amountMinor = (amountMajor * 100).round().toString();
    try {
      await ref.read(walletApiProvider).transfer(
            fromWalletId: widget.walletId,
            toWalletId: _destinationController.text.trim(),
            amountMinor: amountMinor,
            pin: pin,
            idempotencyKey: const Uuid().v4(),
            memo: _memoController.text,
          );
      _destinationController.clear();
      _amountController.clear();
      _memoController.clear();
      setState(() => _message = 'Transfer complete.');
      await _load();
    } on Object catch (error) {
      setState(() => _message = 'Transfer failed: ${describeNetworkError(error).message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _wallet == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final wallet = _wallet!;
    return Scaffold(
      appBar: AppBar(title: Text('${wallet['currency']} wallet')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_message != null) ...[
              Text(_message!, style: const TextStyle(color: Colors.blueGrey)),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add money'),
                    onPressed: () => context.push('/add-money?walletId=${widget.walletId}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.north_east_rounded),
                    label: const Text('Send'),
                    onPressed: () => context.push('/send-money?from=${widget.walletId}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.4,
              children: [
                _StatTile(label: 'Available', value: minorToDisplay(_balance?['availableMinor'] as String?)),
                _StatTile(label: 'Ledger', value: minorToDisplay(_balance?['ledgerMinor'] as String?)),
                _StatTile(label: 'Held', value: minorToDisplay(_balance?['heldMinor'] as String?)),
                _StatTile(label: 'Pending', value: minorToDisplay(_balance?['pendingMinor'] as String?)),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text('Status: ${wallet['status']}'),
                    const Spacer(),
                    if (wallet['status'] == 'active')
                      OutlinedButton(
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Freeze this wallet?'),
                            content: TextField(
                              controller: _freezeReasonController,
                              decoration: const InputDecoration(labelText: 'Reason'),
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                              FilledButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _freeze();
                                },
                                child: const Text('Freeze'),
                              ),
                            ],
                          ),
                        ),
                        child: const Text('Freeze'),
                      ),
                    if (wallet['status'] == 'frozen' && wallet['frozenBy'] != 'customer')
                      const Text('This wallet was frozen by BeelaPay. Please contact support.'),
                    if (wallet['status'] == 'frozen' && wallet['frozenBy'] == 'customer')
                      FilledButton(onPressed: _unfreeze, child: const Text('Unfreeze')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Send from this wallet', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _destinationController,
                      decoration: const InputDecoration(labelText: 'Destination wallet ID'),
                    ),
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'Amount (${wallet['currency']})'),
                    ),
                    TextField(
                      controller: _memoController,
                      decoration: const InputDecoration(labelText: 'Memo (optional)'),
                    ),
                    TextField(
                      controller: _pinController,
                      obscureText: true,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Transaction PIN', counterText: ''),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: wallet['status'] == 'active' ? _transfer : null,
                      child: const Text('Send'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Transaction history', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final entry in _history)
              ListTile(
                dense: true,
                title: Text('${entry['description'] ?? (entry['transactionType'] as String? ?? '').replaceAll('_', ' ')}  ${entry['direction'] == 'debit' ? '-' : '+'}'
                    '${minorToDisplay(entry['amountMinor'] as String?)}'),
                subtitle: Text((entry['createdAt'] ?? '').toString()),
              ),
            if (_history.isEmpty) const Text('No transactions yet.'),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
