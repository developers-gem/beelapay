import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/application/auth_providers.dart';
import '../application/family_providers.dart';

const _sharedWalletPermissions = ['view', 'initiate_transaction', 'approve_transaction'];

/// Family & relationship management (Module M03). Mirrors
/// apps/web/src/features/family/FamilyPage.jsx — the master account holder
/// manages permitted shared-wallet activity without gaining access to a
/// private attached-account wallet (enforced server-side; this screen only
/// ever reads/writes the shared wallet and member permissions).
class FamilyScreen extends ConsumerStatefulWidget {
  const FamilyScreen({super.key});

  @override
  ConsumerState<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends ConsumerState<FamilyScreen> {
  Map<String, dynamic>? _family;
  Map<String, dynamic>? _myMembership;
  List<Map<String, dynamic>> _members = [];
  bool _loading = true;
  String? _message;
  String? _devToken;

  final _familyNameController = TextEditingController();
  final _invitationTokenController = TextEditingController();
  final _invitePhoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _familyNameController.dispose();
    _invitationTokenController.dispose();
    _invitePhoneController.dispose();
    super.dispose();
  }

  String get _myUserId => (ref.read(authControllerProvider).profile?['id'] as String?) ?? '';

  bool get _isMaster => _myMembership?['role'] == 'master';

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final result = await ref.read(familyApiProvider).myFamily();
      if (result == null) {
        if (mounted) setState(() {
          _family = null;
          _myMembership = null;
          _members = [];
        });
      } else {
        final family = result['family'] as Map<String, dynamic>;
        final members = await ref.read(familyApiProvider).listMembers(family['id'] as String);
        if (mounted) setState(() {
          _family = family;
          _myMembership = result['myMembership'] as Map<String, dynamic>;
          _members = members;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not load your family.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createFamily() async {
    try {
      await ref.read(familyApiProvider).createFamily(name: _familyNameController.text);
      _familyNameController.clear();
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not create a family (you may already belong to one).');
    }
  }

  Future<void> _acceptInvitation() async {
    try {
      await ref.read(familyApiProvider).acceptInvitation(token: _invitationTokenController.text.trim());
      _invitationTokenController.clear();
      await _load();
    } catch (_) {
      setState(() => _message = 'That invitation token is invalid, expired, or already used.');
    }
  }

  Future<void> _invite() async {
    try {
      final result = await ref
          .read(familyApiProvider)
          .createInvitation(_family!['id'] as String, phone: _invitePhoneController.text.trim());
      _invitePhoneController.clear();
      setState(() => _devToken = result['devToken'] as String?);
    } catch (_) {
      setState(() => _message = 'Could not send that invitation.');
    }
  }

  Future<void> _togglePermission(Map<String, dynamic> member, String permission) async {
    final current = List<String>.from(member['sharedWalletPermissions'] as List? ?? []);
    final updated = current.contains(permission)
        ? (current..remove(permission))
        : (current..add(permission));
    try {
      await ref
          .read(familyApiProvider)
          .updateMember(_family!['id'] as String, member['userId'] as String, sharedWalletPermissions: updated);
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not update permissions.');
    }
  }

  Future<void> _toggleSuspend(Map<String, dynamic> member) async {
    final newStatus = member['status'] == 'suspended' ? 'active' : 'suspended';
    try {
      await ref.read(familyApiProvider).updateMember(_family!['id'] as String, member['userId'] as String, status: newStatus);
      await _load();
    } catch (_) {
      setState(() => _message = 'Could not update this member.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family')),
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
                  if (_family == null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Start a family', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _familyNameController,
                              decoration: const InputDecoration(labelText: 'Family name'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton(onPressed: _createFamily, child: const Text('Create family')),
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
                            Text('Have an invitation?', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _invitationTokenController,
                              decoration: const InputDecoration(labelText: 'Invitation token'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton(onPressed: _acceptInvitation, child: const Text('Join family')),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_family!['name'] ?? 'Family', style: Theme.of(context).textTheme.titleMedium),
                            Text('Your role: ${_myMembership?['role']}'),
                            if (_family!['sharedWalletId'] != null)
                              TextButton(
                                onPressed: () => context.push('/wallet/${_family!['sharedWalletId']}'),
                                child: const Text('View shared wallet'),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_isMaster) ...[
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Invite an attached account', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _invitePhoneController,
                                decoration: const InputDecoration(labelText: 'Phone number'),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(onPressed: _invite, child: const Text('Send invitation')),
                              if (_devToken != null) ...[
                                const SizedBox(height: 8),
                                SelectableText('Sandbox invitation token: $_devToken'),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text('Members', style: Theme.of(context).textTheme.titleMedium),
                    for (final member in _members)
                      Card(
                        margin: const EdgeInsets.only(top: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${member['role']} · ${member['status']}'),
                              if (_isMaster || member['userId'] == _myUserId) ...[
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final permission in _sharedWalletPermissions)
                                      FilterChip(
                                        label: Text(permission),
                                        selected: (member['sharedWalletPermissions'] as List? ?? [])
                                            .contains(permission),
                                        onSelected: _isMaster && member['role'] != 'master'
                                            ? (_) => _togglePermission(member, permission)
                                            : null,
                                      ),
                                  ],
                                ),
                                if (_isMaster && member['role'] != 'master') ...[
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: () => _toggleSuspend(member),
                                        child: Text(member['status'] == 'suspended' ? 'Reactivate' : 'Suspend'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          final dailyLimits = member['dailyLimitMinor'] as Map<String, dynamic>?;
                                          final monthlyLimits = member['monthlyLimitMinor'] as Map<String, dynamic>?;
                                          context.push(
                                            '/family/${_family!['id']}/members/${member['userId']}/limits',
                                            extra: {
                                              'memberLabel': (member['userId'] as String?) ?? 'member',
                                              'dailyLimitMinor': dailyLimits?['SSP'] as String?,
                                              'monthlyLimitMinor': monthlyLimits?['SSP'] as String?,
                                            },
                                          );
                                        },
                                        child: const Text('Spending limits'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}
