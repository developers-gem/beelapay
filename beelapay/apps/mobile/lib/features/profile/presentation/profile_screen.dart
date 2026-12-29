import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/beelapay_theme.dart';
import '../../../core/widgets/beelapay_widgets.dart';
import '../../auth/application/auth_providers.dart';

/// Screen 24 — Profile and settings. Account details plus navigation into
/// the dedicated Security settings (screen 25) and Help & support
/// (screen 26) screens — PIN and device management now live there, not
/// duplicated here.
String _initial(String? name) {
  final trimmed = name?.trim();
  if (trimmed == null || trimmed.isEmpty) return '?';
  return trimmed.substring(0, 1).toUpperCase();
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider).profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: BeelapayColors.emerald100,
                  child: Text(
                    _initial(profile?['legalName'] as String?),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: BeelapayColors.emerald700),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile?['legalName'] as String? ?? '—', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(profile?['phone'] as String? ?? '—', style: const TextStyle(color: BeelapayColors.ink500)),
                    ],
                  ),
                ),
                StatusChip(
                  label: profile?['kycStatus'] as String? ?? 'not submitted',
                  tone: toneForStatus(profile?['kycStatus'] as String? ?? ''),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _MenuTile(icon: Icons.verified_user_outlined, label: 'Identity verification (KYC)', onTap: () => context.push('/kyc')),
          _MenuTile(icon: Icons.people_outline_rounded, label: 'Beneficiaries', onTap: () => context.push('/beneficiaries')),
          _MenuTile(icon: Icons.security_rounded, label: 'Security', onTap: () => context.push('/security')),
          _MenuTile(icon: Icons.help_outline_rounded, label: 'Help & support', onTap: () => context.push('/help')),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Sign out',
            icon: Icons.logout_rounded,
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SectionCard(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: BeelapayColors.emerald600),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
            const Icon(Icons.chevron_right_rounded, color: BeelapayColors.ink300),
          ],
        ),
      ),
    );
  }
}
