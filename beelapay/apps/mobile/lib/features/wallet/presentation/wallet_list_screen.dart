import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/money_format.dart';
import '../application/wallet_providers.dart';

const _activeCurrencies = ['SSP', 'USD'];

/// Wallet dashboard (Module M04). Mirrors
/// apps/web/src/features/wallet/WalletListPage.jsx.
class WalletListScreen extends ConsumerStatefulWidget {
  const WalletListScreen({super.key});

  @override
  ConsumerState<WalletListScreen> createState() => _WalletListScreenState();
}

class _WalletListScreenState extends ConsumerState<WalletListScreen> {
  List<Map<String, dynamic>> _wallets = [];
  final Map<String, Map<String, dynamic>> _balances = {};
  bool _loading = true;
  String? _error;
  String _newCurrency = _activeCurrencies.first;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(walletApiProvider);
      final wallets = await api.listWallets();
      final balances = <String, Map<String, dynamic>>{};
      for (final wallet in wallets) {
        balances[wallet['id'] as String] = await api.getBalance(wallet['id'] as String);
      }
      if (mounted) {
        setState(() {
          _wallets = wallets;
          _balances
            ..clear()
            ..addAll(balances);
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load your wallets.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createWallet() async {
    try {
      await ref.read(walletApiProvider).createWallet(currency: _newCurrency);
      await _load();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not create that wallet (it may already exist).');
    }
  }

  Future<void> _activate(String id) async {
    await ref.read(walletApiProvider).activateWallet(id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wallets')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 12),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _newCurrency,
                              decoration: const InputDecoration(labelText: 'New wallet currency'),
                              items: _activeCurrencies
                                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                  .toList(),
                              onChanged: (value) => setState(() => _newCurrency = value ?? _newCurrency),
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(onPressed: _createWallet, child: const Text('Create')),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final wallet in _wallets)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        title: Text(
                          '${wallet['currency']} wallet${wallet['visibility'] == 'shared' ? ' (shared)' : ''}',
                        ),
                        subtitle: Text(
                          'Status: ${wallet['status']}  ·  Available: '
                          '${minorToDisplay(_balances[wallet['id']]?['availableMinor'] as String?)}',
                        ),
                        trailing: wallet['status'] == 'pending'
                            ? TextButton(
                                onPressed: () => _activate(wallet['id'] as String),
                                child: const Text('Activate'),
                              )
                            : const Icon(Icons.chevron_right),
                        onTap: () => context.push('/wallet/${wallet['id']}'),
                      ),
                    ),
                  if (_wallets.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Text('No wallets yet — create one above.'),
                    ),
                ],
              ),
            ),
    );
  }
}
