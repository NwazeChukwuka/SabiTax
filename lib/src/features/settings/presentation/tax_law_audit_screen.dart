import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:sabi_tax/src/features/auth/presentation/admin_guard.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';

class TaxLawAuditScreen extends ConsumerStatefulWidget {
  const TaxLawAuditScreen({super.key});

  @override
  ConsumerState<TaxLawAuditScreen> createState() => _TaxLawAuditScreenState();
}

class _TaxLawAuditScreenState extends ConsumerState<TaxLawAuditScreen> {
  String _actionFilter = 'all';
  String _regimeFilter = 'all';
  String _taxTypeFilter = 'all';
  DateTime? _fromDate;
  DateTime? _toDate;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auditAsync = ref.watch(taxLawConfigAuditProvider);
    final lawConfigsAsync = ref.watch(taxLawConfigsProvider);
    final query = ref.watch(auditTrailQueryProvider);
    final formatter = DateFormat('yyyy-MM-dd HH:mm');

    return AdminGuard(
      child: Scaffold(
        appBar: AppBar(title: const Text('Tax Rule History')),
        body: auditAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => const Center(child: Text('Could not load history right now.')),
          data: (entries) {
            if (entries.isEmpty) {
              return const Center(child: Text('No changes recorded yet.'));
            }
            final actions = const ['all', 'insert', 'update', 'delete'];
            final lawConfigs = lawConfigsAsync.valueOrNull ?? const <TaxLawConfigRecord>[];
            final regimes = <String>{'all', ...lawConfigs.map((e) => e.regimeKey)}.toList()..sort();
            final taxTypes = <String>{'all', ...lawConfigs.map((e) => e.taxType)}.toList()..sort();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 220,
                        child: TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            labelText: 'Search reason or content',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      _FilterDropdown(
                        label: 'Action',
                        value: _actionFilter,
                        options: actions,
                        onChanged: (value) => setState(() => _actionFilter = value),
                      ),
                      _FilterDropdown(
                        label: 'Regime',
                        value: _regimeFilter,
                        options: regimes.toList()..sort(),
                        onChanged: (value) => setState(() => _regimeFilter = value),
                      ),
                      _FilterDropdown(
                        label: 'Tax Type',
                        value: _taxTypeFilter,
                        options: taxTypes.toList()..sort(),
                        onChanged: (value) => setState(() => _taxTypeFilter = value),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            initialDate: _fromDate ?? DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() => _fromDate = picked);
                          }
                        },
                        icon: const Icon(Icons.event),
                        label: Text(
                          _fromDate == null
                              ? 'From'
                              : DateFormat('yyyy-MM-dd').format(_fromDate!),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            initialDate: _toDate ?? DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() => _toDate = picked);
                          }
                        },
                        icon: const Icon(Icons.event_available),
                        label: Text(
                          _toDate == null
                              ? 'To'
                              : DateFormat('yyyy-MM-dd').format(_toDate!),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _actionFilter = 'all';
                            _regimeFilter = 'all';
                            _taxTypeFilter = 'all';
                            _fromDate = null;
                            _toDate = null;
                            _searchController.clear();
                          });
                        },
                        child: const Text('Clear'),
                      ),
                      FilledButton(
                        onPressed: () {
                          ref.read(auditTrailQueryProvider.notifier).state = query.copyWith(
                                offset: 0,
                                action: _actionFilter,
                                regimeKey: _regimeFilter,
                                taxType: _taxTypeFilter,
                                fromDate: _fromDate,
                                toDate: _toDate,
                                search: _searchController.text.trim(),
                              );
                        },
                        child: const Text('Apply Filters'),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _exportCurrentPageCsv(context, entries),
                        child: const Text('Copy CSV'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final entry = entries[index];
                      final config = entry.newData ?? entry.previousData ?? const <String, dynamic>{};
                      final previousPretty = _prettyJson(entry.previousData);
                      final nextPretty = _prettyJson(entry.newData);
                      return Card(
                        child: ExpansionTile(
                          title: Text(
                            '${entry.action.toUpperCase()} • '
                            '${config['regime_key'] ?? '-'} / ${config['tax_type'] ?? '-'}',
                          ),
                          subtitle: Text(
                            'Changed: ${formatter.format(entry.changedAt)}'
                            '\nBy: ${entry.changedByDisplay ?? entry.changedBy ?? 'Unknown'}'
                            '\nReason: ${entry.reason ?? 'No reason'}',
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final compact = constraints.maxWidth < 860;
                                  if (compact) {
                                    return Column(
                                      children: [
                                        _DiffPane(title: 'Before', body: previousPretty),
                                        const SizedBox(height: 10),
                                        _DiffPane(title: 'After', body: nextPretty),
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _DiffPane(title: 'Before', body: previousPretty),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _DiffPane(title: 'After', body: nextPretty),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      OutlinedButton(
                        onPressed: query.offset <= 0
                            ? null
                            : () {
                                final next = (query.offset - query.limit).clamp(0, 1 << 30);
                                ref.read(auditTrailQueryProvider.notifier).state =
                                    query.copyWith(offset: next);
                              },
                        child: const Text('Previous'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: entries.length < query.limit
                            ? null
                            : () {
                                ref.read(auditTrailQueryProvider.notifier).state = query.copyWith(
                                      offset: query.offset + query.limit,
                                    );
                              },
                        child: const Text('Next'),
                      ),
                      const Spacer(),
                      Text('Start: ${query.offset} • Page size: ${query.limit}'),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> _exportCurrentPageCsv(
  BuildContext context,
  List<TaxLawConfigAuditRecord> entries,
) async {
  final header = [
    'id',
    'tax_law_config_id',
    'action',
    'changed_by',
    'changed_by_display',
    'reason',
    'changed_at',
    'regime_key',
    'tax_type',
  ];
  final rows = <List<String>>[header];
  for (final entry in entries) {
    final config = entry.newData ?? entry.previousData ?? const <String, dynamic>{};
    rows.add([
      entry.id.toString(),
      entry.taxLawConfigId?.toString() ?? '',
      entry.action,
      entry.changedBy ?? '',
      entry.changedByDisplay ?? '',
      entry.reason ?? '',
      entry.changedAt.toIso8601String(),
      config['regime_key']?.toString() ?? '',
      config['tax_type']?.toString() ?? '',
    ]);
  }
  final csv = rows
      .map((row) => row.map(_escapeCsvCell).join(','))
      .join('\n');
  await Clipboard.setData(ClipboardData(text: csv));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CSV copied to clipboard (current page).')),
    );
  }
}

String _escapeCsvCell(String value) {
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}

String _prettyJson(Map<String, dynamic>? map) {
  if (map == null) {
    return 'No data';
  }
  return const JsonEncoder.withIndent('  ').convert(map);
}

class _DiffPane extends StatelessWidget {
  const _DiffPane({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            body,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        items: options
            .map(
              (option) => DropdownMenuItem(
                value: option,
                child: Text(option),
              ),
            )
            .toList(),
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
