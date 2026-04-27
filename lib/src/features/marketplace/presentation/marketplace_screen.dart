import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/features/marketplace/application/marketplace_providers.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/sabitax_shell.dart';
import 'package:go_router/go_router.dart';

class MarketplaceScreen extends ConsumerStatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  ConsumerState<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends ConsumerState<MarketplaceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController =
      TabController(length: 4, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SabiTaxShell(
      pageTitle: 'Marketplace',
      activeMenuKey: 'marketplace',
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).colorScheme.onSurface,
            unselectedLabelColor:
                Theme.of(context).colorScheme.onSurfaceVariant,
            indicatorColor: Theme.of(context).colorScheme.primary,
            tabs: const [
              Tab(text: 'Agents'),
              Tab(text: 'Job Board'),
              Tab(text: 'Workspace'),
              Tab(text: 'Settings'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _AgentsTab(),
                _JobBoardTab(),
                _WorkspaceTab(),
                _MarketplaceSettingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentsTab extends ConsumerStatefulWidget {
  const _AgentsTab();

  @override
  ConsumerState<_AgentsTab> createState() => _AgentsTabState();
}

class _AgentsTabState extends ConsumerState<_AgentsTab> {
  final _introController = TextEditingController();
  String? _agentUserId;
  bool _sending = false;

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  Future<void> _reachOut() async {
    final user = ref.read(currentUserProvider);
    if (user == null || _agentUserId == null) return;
    final message = _introController.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a short message first.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(marketplaceServiceProvider).createAgentContactRequest(
            requesterUserId: user.id,
            targetAgentUserId: _agentUserId!,
            introMessage: message,
          );
      _introController.clear();
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request sent to agent.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not reach out right now. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final agentsAsync = ref.watch(marketplaceAgentProfilesProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: agentsAsync.when(
              data: (agents) {
                if (agents.isEmpty) {
                  return const Text('No agents are available yet.');
                }
                return Column(
                  children: agents.map((agent) {
                    final isTeam = agent.isSabiTaxTeam;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        child: Icon(isTeam
                            ? Icons.support_agent_outlined
                            : Icons.person_outline),
                      ),
                      title: Text(
                        isTeam
                            ? '${agent.displayName} (Top pick)'
                            : agent.displayName,
                      ),
                      subtitle: Text(
                        '${agent.headline}\n${agent.isActive ? 'Active now' : 'Not active'} • ${agent.verificationStatus}',
                      ),
                      isThreeLine: true,
                      trailing: OutlinedButton(
                        onPressed: agent.agentUserId.isEmpty
                            ? null
                            : () => setState(
                                () => _agentUserId = agent.agentUserId),
                        child: const Text('Reach Out'),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const SizedBox(
                  height: 80,
                  child: Center(child: CircularProgressIndicator())),
              error: (_, __) => const Text('Could not load agents right now.'),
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
                Text('Message Selected Agent',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _introController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Tell the agent what you need'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _sending ? null : _reachOut,
                  child: Text(_sending ? 'Sending...' : 'Send Request'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _JobBoardTab extends ConsumerStatefulWidget {
  const _JobBoardTab();

  @override
  ConsumerState<_JobBoardTab> createState() => _JobBoardTabState();
}

class _JobBoardTabState extends ConsumerState<_JobBoardTab> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _budgetController = TextEditingController(text: '120000');
  final _proposalPitchController = TextEditingController();
  final _proposalFeeController = TextEditingController(text: '100000');
  final _proposalDaysController = TextEditingController(text: '5');
  String _taxType = 'vat';
  String? _selectedRequestId;
  bool _posting = false;
  bool _proposing = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _budgetController.dispose();
    _proposalPitchController.dispose();
    _proposalFeeController.dispose();
    _proposalDaysController.dispose();
    super.dispose();
  }

  Future<void> _postRequest() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final budget = int.tryParse(_budgetController.text.trim()) ?? 0;
    if (title.isEmpty || description.isEmpty || budget <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter title, details, and budget.')),
      );
      return;
    }
    setState(() => _posting = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      await ref.read(marketplaceServiceProvider).createClientRequest(
            requesterUserId: user.id,
            requesterOrgId: orgId,
            title: title,
            description: description,
            taxType: _taxType,
            budgetMinKobo: budget,
            budgetMaxKobo: budget,
          );
      _titleController.clear();
      _descriptionController.clear();
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request posted successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not post request. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _sendProposal() async {
    final user = ref.read(currentUserProvider);
    final requestId = _selectedRequestId;
    if (user == null || requestId == null) return;
    final pitch = _proposalPitchController.text.trim();
    final fee = int.tryParse(_proposalFeeController.text.trim()) ?? 0;
    final days = int.tryParse(_proposalDaysController.text.trim()) ?? 0;
    if (pitch.isEmpty || fee <= 0 || days <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter proposal note, fee, and timeline.')),
      );
      return;
    }
    setState(() => _proposing = true);
    try {
      await ref.read(marketplaceServiceProvider).createProposal(
            requestId: requestId,
            proposerUserId: user.id,
            pitch: pitch,
            feeQuoteKobo: fee,
            deliveryDays: days,
          );
      _proposalPitchController.clear();
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offer sent to client.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not send offer. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _proposing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestsAsync = ref.watch(marketplaceOpenRequestsProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Post a Job',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Job title')),
                const SizedBox(height: 8),
                TextField(
                    controller: _descriptionController,
                    decoration:
                        const InputDecoration(labelText: 'Job details')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        initialValue: _taxType,
                        decoration:
                            const InputDecoration(labelText: 'Tax Type'),
                        items: const [
                          DropdownMenuItem(value: 'vat', child: Text('VAT')),
                          DropdownMenuItem(value: 'cit', child: Text('CIT')),
                          DropdownMenuItem(value: 'pit', child: Text('PIT')),
                          DropdownMenuItem(value: 'paye', child: Text('PAYE')),
                          DropdownMenuItem(
                              value: 'general', child: Text('General')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _taxType = value);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: TextField(
                        controller: _budgetController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Budget (kobo)'),
                      ),
                    ),
                    FilledButton(
                      onPressed: _posting ? null : _postRequest,
                      child: Text(_posting ? 'Posting...' : 'Post Job'),
                    ),
                  ],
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
                Text('Open Jobs',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                requestsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty)
                      return const Text('No open jobs right now.');
                    return Column(
                      children: rows.map((job) {
                        final selected = _selectedRequestId == job.id;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked),
                          title: Text(job.title),
                          subtitle: Text(
                              '${job.taxType.toUpperCase()} • Budget ₦${(job.budgetMaxKobo / 100).toStringAsFixed(2)}'),
                          trailing: OutlinedButton(
                            onPressed: () =>
                                setState(() => _selectedRequestId = job.id),
                            child: const Text('Select'),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 60,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load jobs right now.'),
                ),
                const Divider(height: 20),
                TextField(
                  controller: _proposalPitchController,
                  decoration: const InputDecoration(labelText: 'Proposal note'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: 170,
                      child: TextField(
                        controller: _proposalFeeController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Fee (kobo)'),
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: TextField(
                        controller: _proposalDaysController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Timeline (days)'),
                      ),
                    ),
                    FilledButton(
                      onPressed: _proposing ? null : _sendProposal,
                      child: Text(_proposing ? 'Sending...' : 'Send Offer'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WorkspaceTab extends ConsumerStatefulWidget {
  const _WorkspaceTab();

  @override
  ConsumerState<_WorkspaceTab> createState() => _WorkspaceTabState();
}

class _WorkspaceTabState extends ConsumerState<_WorkspaceTab> {
  final _messageController = TextEditingController();
  final _reportController = TextEditingController();
  String? _conversationId;
  bool _sending = false;
  bool _uploading = false;

  @override
  void dispose() {
    _messageController.dispose();
    _reportController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final user = ref.read(currentUserProvider);
    if (user == null || _conversationId == null) return;
    final body = _messageController.text.trim();
    if (body.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(marketplaceServiceProvider).sendMessage(
            conversationId: _conversationId!,
            senderUserId: user.id,
            body: body,
          );
      _messageController.clear();
      ref.read(marketplaceRefreshProvider.notifier).state++;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _shareFile() async {
    final user = ref.read(currentUserProvider);
    final conversationId = _conversationId;
    if (user == null || conversationId == null) return;
    final picked = await FilePicker.platform.pickFiles(withData: true);
    if (picked == null || picked.files.isEmpty) return;
    final file = picked.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) return;

    setState(() => _uploading = true);
    try {
      final orgId = await ref.read(currentOrgIdProvider.future);
      if (orgId == null || orgId.isEmpty) {
        throw Exception('Organization context not available.');
      }
      await ref.read(marketplaceServiceProvider).uploadConversationAttachment(
            orgId: orgId,
            conversationId: conversationId,
            senderUserId: user.id,
            bytes: bytes,
            fileName: file.name,
            mimeType: file.extension == null
                ? 'application/octet-stream'
                : 'application/${file.extension}',
          );
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File shared successfully.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not share file. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _reportSelectedChat() async {
    final user = ref.read(currentUserProvider);
    final conversationId = _conversationId;
    if (user == null || conversationId == null) return;
    final reason = _reportController.text.trim();
    if (reason.isEmpty) return;

    final messages = ref
            .read(marketplaceLiveMessagesByConversationProvider(conversationId))
            .valueOrNull ??
        const [];
    final targetMessageId = messages.isEmpty ? null : messages.last.id;
    try {
      await ref.read(marketplaceServiceProvider).createAbuseReport(
            reporterUserId: user.id,
            targetMessageId: targetMessageId,
            reason: reason,
          );
      _reportController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Report submitted. Our team will review it.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit report right now.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(marketplaceConversationsProvider);
    final managedAsync = ref.watch(marketplaceManagedAccountsProvider);
    final leadsAsync = ref.watch(marketplaceIncomingAgentLeadsProvider);
    final selectedConversationId = _conversationId ??
        (conversationsAsync.valueOrNull?.isNotEmpty == true
            ? conversationsAsync.valueOrNull!.first.id
            : null);
    if (_conversationId == null && selectedConversationId != null) {
      _conversationId = selectedConversationId;
    }
    final messagesAsync = ref.watch(
        marketplaceLiveMessagesByConversationProvider(
            selectedConversationId ?? ''));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Incoming Leads',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                leadsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty)
                      return const Text('No incoming leads yet.');
                    return Column(
                      children: rows.take(8).map((lead) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                              'Lead ${lead.id.substring(0, 8).toUpperCase()}'),
                          subtitle: Text(
                              '${lead.introMessage}\nStatus: ${lead.status}'),
                          isThreeLine: true,
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load leads right now.'),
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
                Text('Chats', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                conversationsAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) return const Text('No active chats.');
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: rows.map((chat) {
                        return ChoiceChip(
                          label: Text(chat.id.substring(0, 6).toUpperCase()),
                          selected: chat.id == _conversationId,
                          onSelected: (_) =>
                              setState(() => _conversationId = chat.id),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load chats right now.'),
                ),
                const SizedBox(height: 8),
                messagesAsync.when(
                  data: (rows) {
                    if (rows.isEmpty) return const Text('No messages yet.');
                    return Column(
                      children: rows.take(10).map((msg) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(msg.body),
                          subtitle: Text(msg.createdAt.split('T').first),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load messages right now.'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration:
                            const InputDecoration(labelText: 'Write message'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _sending ? null : _send,
                      child: Text(_sending ? 'Sending...' : 'Send'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _uploading ? null : _shareFile,
                      icon: const Icon(Icons.attach_file_outlined),
                      label: Text(_uploading ? 'Uploading...' : 'Share File'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _reportController,
                        decoration: const InputDecoration(
                            labelText: 'Report concern (optional)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _reportSelectedChat,
                      child: const Text('Report'),
                    ),
                  ],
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
                Text('Managed Accounts',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                managedAsync.when(
                  data: (rows) {
                    if (rows.isEmpty)
                      return const Text('No managed accounts yet.');
                    return Column(
                      children: rows.take(10).map((acc) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(acc.accountName),
                          subtitle: Text(
                              'Status: ${acc.status} • Next: ${acc.nextDeadline ?? '-'}'),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const SizedBox(
                      height: 50,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) =>
                      const Text('Could not load managed accounts right now.'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MarketplaceSettingsTab extends ConsumerStatefulWidget {
  const _MarketplaceSettingsTab();

  @override
  ConsumerState<_MarketplaceSettingsTab> createState() =>
      _MarketplaceSettingsTabState();
}

class _MarketplaceSettingsTabState
    extends ConsumerState<_MarketplaceSettingsTab> {
  final _displayNameController = TextEditingController();
  final _headlineController = TextEditingController();
  final _rateController = TextEditingController(text: '250000');
  final _trustUserIdController = TextEditingController();
  final _trustNoteController = TextEditingController();
  bool _isPublic = true;
  bool _saving = false;
  bool _savingTrust = false;
  String _trustStatus = 'standard';
  String _kycLevel = 'none';
  bool _isBlocked = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    _headlineController.dispose();
    _rateController.dispose();
    _trustUserIdController.dispose();
    _trustNoteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final displayName = _displayNameController.text.trim();
    final headline = _headlineController.text.trim();
    final rate = int.tryParse(_rateController.text.trim()) ?? 0;
    if (displayName.isEmpty || headline.isEmpty || rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter display name, headline, and rate.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(marketplaceServiceProvider).upsertAgentProfile(
            userId: user.id,
            displayName: displayName,
            headline: headline,
            hourlyRateKobo: rate,
            isPublic: _isPublic,
          );
      ref.read(marketplaceRefreshProvider.notifier).state++;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marketplace profile saved.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not save marketplace profile. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _resolveReport(String reportId, String status) async {
    try {
      await ref.read(marketplaceServiceProvider).resolveAbuseReport(
            reportId: reportId,
            status: status,
            resolutionNote: 'Updated from marketplace moderation panel.',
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

  Future<void> _saveTrustFlag() async {
    final userId = _trustUserIdController.text.trim();
    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter a user ID to update trust status.')),
      );
      return;
    }
    setState(() => _savingTrust = true);
    try {
      await ref.read(marketplaceServiceProvider).setUserTrustFlag(
            userId: userId,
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
        const SnackBar(content: Text('Trust flag saved.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save trust flag right now.')),
      );
    } finally {
      if (mounted) setState(() => _savingTrust = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeamAsync = ref.watch(marketplaceIsSabiTaxTeamMemberProvider);
    final reportsAsync = ref.watch(marketplaceAbuseReportsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Marketplace Profile',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _displayNameController,
                  decoration: const InputDecoration(labelText: 'Display Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _headlineController,
                  decoration: const InputDecoration(labelText: 'Headline'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _rateController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Rate (kobo/hour)'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _isPublic,
                  onChanged: (value) => setState(() => _isPublic = value),
                  title: const Text('Show profile publicly'),
                  contentPadding: EdgeInsets.zero,
                ),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Save'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        isTeamAsync.when(
          data: (isTeam) {
            if (!isTeam) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'Moderation tools are available to SabiTax team members only.'),
                ),
              );
            }
            return Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Trust & Safety',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                context.push('/admin/marketplace-moderation'),
                            icon: const Icon(Icons.open_in_new_outlined),
                            label: const Text('Open Full Moderation Console'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _trustUserIdController,
                          decoration: const InputDecoration(
                            labelText: 'Target User ID',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            SizedBox(
                              width: 180,
                              child: DropdownButtonFormField<String>(
                                initialValue: _trustStatus,
                                decoration: const InputDecoration(
                                    labelText: 'Trust Status'),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'standard',
                                      child: Text('Standard')),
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
                              width: 180,
                              child: DropdownButtonFormField<String>(
                                initialValue: _kycLevel,
                                decoration: const InputDecoration(
                                    labelText: 'KYC Level'),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'none', child: Text('None')),
                                  DropdownMenuItem(
                                      value: 'basic', child: Text('Basic')),
                                  DropdownMenuItem(
                                      value: 'enhanced',
                                      child: Text('Enhanced')),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _kycLevel = value);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          value: _isBlocked,
                          onChanged: (value) =>
                              setState(() => _isBlocked = value),
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Block from marketplace'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _trustNoteController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Moderation Note',
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: _savingTrust ? null : _saveTrustFlag,
                          child: Text(
                              _savingTrust ? 'Saving...' : 'Save Trust Flag'),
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
                        Text('Abuse Reports Queue',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        reportsAsync.when(
                          data: (rows) {
                            if (rows.isEmpty) {
                              return const Text(
                                  'No reports to review right now.');
                            }
                            return Column(
                              children: rows.take(12).map((report) {
                                final open = report.status == 'open' ||
                                    report.status == 'in_review';
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(report.reason),
                                  subtitle: Text(
                                      'Status: ${report.status} • Reporter: ${report.reporterUserId.substring(0, 8)}'),
                                  trailing: open
                                      ? Wrap(
                                          spacing: 8,
                                          children: [
                                            OutlinedButton(
                                              onPressed: () => _resolveReport(
                                                  report.id, 'resolved'),
                                              child: const Text('Resolve'),
                                            ),
                                            OutlinedButton(
                                              onPressed: () => _resolveReport(
                                                  report.id, 'rejected'),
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
                            height: 50,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (_, __) =>
                              const Text('Could not load reports right now.'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (_, __) => const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Could not load moderation tools right now.'),
            ),
          ),
        ),
      ],
    );
  }
}
