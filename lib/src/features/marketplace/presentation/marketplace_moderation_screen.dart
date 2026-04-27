import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/sabitax_shell.dart';
import 'package:sabi_tax/src/features/marketplace/application/marketplace_providers.dart';

class MarketplaceModerationScreen extends ConsumerStatefulWidget {
  const MarketplaceModerationScreen({super.key});

  @override
  ConsumerState<MarketplaceModerationScreen> createState() =>
      _MarketplaceModerationScreenState();
}

class _MarketplaceModerationScreenState
    extends ConsumerState<MarketplaceModerationScreen> {
  final _userSearchController = TextEditingController();
  final _trustNoteController = TextEditingController();
  String _trustStatus = 'standard';
  String _kycLevel = 'none';
  bool _isBlocked = false;
  bool _savingTrust = false;

  @override
  void dispose() {
    _userSearchController.dispose();
    _trustNoteController.dispose();
    super.dispose();
  }

  Future<void> _resolveReport(String id, String status) async {
    try {
      await ref.read(marketplaceServiceProvider).resolveAbuseReport(
            reportId: id,
            status: status,
            resolutionNote: 'Updated from admin moderation screen.',
          );
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report marked as $status.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update report right now.')),
      );
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String actionLabel,
  }) async {
    final decision = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    return decision == true;
  }

  Future<void> _saveTrustForSelectedUser(String selectedUserId) async {
    if (selectedUserId.isEmpty) return;
    setState(() => _savingTrust = true);
    try {
      await ref.read(marketplaceServiceProvider).setUserTrustFlag(
            userId: selectedUserId,
            trustStatus: _trustStatus,
            kycLevel: _kycLevel,
            isBlocked: _isBlocked,
            notes: _trustNoteController.text.trim().isEmpty
                ? null
                : _trustNoteController.text.trim(),
          );
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Trust settings applied to selected user.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not update trust settings right now.')),
      );
    } finally {
      if (mounted) setState(() => _savingTrust = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeamAsync = ref.watch(marketplaceIsSabiTaxTeamMemberProvider);
    final reportsAsync = ref.watch(marketplaceModerationReportsProvider);
    final trustFlagsAsync = ref.watch(marketplaceTrustFlagsProvider);
    final auditAsync = ref.watch(marketplaceModerationAuditProvider);
    final filter = ref.watch(marketplaceModerationStatusFilterProvider);
    final page = ref.watch(marketplaceModerationPageProvider);
    final selectedUserId =
        ref.watch(marketplaceModerationSelectedUserProvider) ?? '';
    final userReportsAsync =
        ref.watch(marketplaceReportsByUserProvider(selectedUserId));
    final userTrustAsync =
        ref.watch(marketplaceTrustFlagByUserProvider(selectedUserId));
    final userAuditAsync =
        ref.watch(marketplaceModerationAuditByUserProvider(selectedUserId));

    return SabiTaxShell(
      pageTitle: 'Marketplace Moderation',
      activeMenuKey: 'settings',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          isTeamAsync.when(
            data: (isTeam) => isTeam
                ? const SizedBox.shrink()
                : const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                          'Access denied. This page is available to SabiTax moderation team only.'),
                    ),
                  ),
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (_, __) => const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Could not verify access right now.'),
              ),
            ),
          ),
          if (isTeamAsync.valueOrNull == true) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 220,
                      child: DropdownButtonFormField<String>(
                        initialValue: filter,
                        decoration:
                            const InputDecoration(labelText: 'Report Status'),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(value: 'open', child: Text('Open')),
                          DropdownMenuItem(
                              value: 'in_review', child: Text('In Review')),
                          DropdownMenuItem(
                              value: 'resolved', child: Text('Resolved')),
                          DropdownMenuItem(
                              value: 'rejected', child: Text('Rejected')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          ref
                              .read(marketplaceModerationStatusFilterProvider
                                  .notifier)
                              .state = value;
                          ref
                              .read(marketplaceModerationPageProvider.notifier)
                              .state = 0;
                        },
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: page <= 0
                          ? null
                          : () {
                              ref
                                  .read(marketplaceModerationPageProvider
                                      .notifier)
                                  .state = page - 1;
                            },
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Prev'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        ref
                            .read(marketplaceModerationPageProvider.notifier)
                            .state = page + 1;
                      },
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Next'),
                    ),
                    Text('Page ${page + 1}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('User Investigation',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _userSearchController,
                            decoration: const InputDecoration(
                              labelText: 'User ID',
                              hintText: 'Paste full Supabase user ID',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            final value = _userSearchController.text.trim();
                            ref
                                .read(marketplaceModerationSelectedUserProvider
                                    .notifier)
                                .state = value.isEmpty ? null : value;
                          },
                          child: const Text('Load'),
                        ),
                      ],
                    ),
                    if (selectedUserId.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text('Investigating: $selectedUserId'),
                      const SizedBox(height: 8),
                      userTrustAsync.when(
                        data: (trust) {
                          if (trust != null &&
                              _trustStatus == 'standard' &&
                              _kycLevel == 'none' &&
                              _isBlocked == false &&
                              _trustNoteController.text.isEmpty) {
                            _trustStatus = trust.trustStatus;
                            _kycLevel = trust.kycLevel;
                            _isBlocked = trust.isBlocked;
                            _trustNoteController.text = trust.notes ?? '';
                          }
                          return Text(
                            trust == null
                                ? 'Trust profile: none'
                                : 'Trust profile: ${trust.trustStatus} • KYC ${trust.kycLevel} • ${trust.isBlocked ? 'Blocked' : 'Active'}',
                          );
                        },
                        loading: () => const Text('Loading trust profile...'),
                        error: (_, __) =>
                            const Text('Could not load trust profile.'),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 170,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('trust-$_trustStatus'),
                              initialValue: _trustStatus,
                              decoration: const InputDecoration(
                                  labelText: 'Trust Status'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'standard', child: Text('Standard')),
                                DropdownMenuItem(
                                    value: 'trusted', child: Text('Trusted')),
                                DropdownMenuItem(
                                    value: 'high_risk',
                                    child: Text('High Risk')),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _trustStatus = value);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 170,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('kyc-$_kycLevel'),
                              initialValue: _kycLevel,
                              decoration:
                                  const InputDecoration(labelText: 'KYC'),
                              items: const [
                                DropdownMenuItem(
                                    value: 'none', child: Text('None')),
                                DropdownMenuItem(
                                    value: 'basic', child: Text('Basic')),
                                DropdownMenuItem(
                                    value: 'enhanced', child: Text('Enhanced')),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _kycLevel = value);
                              },
                            ),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _isBlocked,
                        onChanged: (value) =>
                            setState(() => _isBlocked = value),
                        title: const Text('Blocked in marketplace'),
                      ),
                      TextField(
                        controller: _trustNoteController,
                        maxLines: 2,
                        decoration:
                            const InputDecoration(labelText: 'Moderation Note'),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: _savingTrust
                                ? null
                                : () async {
                                    final confirmed = await _confirmAction(
                                      title: 'Apply Trust Update?',
                                      message:
                                          'This will update trust settings for the selected user.',
                                      actionLabel: 'Apply',
                                    );
                                    if (!confirmed) return;
                                    await _saveTrustForSelectedUser(
                                        selectedUserId);
                                  },
                            child: Text(_savingTrust
                                ? 'Saving...'
                                : 'Apply to Selected User'),
                          ),
                          OutlinedButton(
                            onPressed: _savingTrust
                                ? null
                                : () {
                                    setState(() {
                                      _trustStatus = 'high_risk';
                                      _kycLevel = 'none';
                                      _isBlocked = true;
                                      _trustNoteController.text =
                                          'Quick action: blocked + high risk.';
                                    });
                                  },
                            child: const Text('Block + High Risk'),
                          ),
                          OutlinedButton(
                            onPressed: _savingTrust
                                ? null
                                : () {
                                    setState(() {
                                      _trustStatus = 'standard';
                                      _isBlocked = false;
                                      _trustNoteController.text =
                                          'Quick action: access restored.';
                                    });
                                  },
                            child: const Text('Clear Block'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      userReportsAsync.when(
                        data: (rows) =>
                            Text('Reports linked to user: ${rows.length}'),
                        loading: () => const Text('Loading user reports...'),
                        error: (_, __) =>
                            const Text('Could not load user reports.'),
                      ),
                      const SizedBox(height: 8),
                      userAuditAsync.when(
                        data: (rows) =>
                            Text('Moderation actions linked: ${rows.length}'),
                        loading: () => const Text('Loading user actions...'),
                        error: (_, __) =>
                            const Text('Could not load user actions.'),
                      ),
                      const SizedBox(height: 8),
                      userReportsAsync.when(
                        data: (rows) {
                          if (rows.isEmpty) {
                            return const Text(
                                'No report history for this user.');
                          }
                          return Column(
                            children: rows.take(10).map((report) {
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(report.reason),
                                subtitle: Text(
                                    'Status: ${report.status} • ${report.createdAt.split('T').first}'),
                              );
                            }).toList(),
                          );
                        },
                        loading: () => const SizedBox(
                          height: 40,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, __) =>
                            const Text('Could not load report history.'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reports Queue',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    reportsAsync.when(
                      data: (rows) {
                        if (rows.isEmpty) {
                          return const Text(
                              'No reports found for this filter.');
                        }
                        return Column(
                          children: rows.map((report) {
                            final canAct = report.status == 'open' ||
                                report.status == 'in_review';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(report.reason),
                              subtitle: Text(
                                  'Status: ${report.status} • Reporter: ${report.reporterUserId.substring(0, 8)} • ${report.createdAt.split('T').first}'),
                              leading: Chip(
                                label: Text(report.status),
                                avatar: Icon(
                                  report.status == 'resolved'
                                      ? Icons.check_circle_outline
                                      : report.status == 'rejected'
                                          ? Icons.cancel_outlined
                                          : report.status == 'in_review'
                                              ? Icons.visibility_outlined
                                              : Icons.flag_outlined,
                                  size: 16,
                                ),
                              ),
                              trailing: canAct
                                  ? Wrap(
                                      spacing: 8,
                                      children: [
                                        OutlinedButton(
                                          onPressed: () async {
                                            final confirmed =
                                                await _confirmAction(
                                              title: 'Move Report to Review?',
                                              message:
                                                  'This marks the report as in review.',
                                              actionLabel: 'Mark In Review',
                                            );
                                            if (!confirmed) return;
                                            await _resolveReport(
                                                report.id, 'in_review');
                                          },
                                          child: const Text('Review'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () async {
                                            final confirmed =
                                                await _confirmAction(
                                              title: 'Resolve Report?',
                                              message:
                                                  'This marks the report as resolved.',
                                              actionLabel: 'Resolve',
                                            );
                                            if (!confirmed) return;
                                            await _resolveReport(
                                                report.id, 'resolved');
                                          },
                                          child: const Text('Resolve'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () async {
                                            final confirmed =
                                                await _confirmAction(
                                              title: 'Reject Report?',
                                              message:
                                                  'This closes the report as rejected.',
                                              actionLabel: 'Reject',
                                            );
                                            if (!confirmed) return;
                                            await _resolveReport(
                                                report.id, 'rejected');
                                          },
                                          child: const Text('Reject'),
                                        ),
                                      ],
                                    )
                                  : null,
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) =>
                          const Text('Could not load report queue right now.'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Trust History',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    trustFlagsAsync.when(
                      data: (rows) {
                        if (rows.isEmpty) {
                          return const Text('No trust updates yet.');
                        }
                        return Column(
                          children: rows.take(15).map((item) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(item.userId),
                              subtitle: Text(
                                  '${item.trustStatus} • KYC ${item.kycLevel} • ${item.isBlocked ? 'Blocked' : 'Active'}'),
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) =>
                          const Text('Could not load trust history right now.'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Moderation Audit Trail',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    auditAsync.when(
                      data: (rows) {
                        if (rows.isEmpty)
                          return const Text(
                              'No moderation actions logged yet.');
                        return Column(
                          children: rows.take(20).map((row) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(row.actionType),
                              subtitle: Text(
                                  'Actor: ${row.actorUserId.substring(0, 8)} • ${row.createdAt.split('T').first}'),
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const SizedBox(
                        height: 60,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, __) => const Text(
                          'Could not load moderation audit logs right now.'),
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
