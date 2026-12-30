import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/money_format.dart';
import '../../wallet/application/wallet_providers.dart';
import '../application/fx_providers.dart';

const _activeCurrencies = ['SSP', 'USD'];

/// Currency conversion (Module M06): quote → lock → convert. Mirrors
/// apps/web/src/features/fx/FxPage.jsx.
class FxScreen extends ConsumerStatefulWidget {
  const FxScreen({super.key});

  @override
  ConsumerState<FxScreen> createState() => _FxScreenState();
}

class _FxScreenState extends ConsumerState<FxScreen> {
  String _sourceCurrency = 'SSP';
  String _targetCurrency = 'USD';
  final _amountController = TextEditingController();
  Map<String, dynamic>? _quote;
  List<Map<String, dynamic>> _wallets = [];
  String? _sourceWalletId;
  String? _targetWalletId;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadWallets();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadWallets() async {
    final wallets = await ref.read(walletApiProvider).listWallets();
    if (mounted) setState(() => _wallets = wallets);
  }

  List<Map<String, dynamic>> _walletsFor(String currency) =>
      _wallets.where((w) => w['currency'] == currency).toList();

  Future<void> _getQuote() async {
    final amountMajor = double.tryParse(_amountController.text);
    if (amountMajor == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final quote = await ref.read(fxApiProvider).createQuote(
            sourceCurrency: _sourceCurrency,
            targetCurrency: _targetCurrency,
            sourceAmountMinor: (amountMajor * 100).round().toString(),
          );
      setState(() => _quote = quote);
    } catch (_) {
      setState(() => _message = 'Could not get a quote.');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _lock() async {
    if (_quote == null) return;
    try {
      final quote = await ref.read(fxApiProvider).lockQuote(_quote!['id'] as String);
      setState(() => _quote = quote);
    } catch (_) {
      setState(() => _message = 'Could not lock this quote (it may have expired).');
    }
  }

  Future<void> _convert() async {
    if (_quote == null || _sourceWalletId == null || _targetWalletId == null) return;
    setState(() => _busy = true);
    try {
      final result = await ref.read(fxApiProvider).convertQuote(
            _quote!['id'] as String,
            sourceWalletId: _sourceWalletId!,
            targetWalletId: _targetWalletId!,
            idempotencyKey: const Uuid().v4(),
          );
      setState(() {
        _quote = result['quote'] as Map<String, dynamic>;
        _message = 'Conversion complete.';
      });
    } catch (_) {
      setState(() => _message = 'Conversion failed.');
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Convert currency')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_message != null) ...[
            Text(_message!, style: const TextStyle(color: Colors.blueGrey)),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _sourceCurrency,
                  decoration: const InputDecoration(labelText: 'From'),
                  items: _activeCurrencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (value) => setState(() {
                    _sourceCurrency = value ?? _sourceCurrency;
                    if (_targetCurrency == _sourceCurrency) {
                      _targetCurrency = _activeCurrencies.firstWhere((c) => c != _sourceCurrency);
                    }
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _targetCurrency,
                  decoration: const InputDecoration(labelText: 'To'),
                  items: _activeCurrencies
                      .where((c) => c != _sourceCurrency)
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) => setState(() => _targetCurrency = value ?? _targetCurrency),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Amount ($_sourceCurrency)'),
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : _getQuote, child: const Text('Get quote')),
          if (_quote != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rate (incl. spread): ${_quote!['effectiveRate']}'),
                    Text('Fee: ${minorToDisplay(_quote!['feeMinor'] as String?)} ${_quote!['sourceCurrency']}'),
                    Text("You'll receive: ${minorToDisplay(_quote!['targetAmountMinor'] as String?)} ${_quote!['targetCurrency']}"),
                    Text('Status: ${_quote!['status']}'),
                    const SizedBox(height: 12),
                    if (_quote!['status'] == 'active')
                      OutlinedButton(onPressed: _lock, child: const Text('Lock quote')),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _sourceWalletId,
                      decoration: InputDecoration(labelText: 'Source wallet (${_quote!['sourceCurrency']})'),
                      items: _walletsFor(_quote!['sourceCurrency'] as String)
                          .map((w) => DropdownMenuItem(value: w['id'] as String, child: Text(w['id'] as String)))
                          .toList(),
                      onChanged: (value) => setState(() => _sourceWalletId = value),
                    ),
                    DropdownButtonFormField<String>(
                      value: _targetWalletId,
                      decoration: InputDecoration(labelText: 'Target wallet (${_quote!['targetCurrency']})'),
                      items: _walletsFor(_quote!['targetCurrency'] as String)
                          .map((w) => DropdownMenuItem(value: w['id'] as String, child: Text(w['id'] as String)))
                          .toList(),
                      onChanged: (value) => setState(() => _targetWalletId = value),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: _busy || _sourceWalletId == null || _targetWalletId == null || _quote!['status'] == 'consumed'
                          ? null
                          : _convert,
                      child: const Text('Convert now'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
