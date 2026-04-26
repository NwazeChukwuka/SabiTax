import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/auth/presentation/admin_guard.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';

class TaxLawAdminScreen extends ConsumerWidget {
  const TaxLawAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configsAsync = ref.watch(taxLawConfigsProvider);
    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tax Law Admin'),
          actions: [
            TextButton.icon(
              onPressed: () => context.go('/admin/tax-laws/audit'),
              icon: const Icon(Icons.history),
              label: const Text('Audit Trail'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showEditorDialog(context, ref),
          child: const Icon(Icons.add),
        ),
        body: configsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Failed to load laws: $error')),
          data: (configs) {
            if (configs.isEmpty) {
              return const Center(
                child: Text('No law configs found. Add one to start managing rates.'),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: configs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final config = configs[index];
                return Card(
                  child: ListTile(
                    title: Text('${config.regimeKey.toUpperCase()} - ${config.taxType.toUpperCase()}'),
                    subtitle: Text(
                      'Years: ${config.assessmentYearStart}'
                      '${config.assessmentYearEnd == null ? '+' : ' to ${config.assessmentYearEnd}'}'
                      '\nReviewed by: ${config.reviewedBy ?? 'N/A'}'
                      '\nReviewed at: ${config.reviewedAt?.toIso8601String() ?? 'Not reviewed'}',
                    ),
                    isThreeLine: true,
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                      Chip(
                        label: Text(config.status),
                        backgroundColor: _statusColor(config.status),
                      ),
                        ..._workflowButtons(context, ref, config),
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _showEditorDialog(context, ref, existing: config),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: config.id == null
                              ? null
                              : () async {
                                  await ref.read(taxLawConfigRepositoryProvider).delete(config.id!);
                                  ref.invalidate(taxLawConfigsProvider);
                                },
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'published':
      return Colors.green.withValues(alpha: 0.15);
    case 'pending_review':
      return Colors.amber.withValues(alpha: 0.2);
    case 'archived':
      return Colors.blueGrey.withValues(alpha: 0.18);
    default:
      return Colors.orange.withValues(alpha: 0.18);
  }
}

List<Widget> _workflowButtons(
  BuildContext context,
  WidgetRef ref,
  TaxLawConfigRecord config,
) {
  final userId = ref.read(currentUserProvider)?.id;
  if (userId == null || config.id == null) return const [];

  Future<void> runAction(String nextStatus, String actionLabel) async {
    final reason = await _askReason(context, actionLabel);
    if (reason == null || reason.trim().isEmpty) return;
    try {
      if (nextStatus == 'published') {
        final allConfigs = await ref.read(taxLawConfigRepositoryProvider).fetchAll();
        final hasConflict = _hasPublishConflict(allConfigs, config);
        if (hasConflict) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Cannot publish: overlapping active reviewed/published config exists for this regime and tax type.',
                ),
              ),
            );
          }
          return;
        }
      }
      await ref.read(taxLawConfigRepositoryProvider).updateWorkflowStatus(
            id: config.id!,
            status: nextStatus,
            reason: reason.trim(),
            reviewerId: userId,
          );
      ref.invalidate(taxLawConfigsProvider);
      ref.invalidate(taxLawConfigAuditProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Workflow action failed: $e')),
        );
      }
    }
  }

  if (config.status == 'draft') {
    return [
      IconButton(
        tooltip: 'Submit for review',
        icon: const Icon(Icons.send_outlined),
        onPressed: () => runAction('pending_review', 'Submit for review'),
      ),
    ];
  }
  if (config.status == 'pending_review') {
    return [
      IconButton(
        tooltip: 'Approve and publish',
        icon: const Icon(Icons.verified_outlined),
        onPressed: () => runAction('published', 'Approve and publish'),
      ),
      IconButton(
        tooltip: 'Reject to draft',
        icon: const Icon(Icons.undo_outlined),
        onPressed: () => runAction('draft', 'Reject to draft'),
      ),
    ];
  }
  if (config.status == 'published') {
    return [
      IconButton(
        tooltip: 'Archive',
        icon: const Icon(Icons.archive_outlined),
        onPressed: () => runAction('archived', 'Archive law config'),
      ),
    ];
  }
  if (config.status == 'archived') {
    return [
      IconButton(
        tooltip: 'Restore to draft',
        icon: const Icon(Icons.unarchive_outlined),
        onPressed: () => runAction('draft', 'Restore to draft'),
      ),
    ];
  }
  return const [];
}

bool _hasPublishConflict(List<TaxLawConfigRecord> configs, TaxLawConfigRecord target) {
  final targetEnd = target.assessmentYearEnd ?? 9999;
  for (final config in configs) {
    if (config.id == target.id) continue;
    if (config.regimeKey != target.regimeKey || config.taxType != target.taxType) continue;
    if (!config.isActive) continue;
    if (config.status != 'pending_review' && config.status != 'published') continue;
    final start = config.assessmentYearStart;
    final end = config.assessmentYearEnd ?? 9999;
    final overlaps = target.assessmentYearStart <= end && start <= targetEnd;
    if (overlaps) return true;
  }
  return false;
}

Future<String?> _askReason(BuildContext context, String title) async {
  final controller = TextEditingController();
  String? error;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason (required)',
                    alignLabelWithHint: true,
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!, style: const TextStyle(color: Colors.red)),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final value = controller.text.trim();
                  if (value.isEmpty) {
                    setState(() => error = 'Reason is required.');
                    return;
                  }
                  Navigator.of(dialogContext).pop(value);
                },
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> _showEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  TaxLawConfigRecord? existing,
}) async {
  final regimeController = TextEditingController(text: existing?.regimeKey ?? 'legacy');
  final typeController = TextEditingController(text: existing?.taxType ?? 'pit');
  final startController =
      TextEditingController(text: (existing?.assessmentYearStart ?? DateTime.now().year).toString());
  final endController = TextEditingController(
    text: existing?.assessmentYearEnd?.toString() ?? '',
  );
  final legalController = TextEditingController(
    text: existing?.legalCitations.join('\n') ?? '',
  );
  final configController = TextEditingController(
    text: const JsonEncoder.withIndent('  ')
        .convert(existing?.configJson ?? <String, dynamic>{}),
  );
  final reasonController = TextEditingController(
    text: existing?.changeReason ?? '',
  );
  String status = existing?.status ?? 'draft';
  String? error;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(existing == null ? 'Create Law Config' : 'Edit Law Config'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: regimeController,
                      decoration: const InputDecoration(labelText: 'Regime Key (legacy / nta_2025)'),
                    ),
                    TextField(
                      controller: typeController,
                      decoration: const InputDecoration(labelText: 'Tax Type (pit/cit/vat/cgt)'),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      items: const [
                        DropdownMenuItem(value: 'draft', child: Text('Draft')),
                        DropdownMenuItem(value: 'pending_review', child: Text('Pending Review')),
                        DropdownMenuItem(value: 'published', child: Text('Published')),
                        DropdownMenuItem(value: 'archived', child: Text('Archived')),
                      ],
                      decoration: const InputDecoration(labelText: 'Status'),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            status = value;
                          });
                        }
                      },
                    ),
                    TextField(
                      controller: startController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Assessment Year Start'),
                    ),
                    TextField(
                      controller: endController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Assessment Year End (optional)'),
                    ),
                    TextField(
                      controller: legalController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Legal Citations (one per line)',
                      ),
                    ),
                    TextField(
                      controller: configController,
                      maxLines: 12,
                      decoration: const InputDecoration(
                        labelText: 'Config JSON',
                        alignLabelWithHint: true,
                      ),
                    ),
                    TextField(
                      controller: reasonController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Change Reason (required)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(error!, style: const TextStyle(color: Colors.red)),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    final parsedConfig = jsonDecode(configController.text) as Map<String, dynamic>;
                    final parsedStart = int.parse(startController.text.trim());
                    final parsedEnd = endController.text.trim().isEmpty
                        ? null
                        : int.parse(endController.text.trim());
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) {
                      throw StateError('Change reason is required.');
                    }

                    final existingConfigs =
                        await ref.read(taxLawConfigRepositoryProvider).fetchAll();
                    final hasOverlap = _hasOverlappingWindow(
                      configs: existingConfigs,
                      currentId: existing?.id,
                      regimeKey: regimeController.text.trim(),
                      taxType: typeController.text.trim().toLowerCase(),
                      startYear: parsedStart,
                      endYear: parsedEnd,
                    );
                    if (hasOverlap) {
                      throw StateError(
                        'Another config already overlaps this year range for same regime and tax type.',
                      );
                    }

                    final payload = TaxLawConfigRecord(
                      id: existing?.id,
                      regimeKey: regimeController.text.trim(),
                      taxType: typeController.text.trim().toLowerCase(),
                      assessmentYearStart: parsedStart,
                      assessmentYearEnd: parsedEnd,
                      configJson: parsedConfig,
                      status: status,
                      publishedAt: status == 'published' ? DateTime.now() : null,
                      changeReason: reason,
                      legalCitations: legalController.text
                          .split('\n')
                          .map((line) => line.trim())
                          .where((line) => line.isNotEmpty)
                          .toList(),
                    );
                    await ref.read(taxLawConfigRepositoryProvider).upsert(payload);
                    ref.invalidate(taxLawConfigsProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  } catch (e) {
                    setState(() {
                      error = 'Validation failed: $e';
                    });
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );
}

bool _hasOverlappingWindow({
  required List<TaxLawConfigRecord> configs,
  required int? currentId,
  required String regimeKey,
  required String taxType,
  required int startYear,
  required int? endYear,
}) {
  final currentEnd = endYear ?? 9999;
  for (final config in configs) {
    if (config.id == currentId) continue;
    if (config.regimeKey != regimeKey || config.taxType != taxType) continue;
    if (!config.isActive) continue;
    final existingStart = config.assessmentYearStart;
    final existingEnd = config.assessmentYearEnd ?? 9999;
    final overlaps = startYear <= existingEnd && existingStart <= currentEnd;
    if (overlaps) {
      return true;
    }
  }
  return false;
}
