import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class BankStatementEntryRecord {
  final String id;
  final String entryDate;
  final String description;
  final double amount;
  final String type;
  final bool reconciled;

  const BankStatementEntryRecord({
    required this.id,
    required this.entryDate,
    required this.description,
    required this.amount,
    required this.type,
    required this.reconciled,
  });

  factory BankStatementEntryRecord.fromMap(Map<String, dynamic> map) {
    return BankStatementEntryRecord(
      id: map['id']?.toString() ?? '',
      entryDate: map['entry_date']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      type: map['type']?.toString() ?? 'debit',
      reconciled: map['reconciled'] == true,
    );
  }
}

class ReconciliationMatchRecord {
  final String id;
  final String bankEntryId;
  final String? transactionId;
  final String matchStatus;
  final double varianceAmount;
  final String? varianceExplanation;
  final String matchedAt;

  const ReconciliationMatchRecord({
    required this.id,
    required this.bankEntryId,
    required this.matchStatus,
    required this.varianceAmount,
    required this.matchedAt,
    this.transactionId,
    this.varianceExplanation,
  });

  factory ReconciliationMatchRecord.fromMap(Map<String, dynamic> map) {
    return ReconciliationMatchRecord(
      id: map['id']?.toString() ?? '',
      bankEntryId: map['bank_entry_id']?.toString() ?? '',
      transactionId: map['transaction_id']?.toString(),
      matchStatus: map['match_status']?.toString() ?? 'unmatched',
      varianceAmount: (map['variance_amount'] as num?)?.toDouble() ?? 0,
      varianceExplanation: map['variance_explanation']?.toString(),
      matchedAt: map['matched_at']?.toString() ?? '',
    );
  }
}

class TenantConfigurationRecord {
  final int fiscalYearStartMonth;
  final List<String> chartOfAccounts;
  final List<String> filingCalendar;
  final List<String> notificationChannels;

  const TenantConfigurationRecord({
    required this.fiscalYearStartMonth,
    required this.chartOfAccounts,
    required this.filingCalendar,
    required this.notificationChannels,
  });

  factory TenantConfigurationRecord.fromMap(Map<String, dynamic> map) {
    List<String> _readList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return TenantConfigurationRecord(
      fiscalYearStartMonth: (map['fiscal_year_start_month'] as num?)?.toInt() ?? 1,
      chartOfAccounts: _readList(map['chart_of_accounts']),
      filingCalendar: _readList(map['filing_calendar']),
      notificationChannels: _readList(map['notification_channels']),
    );
  }
}

final reconciliationRefreshProvider = StateProvider<int>((ref) => 0);

final bankStatementEntriesProvider =
    FutureProvider<List<BankStatementEntryRecord>>((ref) async {
  ref.watch(reconciliationRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('bank_statement_entries')
      .select('id, entry_date, description, amount, type, reconciled')
      .eq('org_id', orgId)
      .order('entry_date', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => BankStatementEntryRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final reconciliationMatchesProvider =
    FutureProvider<List<ReconciliationMatchRecord>>((ref) async {
  ref.watch(reconciliationRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('reconciliation_matches')
      .select('id, bank_entry_id, transaction_id, match_status, variance_amount, variance_explanation, matched_at')
      .eq('org_id', orgId)
      .order('matched_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => ReconciliationMatchRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final tenantConfigurationProvider = FutureProvider<TenantConfigurationRecord?>((ref) async {
  ref.watch(reconciliationRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return null;
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('tenant_configurations')
      .select('fiscal_year_start_month, chart_of_accounts, filing_calendar, notification_channels')
      .eq('org_id', orgId)
      .limit(1);
  if (rows is! List || rows.isEmpty) return null;
  return TenantConfigurationRecord.fromMap(Map<String, dynamic>.from(rows.first as Map));
});

final reconciliationTenantServiceProvider = Provider<ReconciliationTenantService>((ref) {
  return ReconciliationTenantService(ref.read(supabaseClientProvider));
});

class ReconciliationTenantService {
  ReconciliationTenantService(this._client);
  final SupabaseClient _client;

  Future<String> _requireRoleForOrg({
    required String orgId,
    required Set<String> allowedRoles,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('No authenticated user.');
    final rows = await _client
        .from('profiles')
        .select('org_id, role')
        .eq('id', userId)
        .limit(1);
    if (rows is! List || rows.isEmpty) throw Exception('Profile not found.');
    final row = Map<String, dynamic>.from(rows.first as Map);
    final role = row['role']?.toString() ?? '';
    final profileOrgId = row['org_id']?.toString() ?? '';
    if (profileOrgId != orgId || !allowedRoles.contains(role)) {
      throw Exception('You do not have permission to perform this action.');
    }
    return userId;
  }

  Future<void> _logAudit({
    required String orgId,
    required String actionType,
    required String targetResource,
    required String severity,
    required Map<String, dynamic> metadata,
    required String createdBy,
  }) async {
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': actionType,
      'target_resource': targetResource,
      'severity': severity,
      'metadata': metadata,
      'created_by': createdBy,
    });
  }

  Future<void> addBankEntry({
    required String orgId,
    required String description,
    required double amount,
    required String type,
    required DateTime date,
  }) async {
    final actorId = await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin', 'accountant'},
    );
    await _client.from('bank_statement_entries').insert({
      'org_id': orgId,
      'entry_date': _date(date),
      'description': description,
      'amount': amount,
      'type': type,
      'source': 'manual',
      'reconciled': false,
    });
    await _logAudit(
      orgId: orgId,
      actionType: 'reconciliation_bank_entry_added',
      targetResource: 'bank_statement_entries',
      severity: 'medium',
      metadata: {
        'description': description,
        'amount': amount,
        'type': type,
        'entry_date': _date(date),
      },
      createdBy: actorId,
    );
  }

  Future<void> autoMatch({
    required String orgId,
  }) async {
    final actorId = await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin', 'accountant'},
    );
    final entries = await _client
        .from('bank_statement_entries')
        .select('id, amount, type, entry_date')
        .eq('org_id', orgId)
        .eq('reconciled', false);
    if (entries is! List) return;
    for (final row in entries) {
      final entry = Map<String, dynamic>.from(row as Map);
      final amount = (entry['amount'] as num?)?.toDouble() ?? 0;
      final type = entry['type']?.toString() ?? 'debit';
      final txType = type == 'credit' ? 'credit' : 'debit';
      final txRows = await _client
          .from('transactions')
          .select('id, amount, date')
          .eq('org_id', orgId)
          .eq('type', txType)
          .limit(30);
      String? matchedTxId;
      double? variance;
      if (txRows is List) {
        for (final tx in txRows) {
          final map = Map<String, dynamic>.from(tx as Map);
          final txAmount = (map['amount'] as num?)?.toDouble() ?? 0;
          final diff = (txAmount - amount).abs();
          if (diff < 0.01) {
            matchedTxId = map['id']?.toString();
            variance = 0;
            break;
          }
          if (variance == null || diff < variance) {
            variance = diff;
            matchedTxId = map['id']?.toString();
          }
        }
      }
      if (matchedTxId == null) {
        await _client.from('reconciliation_matches').insert({
          'org_id': orgId,
          'bank_entry_id': entry['id'],
          'match_status': 'unmatched',
          'variance_amount': amount,
          'variance_explanation': 'No candidate transaction found.',
        });
      } else {
        final varAmt = variance ?? 0.0;
        await _client.from('reconciliation_matches').insert({
          'org_id': orgId,
          'bank_entry_id': entry['id'],
          'transaction_id': matchedTxId,
          'match_status': varAmt <= 0.01 ? 'matched' : 'variance',
          'variance_amount': varAmt,
          'variance_explanation':
              varAmt <= 0.01 ? null : 'Nearest candidate matched with variance.',
        });
        if (varAmt <= 0.01) {
          await _client
              .from('bank_statement_entries')
              .update({'reconciled': true}).eq('id', entry['id']);
        }
      }
    }
    await _logAudit(
      orgId: orgId,
      actionType: 'reconciliation_auto_match_run',
      targetResource: 'reconciliation_matches',
      severity: 'medium',
      metadata: {
        'entries_processed': entries.length,
      },
      createdBy: actorId,
    );
  }

  Future<void> explainVariance({
    required String matchId,
    required String explanation,
  }) async {
    final rows = await _client
        .from('reconciliation_matches')
        .select('org_id')
        .eq('id', matchId)
        .limit(1);
    if (rows is! List || rows.isEmpty) throw Exception('Match not found.');
    final orgId = Map<String, dynamic>.from(rows.first as Map)['org_id']?.toString() ?? '';
    final actorId = await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin', 'accountant'},
    );
    await _client.from('reconciliation_matches').update({
      'variance_explanation': explanation,
    }).eq('id', matchId);
    await _logAudit(
      orgId: orgId,
      actionType: 'reconciliation_variance_explained',
      targetResource: 'reconciliation_matches',
      severity: 'low',
      metadata: {
        'match_id': matchId,
        'explanation': explanation,
      },
      createdBy: actorId,
    );
  }

  Future<void> saveTenantConfiguration({
    required String orgId,
    required int fiscalYearStartMonth,
    required List<String> chartOfAccounts,
    required List<String> filingCalendar,
    required List<String> notificationChannels,
    required String updatedBy,
  }) async {
    await _requireRoleForOrg(
      orgId: orgId,
      allowedRoles: const {'owner', 'admin'},
    );
    await _client.from('tenant_configurations').upsert({
      'org_id': orgId,
      'fiscal_year_start_month': fiscalYearStartMonth,
      'chart_of_accounts': chartOfAccounts,
      'filing_calendar': filingCalendar,
      'notification_channels': notificationChannels,
      'updated_at': DateTime.now().toIso8601String(),
      'updated_by': updatedBy,
    });
    await _logAudit(
      orgId: orgId,
      actionType: 'tenant_configuration_updated',
      targetResource: 'tenant_configurations',
      severity: 'high',
      metadata: {
        'fiscal_year_start_month': fiscalYearStartMonth,
        'chart_of_accounts_count': chartOfAccounts.length,
        'filing_calendar_count': filingCalendar.length,
        'notification_channels_count': notificationChannels.length,
      },
      createdBy: updatedBy,
    );
  }
}

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
