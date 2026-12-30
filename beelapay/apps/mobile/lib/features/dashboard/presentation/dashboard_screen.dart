import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/beelapay_widgets.dart';
import '../../../core/utils/money_format.dart';
import '../../auth/application/auth_providers.dart';
import '../../family/application/family_providers.dart';
import '../../wallet/application/wallet_providers.dart';
import '../../payments/application/payments_providers.dart';
import '../../fx/application/fx_providers.dart';

const _referenceCurrency = 'SSP'; // Home-market reference currency for the aggregated total below.

/// Screen 8 — Home dashboard. Implements every element the brief names
/// explicitly: total wallet balance, currency breakdown, quick actions,
/// recent transactions, family wallet information, account verification
/// status. The "total" is computed from real FX rates (`FxApi.fetchRate`),
/// never a naive sum of different currencies' minor units.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  List<Map<String, dynamic>> _wallets = [];
  final Map<String, Map<String, dynamic>> _balances = {};
  Map<String, dynamic>? _myFamily;
  List<Map<String, dynamic>> _recentPayments = [];
  BigInt? _totalMinorInReference;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final walletApi = ref.read(walletApiProvider);
      final wallets = await walletApi.listWallets();
      final balances = <String, Map<String, dynamic>>{};
      for (final wallet in wallets) {
        balances[wallet['id'] as String] = await walletApi.getBalance(wallet['id'] as String);
      }

      // Real-rate aggregation into one reference-currency total (never a
      // naive cross-currency sum of minor units).
      BigInt total = BigInt.zero;
      for (final wallet in wallets) {
        final currency = wallet['currency'] as String;
        final availableMinor = BigInt.tryParse(balances[wallet['id']]?['availableMinor'] as String? ?? '0') ?? BigInt.zero;
        if (currency == _referenceCurrency) {
          total += availableMinor;
          continue;
        }
        try {
          final rateResult = await ref.read(fxApiProvider).fetchRate(currency, _referenceCurrency);
          final rate = double.tryParse(rateResult['rate'].toString()) ?? 0;
          total += BigInt.from((availableMinor.toDouble()) * rate);
        } catch (_) {
          // Rate unavailable for this currency pair right now — leave it
          // out of the aggregate rather than guessing; its own balance is
          // still shown in the currency breakdown below.
        }
      }

      final family = await ref.read(familyApiProvider).myFamily();
      List<Map<String, dynamic>> recentPayments = [];
      try {
        recentPayments = await ref.read(paymentsApiProvider).listPayments();
        recentPayments.sort((a, b) => (b['createdAt'] as String? ?? '').compareTo(a['createdAt'] as String? ?? ''));
        recentPayments = recentPayments.take(5).toList();
      } catch (_) {
        // Recent transactions are best-effort on the dashboard.
      }

      if (mounted) {
        setState(() {
          _wallets = wallets;
          _balances
            ..clear()
            ..addAll(balances);
          _myFamily = family;
          _recentPayments = recentPayments;
          _totalMinorInReference = total;
        });
      }
    } catch (_) {
      // Dashboard degrades gracefully to whatever loaded; per-page errors
      // surface in detail on Wallet/Family screens themselves.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final legalName = (authState.profile?['legalName'] as String? ?? 'there').split(' ').first;
    final kycStatus = authState.profile?['kycStatus'] as String? ?? 'not_submitted';

    return Scaffold(
      appBar: AppBar(
        title: const Text('BeelaPay'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            tooltip: 'Notifications',
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile & security',
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Padding(padding: EdgeInsets.all(16), child: SkeletonCardList(count: 4))
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Welcome back, $legalName', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 16),

                    // --- Total wallet balance (hero card) -----------------
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: BeelapayGradients.heroDark,
                        borderRadius: BorderRadius.circular(BeelapayRadii.lg),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total balance (est.)', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          const SizedBox(height: 6),
                          Text(
                            '${minorToDisplay(_totalMinorInReference?.toString())} $_referenceCurrency',
                            style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Approximate — converted at current FX rates',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () => context.push('/kyc'),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  kycStatus == 'approved' ? Icons.verified_rounded : Icons.info_outline_rounded,
                                  color: kycStatus == 'approved' ? BeelapayColors.gold400 : Colors.white70,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  kycStatus == 'approved' ? 'Identity verified' : 'Verification: ${kycStatus.replaceAll('_', ' ')}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // --- Quick actions -------------------------------------
                    Row(
                      children: [
                        Expanded(child: _QuickAction(icon: Icons.add_rounded, label: 'Add money', onTap: () => context.push('/add-money'))),
                        const SizedBox(width: 10),
                        Expanded(child: _QuickAction(icon: Icons.north_east_rounded, label: 'Send', onTap: () => context.push('/send-money'))),
                        const SizedBox(width: 10),
                        Expanded(child: _QuickAction(icon: Icons.south_west_rounded, label: 'Receive', onTap: () => context.push('/receive-money'))),
                        const SizedBox(width: 10),
                        Expanded(child: _QuickAction(icon: Icons.qr_code_scanner_rounded, label: 'Scan', onTap: () => context.push('/scan'))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _QuickAction(icon: Icons.credit_card_rounded, label: 'Cards', onTap: () => context.push('/cards'))),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickAction(icon: Icons.savings_outlined, label: 'Savings for a child', onTap: () => context.push('/savings')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- Currency breakdown (premium wallet cards) ---------
                    Text('Your wallets', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (var i = 0; i < _wallets.length; i++) ...[
                      WalletGradientCard(
                        currencyLabel:
                            '${_wallets[i]['currency']} wallet${_wallets[i]['visibility'] == 'shared' ? ' (shared)' : ''}',
                        amountDisplay: minorToDisplay(_balances[_wallets[i]['id']]?['availableMinor'] as String?),
                        currency: _wallets[i]['currency'] as String? ?? '',
                        statusLabel: _wallets[i]['status'] as String?,
                        statusTone: toneForStatus(_wallets[i]['status'] as String? ?? ''),
                        gradient: walletGradientForIndex(i),
                        onTap: () => context.push('/wallet/${_wallets[i]['id']}'),
                      ),
                      if (i != _wallets.length - 1) const SizedBox(height: 12),
                    ],
                    if (_wallets.isEmpty)
                      SectionCard(onTap: () => context.push('/wallet'), child: const Text('No wallets yet — tap to create one')),
                    const SizedBox(height: 24),

                    // --- Family wallet information --------------------------
                    Text('Family', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    SectionCard(
                      onTap: () => context.push('/family'),
                      child: Text(
                        _myFamily != null ? 'Your role: ${_myFamily!['myMembership']['role']}' : 'Not in a family yet — tap to create or join one',
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- Recent transactions --------------------------------
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Recent transactions', style: Theme.of(context).textTheme.titleMedium),
                        TextButton(onPressed: () => context.push('/transactions'), child: const Text('View all')),
                      ],
                    ),
                    if (_recentPayments.isEmpty)
                      const Padding(padding: EdgeInsets.all(12), child: Text('No transactions yet.'))
                    else
                      for (final p in _recentPayments)
                        SectionCard(
                          onTap: () => context.push('/transactions/${p['id']}'),
                          child: Row(
                            children: [
                              Expanded(child: Text((p['type'] as String? ?? '').replaceAll('_', ' '))),
                              AmountText(
                                minorToDisplay(p['amountMinor'] as String?),
                                currency: p['currency'] as String? ?? '',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(width: 8),
                              StatusChip(label: p['status'] as String? ?? '', tone: toneForStatus(p['status'] as String? ?? '')),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(BeelapayRadii.md),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(BeelapayRadii.md),
          border: Border.all(color: BeelapayColors.ink300),
        ),
        child: Column(
          children: [
            Icon(icon, color: BeelapayColors.emerald600),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
