import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;
import 'dart:typed_data';

class InvoiceRecord {
  final String id;
  final String customerName;
  final String issueDate;
  final String? dueDate;
  final double totalAmount;
  final double amountPaid;
  final double balanceDue;
  final String status;
  final String complianceStatus;
  final String deliveryStatus;
  final String approvalStatus;
  final bool requiresApproval;
  final String? approvedBy;
  final String? approvedAt;
  final String? deliveryProviderMessageId;
  final Map<String, dynamic>? deliveryWebhookPayload;
  final String? lastActivityAt;
  final String? lastSentAt;
  final String? nrsIrn;
  final String? fiscalizationError;
  final List<InvoiceLineItem> lineItems;

  const InvoiceRecord({
    required this.id,
    required this.customerName,
    required this.issueDate,
    required this.totalAmount,
    required this.amountPaid,
    required this.balanceDue,
    required this.status,
    required this.complianceStatus,
    required this.deliveryStatus,
    required this.approvalStatus,
    required this.requiresApproval,
    this.dueDate,
    this.approvedBy,
    this.approvedAt,
    this.deliveryProviderMessageId,
    this.deliveryWebhookPayload,
    this.lastActivityAt,
    this.lastSentAt,
    this.nrsIrn,
    this.fiscalizationError,
    this.lineItems = const [],
  });

  factory InvoiceRecord.fromMap(Map<String, dynamic> map) {
    return InvoiceRecord(
      id: map['id']?.toString() ?? '',
      customerName: map['customer_name']?.toString() ?? '',
      issueDate: map['issue_date']?.toString() ?? '',
      dueDate: map['due_date']?.toString(),
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0,
      amountPaid: (map['amount_paid'] as num?)?.toDouble() ?? 0,
      balanceDue: (map['balance_due'] as num?)?.toDouble() ??
          ((map['total_amount'] as num?)?.toDouble() ?? 0) -
              ((map['amount_paid'] as num?)?.toDouble() ?? 0),
      status: map['status']?.toString() ?? 'draft',
      complianceStatus: map['compliance_status']?.toString() ?? 'not_fiscalized',
      deliveryStatus: map['delivery_status']?.toString() ?? 'not_sent',
      approvalStatus: map['approval_status']?.toString() ?? 'not_required',
      requiresApproval: map['requires_approval'] == true,
      approvedBy: map['approved_by']?.toString(),
      approvedAt: map['approved_at']?.toString(),
      deliveryProviderMessageId: map['delivery_provider_message_id']?.toString(),
      deliveryWebhookPayload: map['delivery_webhook_payload'] is Map
          ? Map<String, dynamic>.from(map['delivery_webhook_payload'] as Map)
          : null,
      lastActivityAt: map['last_activity_at']?.toString(),
      lastSentAt: map['last_sent_at']?.toString(),
      nrsIrn: map['nrs_irn']?.toString(),
      fiscalizationError: map['fiscalization_error']?.toString(),
      lineItems: ((map['line_items'] as List?) ?? const [])
          .map((item) => InvoiceLineItem.fromMap(
              Map<String, dynamic>.from(item as Map)))
          .toList(),
    );
  }
}

class InvoiceLineItem {
  final String description;
  final double quantity;
  final double unitPrice;
  final double vatRate;
  final bool applyWht;

  const InvoiceLineItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.vatRate,
    required this.applyWht,
  });

  double get lineTotal => quantity * unitPrice;
  double get vatAmount => lineTotal * vatRate;

  Map<String, dynamic> toMap() {
    return {
      'description': description,
      'quantity': quantity,
      'unit_price': unitPrice,
      'vat_rate': vatRate,
      'apply_wht': applyWht,
      'line_total': lineTotal,
      'vat_amount': vatAmount,
    };
  }

  factory InvoiceLineItem.fromMap(Map<String, dynamic> map) {
    return InvoiceLineItem(
      description: map['description']?.toString() ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unitPrice: (map['unit_price'] as num?)?.toDouble() ?? 0,
      vatRate: (map['vat_rate'] as num?)?.toDouble() ?? 0,
      applyWht: map['apply_wht'] == true,
    );
  }
}

class TaxLiabilityRecord {
  final String id;
  final String taxType;
  final String period;
  final double amountDue;
  final String status;
  final String dueDate;
  final String? filingReference;
  final String? submittedAt;
  final String? paidAt;
  final String? assignedTo;
  final String escalationLevel;

  const TaxLiabilityRecord({
    required this.id,
    required this.taxType,
    required this.period,
    required this.amountDue,
    required this.status,
    required this.dueDate,
    this.filingReference,
    this.submittedAt,
    this.paidAt,
    this.assignedTo,
    this.escalationLevel = 'normal',
  });

  factory TaxLiabilityRecord.fromMap(Map<String, dynamic> map) {
    return TaxLiabilityRecord(
      id: map['id']?.toString() ?? '',
      taxType: map['tax_type']?.toString() ?? '',
      period: map['period']?.toString() ?? '',
      amountDue: (map['amount_due'] as num?)?.toDouble() ?? 0,
      status: map['status']?.toString() ?? 'unpaid',
      dueDate: map['due_date']?.toString() ?? '',
      filingReference: map['filing_reference']?.toString(),
      submittedAt: map['submitted_at']?.toString(),
      paidAt: map['paid_at']?.toString(),
      assignedTo: map['assigned_to']?.toString(),
      escalationLevel: map['escalation_level']?.toString() ?? 'normal',
    );
  }
}

class FilingEvidenceRecord {
  final String id;
  final String liabilityId;
  final String evidenceType;
  final String? fileUrl;
  final String? referenceNo;
  final String? note;
  final String createdAt;

  const FilingEvidenceRecord({
    required this.id,
    required this.liabilityId,
    required this.evidenceType,
    required this.createdAt,
    this.fileUrl,
    this.referenceNo,
    this.note,
  });

  factory FilingEvidenceRecord.fromMap(Map<String, dynamic> map) {
    return FilingEvidenceRecord(
      id: map['id']?.toString() ?? '',
      liabilityId: map['liability_id']?.toString() ?? '',
      evidenceType: map['evidence_type']?.toString() ?? 'receipt',
      fileUrl: map['file_url']?.toString(),
      referenceNo: map['reference_no']?.toString(),
      note: map['note']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class FilingActivityLogRecord {
  final String id;
  final String liabilityId;
  final String eventType;
  final String message;
  final String createdAt;

  const FilingActivityLogRecord({
    required this.id,
    required this.liabilityId,
    required this.eventType,
    required this.message,
    required this.createdAt,
  });

  factory FilingActivityLogRecord.fromMap(Map<String, dynamic> map) {
    return FilingActivityLogRecord(
      id: map['id']?.toString() ?? '',
      liabilityId: map['liability_id']?.toString() ?? '',
      eventType: map['event_type']?.toString() ?? 'status_update',
      message: map['message']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class FilingAutomationRunRecord {
  final String id;
  final String orgId;
  final int remindersCreated;
  final int escalationsChanged;
  final String? triggeredBy;
  final String runMode;
  final String runStatus;
  final String? errorMessage;
  final String createdAt;

  const FilingAutomationRunRecord({
    required this.id,
    required this.orgId,
    required this.remindersCreated,
    required this.escalationsChanged,
    required this.runMode,
    required this.runStatus,
    required this.createdAt,
    this.triggeredBy,
    this.errorMessage,
  });

  factory FilingAutomationRunRecord.fromMap(Map<String, dynamic> map) {
    return FilingAutomationRunRecord(
      id: map['id']?.toString() ?? '',
      orgId: map['org_id']?.toString() ?? '',
      remindersCreated: (map['reminders_created'] as num?)?.toInt() ?? 0,
      escalationsChanged: (map['escalations_changed'] as num?)?.toInt() ?? 0,
      triggeredBy: map['triggered_by']?.toString(),
      runMode: map['run_mode']?.toString() ?? 'manual',
      runStatus: map['run_status']?.toString() ?? 'success',
      errorMessage: map['error_message']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class TransactionRecord {
  final String id;
  final String date;
  final String description;
  final double amount;
  final String type;
  final String? category;

  const TransactionRecord({
    required this.id,
    required this.date,
    required this.description,
    required this.amount,
    required this.type,
    this.category,
  });

  factory TransactionRecord.fromMap(Map<String, dynamic> map) {
    final id = map['id']?.toString() ?? '';
    return TransactionRecord(
      id: id,
      date: map['date']?.toString() ?? '',
      description: map['description']?.toString().trim().isNotEmpty == true
          ? map['description']!.toString()
          : 'Transaction ${id.isEmpty ? 'entry' : id.substring(0, id.length < 8 ? id.length : 8)}',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      type: map['type']?.toString() ?? 'debit',
      category: map['category']?.toString(),
    );
  }
}

class FinancialSummary {
  final double revenue;
  final double expense;
  final double netProfit;
  final double cashPosition;
  final int transactionCount;

  const FinancialSummary({
    required this.revenue,
    required this.expense,
    required this.netProfit,
    required this.cashPosition,
    required this.transactionCount,
  });
}

class FinancialStatements {
  final double revenue;
  final double costOfSales;
  final double operatingExpense;
  final double operatingProfit;
  final double taxExpense;
  final double netProfit;
  final double cashAndBank;
  final double receivables;
  final double payables;
  final double retainedEarnings;
  final double netAssets;
  final double operatingCashFlow;
  final double investingCashFlow;
  final double financingCashFlow;
  final double netCashMovement;
  final String reportingPeriod;

  const FinancialStatements({
    required this.revenue,
    required this.costOfSales,
    required this.operatingExpense,
    required this.operatingProfit,
    required this.taxExpense,
    required this.netProfit,
    required this.cashAndBank,
    required this.receivables,
    required this.payables,
    required this.retainedEarnings,
    required this.netAssets,
    required this.operatingCashFlow,
    required this.investingCashFlow,
    required this.financingCashFlow,
    required this.netCashMovement,
    required this.reportingPeriod,
  });
}

class FinancialNoteRecord {
  final String title;
  final String body;

  const FinancialNoteRecord({
    required this.title,
    required this.body,
  });
}

class ReportJobRecord {
  final String id;
  final String reportType;
  final String periodKey;
  final String taxTypeFilter;
  final String status;
  final String deliveryChannel;
  final List<String> recipients;
  final String? cronExpression;
  final String? lastRunAt;
  final String? nextRunAt;
  final String createdAt;

  const ReportJobRecord({
    required this.id,
    required this.reportType,
    required this.periodKey,
    required this.taxTypeFilter,
    required this.status,
    required this.deliveryChannel,
    required this.recipients,
    this.cronExpression,
    this.lastRunAt,
    this.nextRunAt,
    required this.createdAt,
  });

  factory ReportJobRecord.fromMap(Map<String, dynamic> map) {
    final rawRecipients = map['recipients'];
    final recipients = <String>[];
    if (rawRecipients is List) {
      for (final item in rawRecipients) {
        final value = item?.toString();
        if (value != null && value.isNotEmpty) recipients.add(value);
      }
    }
    return ReportJobRecord(
      id: map['id']?.toString() ?? '',
      reportType: map['report_type']?.toString() ?? 'executive',
      periodKey: map['period_key']?.toString() ?? '30d',
      taxTypeFilter: map['tax_type_filter']?.toString() ?? 'all',
      status: map['status']?.toString() ?? 'scheduled',
      deliveryChannel: map['delivery_channel']?.toString() ?? 'email',
      recipients: recipients,
      cronExpression: map['cron_expression']?.toString(),
      lastRunAt: map['last_run_at']?.toString(),
      nextRunAt: map['next_run_at']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class ReportDeliveryLogRecord {
  final String id;
  final String reportJobId;
  final String status;
  final String deliveryChannel;
  final String recipient;
  final String? deliveredAt;
  final String? errorMessage;
  final String createdAt;

  const ReportDeliveryLogRecord({
    required this.id,
    required this.reportJobId,
    required this.status,
    required this.deliveryChannel,
    required this.recipient,
    this.deliveredAt,
    this.errorMessage,
    required this.createdAt,
  });

  factory ReportDeliveryLogRecord.fromMap(Map<String, dynamic> map) {
    return ReportDeliveryLogRecord(
      id: map['id']?.toString() ?? '',
      reportJobId: map['report_job_id']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      deliveryChannel: map['delivery_channel']?.toString() ?? 'email',
      recipient: map['recipient']?.toString() ?? '',
      deliveredAt: map['delivered_at']?.toString(),
      errorMessage: map['error_message']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class InvoiceActivityLogRecord {
  final String id;
  final String invoiceId;
  final String eventType;
  final String message;
  final Map<String, dynamic> metadata;
  final String createdAt;

  const InvoiceActivityLogRecord({
    required this.id,
    required this.invoiceId,
    required this.eventType,
    required this.message,
    required this.metadata,
    required this.createdAt,
  });

  factory InvoiceActivityLogRecord.fromMap(Map<String, dynamic> map) {
    return InvoiceActivityLogRecord(
      id: map['id']?.toString() ?? '',
      invoiceId: map['invoice_id']?.toString() ?? '',
      eventType: map['event_type']?.toString() ?? 'unknown',
      message: map['message']?.toString() ?? '',
      metadata: map['metadata'] is Map
          ? Map<String, dynamic>.from(map['metadata'] as Map)
          : const {},
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class NrsInvoicePayload {
  final String invoiceId;
  final String customerName;
  final String issueDate;
  final String? dueDate;
  final double totalAmount;
  final double vatAmount;
  final String currency;
  final String transactionType;
  final Map<String, dynamic> raw;

  const NrsInvoicePayload({
    required this.invoiceId,
    required this.customerName,
    required this.issueDate,
    required this.totalAmount,
    required this.vatAmount,
    required this.currency,
    required this.transactionType,
    required this.raw,
    this.dueDate,
  });
}

final invoiceRefreshProvider = StateProvider<int>((ref) => 0);
final filingRefreshProvider = StateProvider<int>((ref) => 0);
final transactionRefreshProvider = StateProvider<int>((ref) => 0);

final invoicesProvider = FutureProvider<List<InvoiceRecord>>((ref) async {
  ref.watch(invoiceRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('invoices')
      .select('id, customer_name, issue_date, due_date, total_amount, amount_paid, balance_due, status, compliance_status, delivery_status, approval_status, requires_approval, approved_by, approved_at, delivery_provider_message_id, delivery_webhook_payload, last_activity_at, last_sent_at, nrs_irn, fiscalization_error, line_items')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);

  if (rows is! List) return const [];
  return rows
      .map((row) => InvoiceRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final taxLiabilitiesProvider = FutureProvider<List<TaxLiabilityRecord>>((ref) async {
  ref.watch(filingRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('tax_liabilities')
      .select('id, tax_type, period, amount_due, status, due_date, filing_reference, submitted_at, paid_at, assigned_to, escalation_level')
      .eq('org_id', orgId)
      .order('due_date', ascending: true);

  if (rows is! List) return const [];
  return rows
      .map((row) => TaxLiabilityRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final transactionsProvider = FutureProvider<List<TransactionRecord>>((ref) async {
  ref.watch(transactionRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('transactions')
      .select('id, date, description, amount, type, category')
      .eq('org_id', orgId)
      .order('date', ascending: false)
      .limit(300);

  if (rows is! List) return const [];
  return rows
      .map((row) => TransactionRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final financialSummaryProvider = FutureProvider<FinancialSummary>((ref) async {
  final rows = await ref.watch(transactionsProvider.future);
  double revenue = 0;
  double expense = 0;
  double cashPosition = 0;

  for (final row in rows) {
    final isCredit = row.type.toLowerCase() == 'credit';
    if (isCredit) {
      revenue += row.amount;
      cashPosition += row.amount;
    } else {
      expense += row.amount;
      cashPosition -= row.amount;
    }
  }

  final netProfit = revenue - expense;
  return FinancialSummary(
    revenue: revenue,
    expense: expense,
    netProfit: netProfit,
    cashPosition: cashPosition,
    transactionCount: rows.length,
  );
});

final financialStatementsProvider = FutureProvider<FinancialStatements>((ref) async {
  final transactions = await ref.watch(transactionsProvider.future);
  final today = DateTime.now();
  final period = '${today.year}-01-01 to ${today.year}-12-31';

  double revenue = 0;
  double costOfSales = 0;
  double operatingExpense = 0;
  double taxExpense = 0;
  double cashAndBank = 0;
  double receivables = 0;
  double payables = 0;
  double investingCashFlow = 0;
  double financingCashFlow = 0;
  double operatingCashFlow = 0;

  for (final row in transactions) {
    final category = row.category?.toLowerCase() ?? '';
    final isCredit = row.type.toLowerCase() == 'credit';
    final amount = row.amount;

    if (isCredit) {
      if (category.contains('financing')) {
        financingCashFlow += amount;
      } else if (category.contains('invest')) {
        investingCashFlow += amount;
      } else {
        revenue += amount;
        operatingCashFlow += amount;
      }
      if (category.contains('receivable') || category.contains('invoice')) {
        receivables += amount;
      } else {
        cashAndBank += amount;
      }
    } else {
      if (category.contains('tax')) {
        taxExpense += amount;
      } else if (category.contains('cost') || category.contains('cogs')) {
        costOfSales += amount;
      } else if (category.contains('invest')) {
        investingCashFlow -= amount;
      } else if (category.contains('loan') || category.contains('financing')) {
        financingCashFlow -= amount;
      } else {
        operatingExpense += amount;
        operatingCashFlow -= amount;
      }

      if (category.contains('payable') || category.contains('vendor')) {
        payables += amount;
      } else {
        cashAndBank -= amount;
      }
    }
  }

  final operatingProfit = revenue - costOfSales - operatingExpense;
  final netProfit = operatingProfit - taxExpense;
  final retainedEarnings = netProfit;
  final netAssets = (cashAndBank + receivables) - payables;
  final netCashMovement = operatingCashFlow + investingCashFlow + financingCashFlow;

  return FinancialStatements(
    revenue: revenue,
    costOfSales: costOfSales,
    operatingExpense: operatingExpense,
    operatingProfit: operatingProfit,
    taxExpense: taxExpense,
    netProfit: netProfit,
    cashAndBank: cashAndBank,
    receivables: receivables,
    payables: payables,
    retainedEarnings: retainedEarnings,
    netAssets: netAssets,
    operatingCashFlow: operatingCashFlow,
    investingCashFlow: investingCashFlow,
    financingCashFlow: financingCashFlow,
    netCashMovement: netCashMovement,
    reportingPeriod: period,
  );
});

final financialNotesProvider = FutureProvider<List<FinancialNoteRecord>>((ref) async {
  final statements = await ref.watch(financialStatementsProvider.future);
  final transactions = await ref.watch(transactionsProvider.future);
  final liabilities = await ref.watch(taxLiabilitiesProvider.future);
  final categories = <String>{};
  for (final tx in transactions) {
    final category = tx.category?.trim();
    if (category != null && category.isNotEmpty) {
      categories.add(category);
    }
  }
  final unpaidLiability = liabilities
      .where((item) => item.status != 'paid')
      .fold<double>(0, (sum, item) => sum + item.amountDue);
  final txnCount = transactions.length;
  final notes = <FinancialNoteRecord>[
    FinancialNoteRecord(
      title: 'Note 1: Basis of Preparation',
      body:
          'These statements are generated from transaction postings in SabiTax for ${statements.reportingPeriod}. Amounts are presented in NGN on an accrual-supporting operating basis.',
    ),
    FinancialNoteRecord(
      title: 'Note 2: Revenue Recognition',
      body:
          'Revenue is recognized from credit transactions categorized as operating inflows. Reported revenue for the period is NGN ${statements.revenue.toStringAsFixed(2)}.',
    ),
    FinancialNoteRecord(
      title: 'Note 3: Tax and Compliance Position',
      body:
          'Tax-related operating charges mapped from transaction categories are NGN ${statements.taxExpense.toStringAsFixed(2)}. This excludes unpaid liabilities tracked in filings.',
    ),
    FinancialNoteRecord(
      title: 'Note 4: Working Capital and Liquidity',
      body:
          'Closing liquidity shows cash/bank NGN ${statements.cashAndBank.toStringAsFixed(2)}, receivables NGN ${statements.receivables.toStringAsFixed(2)}, and payables NGN ${statements.payables.toStringAsFixed(2)}.',
    ),
    FinancialNoteRecord(
      title: 'Note 5: Significant Judgements',
      body:
          'Statements are based on ${txnCount.toString()} transaction entries across ${categories.length} categories with open tax liabilities of NGN ${unpaidLiability.toStringAsFixed(2)} pending settlement.',
    ),
  ];
  return notes;
});

final financialsServiceProvider = Provider<FinancialsService>((ref) {
  return FinancialsService(ref.read(supabaseClientProvider));
});

final filingEvidenceProvider =
    FutureProvider.family<List<FilingEvidenceRecord>, String>((ref, liabilityId) async {
  ref.watch(filingRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('filing_evidence')
      .select('id, liability_id, evidence_type, file_url, reference_no, note, created_at')
      .eq('liability_id', liabilityId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => FilingEvidenceRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final filingActivityLogsProvider =
    FutureProvider.family<List<FilingActivityLogRecord>, String>((ref, liabilityId) async {
  ref.watch(filingRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('filing_activity_logs')
      .select('id, liability_id, event_type, message, created_at')
      .eq('liability_id', liabilityId)
      .order('created_at', ascending: false)
      .limit(100);
  if (rows is! List) return const [];
  return rows
      .map((row) => FilingActivityLogRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final filingAutomationRunsProvider = FutureProvider<List<FilingAutomationRunRecord>>((ref) async {
  ref.watch(filingRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('filing_automation_runs')
      .select('id, org_id, reminders_created, escalations_changed, triggered_by, run_mode, run_status, error_message, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false)
      .limit(20);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          FilingAutomationRunRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final invoiceActivityLogsProvider =
    FutureProvider.family<List<InvoiceActivityLogRecord>, String>(
        (ref, invoiceId) async {
  ref.watch(invoiceRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('invoice_activity_logs')
      .select('id, invoice_id, event_type, message, metadata, created_at')
      .eq('invoice_id', invoiceId)
      .order('created_at', ascending: false)
      .limit(50);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          InvoiceActivityLogRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final reportJobsProvider = FutureProvider<List<ReportJobRecord>>((ref) async {
  ref.watch(transactionRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('report_jobs')
      .select(
          'id, report_type, period_key, tax_type_filter, status, delivery_channel, recipients, cron_expression, last_run_at, next_run_at, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false)
      .limit(20);
  if (rows is! List) return const [];
  return rows
      .map((row) => ReportJobRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final reportDeliveryLogsProvider =
    FutureProvider<List<ReportDeliveryLogRecord>>((ref) async {
  ref.watch(transactionRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('report_delivery_logs')
      .select(
          'id, report_job_id, status, delivery_channel, recipient, delivered_at, error_message, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false)
      .limit(25);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          ReportDeliveryLogRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

class FinancialsService {
  FinancialsService(this._client);
  final SupabaseClient _client;

  Future<void> _ensureReportOpsPermission({
    required String orgId,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('No authenticated user found.');
    }
    final rows = await _client
        .from('profiles')
        .select('role, org_id')
        .eq('id', userId)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception('Profile not found for current user.');
    }
    final profile = Map<String, dynamic>.from(rows.first as Map);
    final role = profile['role']?.toString() ?? '';
    final profileOrgId = profile['org_id']?.toString() ?? '';
    if (profileOrgId != orgId || !(role == 'owner' || role == 'admin')) {
      throw Exception(
          'Only owner/admin in this organization can manage report operations.');
    }
  }

  Future<NrsInvoicePayload> buildNrsPayload({
    required String invoiceId,
  }) async {
    final rows = await _client
        .from('invoices')
        .select('id, customer_name, issue_date, due_date, total_amount, vat_amount, status')
        .eq('id', invoiceId)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception('Invoice not found.');
    }

    final map = Map<String, dynamic>.from(rows.first as Map);
    final total = (map['total_amount'] as num?)?.toDouble() ?? 0;
    final vat = (map['vat_amount'] as num?)?.toDouble() ?? 0;
    final taxable = total - vat;
    final payload = {
      'schema_version': 'NRS-EINV-1.0',
      'invoice_reference': map['id']?.toString(),
      'transaction_type': 'B2B',
      'issue_date': map['issue_date']?.toString(),
      'due_date': map['due_date']?.toString(),
      'customer': {
        'name': map['customer_name']?.toString(),
      },
      'totals': {
        'taxable_amount': taxable < 0 ? 0.0 : taxable,
        'vat_amount': vat,
        'gross_amount': total,
        'currency': 'NGN',
      },
      'tax_breakdown': [
        {
          'tax_type': 'VAT',
          'rate_code': 'STD',
          'amount': vat,
        },
      ],
      'source': 'SabiTax',
    };

    return NrsInvoicePayload(
      invoiceId: map['id']?.toString() ?? '',
      customerName: map['customer_name']?.toString() ?? '',
      issueDate: map['issue_date']?.toString() ?? '',
      dueDate: map['due_date']?.toString(),
      totalAmount: total,
      vatAmount: vat,
      currency: 'NGN',
      transactionType: 'B2B',
      raw: payload,
    );
  }

  Future<String> fiscalizeInvoice({
    required String invoiceId,
  }) async {
    final response = await _client.functions.invoke(
      'nrs-fiscalize',
      body: {
        'invoice_id': invoiceId,
      },
    );
    final payload = response.data;
    if (payload is Map && payload['irn'] != null) {
      await _client.from('invoices').update({
        'compliance_status': 'fiscalized',
        'fiscalization_error': null,
        'nrs_irn': payload['irn'].toString(),
      }).eq('id', invoiceId);
      await _logInvoiceEvent(
        invoiceId: invoiceId,
        eventType: 'fiscalized',
        message: 'Invoice successfully fiscalized with NRS.',
        metadata: {'irn': payload['irn'].toString()},
      );
      return payload['irn'].toString();
    }
    await _client.from('invoices').update({
      'compliance_status': 'fiscalization_failed',
      'fiscalization_error': 'No IRN returned by provider',
    }).eq('id', invoiceId);
    await _logInvoiceEvent(
      invoiceId: invoiceId,
      eventType: 'fiscalization_failed',
      message: 'Fiscalization failed because no IRN was returned.',
      metadata: const {'reason': 'No IRN returned by provider'},
    );
    throw Exception('NRS fiscalization failed.');
  }

  Future<void> createInvoice({
    required String orgId,
    required String customerName,
    required String issueDate,
    String? dueDate,
    required List<InvoiceLineItem> lineItems,
  }) async {
    final grossAmount = lineItems.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final vatAmount = lineItems.fold<double>(0, (sum, i) => sum + i.vatAmount);
    final total = grossAmount + vatAmount;
    final issueYear = DateTime.tryParse(issueDate)?.year ?? DateTime.now().year;
    final regimeKey = issueYear >= 2026 ? 'nta_2025' : 'legacy';
    final approvalThresholdAmount = await _resolveInvoiceApprovalThreshold(
      regimeKey: regimeKey,
      assessmentYear: issueYear,
    );
    final requiresApproval = total >= approvalThresholdAmount;
    await _client.from('invoices').insert({
      'org_id': orgId,
      'customer_name': customerName,
      'issue_date': issueDate,
      'due_date': dueDate,
      'total_amount': total,
      'vat_amount': vatAmount,
      'amount_paid': 0,
      'balance_due': total,
      'status': 'draft',
      'compliance_status': 'not_fiscalized',
      'requires_approval': requiresApproval,
      'approval_status': requiresApproval ? 'pending' : 'not_required',
      'line_items': lineItems.map((i) => i.toMap()).toList(),
    });
    final rows = await _client
        .from('invoices')
        .select('id')
        .eq('org_id', orgId)
        .eq('customer_name', customerName)
        .eq('issue_date', issueDate)
        .order('created_at', ascending: false)
        .limit(1);
    if (rows is List && rows.isNotEmpty) {
      final inserted = Map<String, dynamic>.from(rows.first as Map);
      final invoiceId = inserted['id']?.toString();
      if (invoiceId != null && invoiceId.isNotEmpty) {
        await _logInvoiceEvent(
          invoiceId: invoiceId,
          eventType: 'created',
          message: 'Invoice created and saved as draft.',
          metadata: {
            'line_items_count': lineItems.length,
            'total_amount': total,
            'vat_amount': vatAmount,
            'approval_status': requiresApproval ? 'pending' : 'not_required',
          },
        );
      }
    }
  }

  Future<void> updateInvoiceStatus({
    required String invoiceId,
    required String status,
  }) async {
    final rows = await _client
        .from('invoices')
        .select('approval_status, requires_approval')
        .eq('id', invoiceId)
        .limit(1);
    if (rows is List && rows.isNotEmpty) {
      final map = Map<String, dynamic>.from(rows.first as Map);
      final requiresApproval = map['requires_approval'] == true;
      final approvalStatus = map['approval_status']?.toString() ?? 'not_required';
      if (requiresApproval && approvalStatus != 'approved') {
        throw Exception('Invoice requires approval before status updates.');
      }
    }
    await _client.from('invoices').update({'status': status}).eq('id', invoiceId);
    await _logInvoiceEvent(
      invoiceId: invoiceId,
      eventType: 'status_updated',
      message: 'Payment status updated to ${status.replaceAll('_', ' ')}.',
      metadata: {'status': status},
    );
  }

  Future<void> recordInvoicePayment({
    required String invoiceId,
    required double amount,
  }) async {
    final rows = await _client
        .from('invoices')
        .select('id, total_amount, amount_paid, approval_status, requires_approval')
        .eq('id', invoiceId)
        .limit(1);
    if (rows is! List || rows.isEmpty) throw Exception('Invoice not found.');
    final map = Map<String, dynamic>.from(rows.first as Map);
    final requiresApproval = map['requires_approval'] == true;
    final approvalStatus = map['approval_status']?.toString() ?? 'not_required';
    if (requiresApproval && approvalStatus != 'approved') {
      throw Exception('Invoice requires approval before recording payments.');
    }
    final total = (map['total_amount'] as num?)?.toDouble() ?? 0;
    final alreadyPaid = (map['amount_paid'] as num?)?.toDouble() ?? 0;
    final paid = (alreadyPaid + amount).clamp(0, total).toDouble();
    final balance = (total - paid).clamp(0, total).toDouble();
    final status = balance <= 0 ? 'paid' : 'partially_paid';
    await _client.from('invoices').update({
      'amount_paid': paid,
      'balance_due': balance,
      'status': status,
    }).eq('id', invoiceId);
    await _logInvoiceEvent(
      invoiceId: invoiceId,
      eventType: 'payment_recorded',
      message:
          'Payment of NGN ${amount.toStringAsFixed(2)} recorded. Balance is NGN ${balance.toStringAsFixed(2)}.',
      metadata: {
        'payment_amount': amount,
        'amount_paid': paid,
        'balance_due': balance,
        'status': status,
      },
    );
  }

  Future<void> logInvoiceDeliveryEvent({
    required String invoiceId,
    required String eventType,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) async {
    if (eventType == 'sent' || eventType == 'delivered' || eventType == 'viewed') {
      await _client.from('invoices').update({
        'delivery_status': eventType,
      }).eq('id', invoiceId);
    }
    await _logInvoiceEvent(
      invoiceId: invoiceId,
      eventType: eventType,
      message: message,
      metadata: metadata,
    );
  }

  Future<void> approveInvoice({
    required String invoiceId,
  }) async {
    final userId = _client.auth.currentUser?.id;
    await _client.from('invoices').update({
      'approval_status': 'approved',
      'approved_by': userId,
      'approved_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', invoiceId);
    await _logInvoiceEvent(
      invoiceId: invoiceId,
      eventType: 'approved',
      message: 'Invoice approved and unlocked for payment/status actions.',
      metadata: {'approved_by': userId},
    );
  }

  Future<void> rejectInvoice({
    required String invoiceId,
    String reason = 'Rejected by reviewer.',
  }) async {
    final userId = _client.auth.currentUser?.id;
    await _client.from('invoices').update({
      'approval_status': 'rejected',
      'approved_by': userId,
      'approved_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', invoiceId);
    await _logInvoiceEvent(
      invoiceId: invoiceId,
      eventType: 'rejected',
      message: reason,
      metadata: {'rejected_by': userId},
    );
  }

  Future<int> runAutomaticReminderSweep({
    required String orgId,
  }) async {
    final response = await _client.functions.invoke(
      'invoice-reminder-sweep',
      body: {'org_id': orgId},
    );
    final data = response.data;
    if (data is Map && data['ok'] == true) {
      return (data['reminders_created'] as num?)?.toInt() ?? 0;
    }
    throw Exception('Automatic reminder sweep failed.');
  }

  Future<void> setDeliveryWebhookPayload({
    required String invoiceId,
    required String providerMessageId,
    required Map<String, dynamic> payload,
  }) async {
    final deliveryStatus =
        payload['status']?.toString() == 'viewed' ? 'viewed' : 'delivered';
    final response = await _client.functions.invoke(
      'invoice-delivery-webhook',
      body: {
        'invoice_id': invoiceId,
        'provider_message_id': providerMessageId,
        'delivery_status': deliveryStatus,
        'payload': payload,
      },
    );
    final data = response.data;
    if (!(data is Map && data['ok'] == true)) {
      throw Exception('Could not record delivery webhook.');
    }
  }

  Future<double> _resolveInvoiceApprovalThreshold({
    required String regimeKey,
    required int assessmentYear,
  }) async {
    final rows = await _client
        .from('tax_law_configs')
        .select('assessment_year_start, assessment_year_end, config_json')
        .eq('regime_key', regimeKey)
        .eq('tax_type', 'vat')
        .eq('is_active', true)
        .eq('status', 'published')
        .lte('assessment_year_start', assessmentYear)
        .or('assessment_year_end.is.null,assessment_year_end.gte.$assessmentYear')
        .order('assessment_year_start', ascending: false)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception(
          'No active invoice control configuration found for $regimeKey $assessmentYear.');
    }
    final map = Map<String, dynamic>.from(rows.first as Map);
    final config = map['config_json'];
    if (config is! Map) {
      throw Exception('Invalid tax law configuration payload.');
    }
    final parsed = Map<String, dynamic>.from(config);
    final controls = parsed['invoice_controls'];
    if (controls is! Map) {
      throw Exception('Missing invoice_controls in tax law configuration.');
    }
    final thresholdRaw = controls['approval_threshold_amount'];
    final threshold = (thresholdRaw as num?)?.toDouble();
    if (threshold == null || threshold <= 0) {
      throw Exception('Invalid approval_threshold_amount in tax law configuration.');
    }
    return threshold;
  }

  Future<Uint8List> buildInvoicePdf({
    required InvoiceRecord invoice,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.all(24),
          theme: pw.ThemeData.withFont(
            base: pw.Font.helvetica(),
            bold: pw.Font.helveticaBold(),
          ),
        ),
        build: (_) => [
          pw.Text(
            'SabiTax Invoice',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Invoice ID: ${invoice.id.substring(0, 8).toUpperCase()}'),
          pw.Text('Customer: ${invoice.customerName}'),
          pw.Text('Issue Date: ${invoice.issueDate}'),
          pw.Text('Due Date: ${invoice.dueDate ?? '-'}'),
          pw.Text('Payment Status: ${invoice.status.replaceAll('_', ' ')}'),
          pw.Text('Delivery Status: ${invoice.deliveryStatus.replaceAll('_', ' ')}'),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: const ['Description', 'Qty', 'Unit Price', 'VAT Rate', 'Line Total'],
            data: invoice.lineItems.isEmpty
                ? [
                    ['General line', '1', invoice.totalAmount.toStringAsFixed(2), '0%', invoice.totalAmount.toStringAsFixed(2)]
                  ]
                : invoice.lineItems
                    .map((line) => [
                          line.description,
                          line.quantity.toStringAsFixed(2),
                          line.unitPrice.toStringAsFixed(2),
                          '${(line.vatRate * 100).toStringAsFixed(1)}%',
                          line.lineTotal.toStringAsFixed(2),
                        ])
                    .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Text('Total Amount: NGN ${invoice.totalAmount.toStringAsFixed(2)}'),
          pw.Text('Amount Paid: NGN ${invoice.amountPaid.toStringAsFixed(2)}'),
          pw.Text('Balance Due: NGN ${invoice.balanceDue.toStringAsFixed(2)}'),
        ],
      ),
    );
    return doc.save();
  }

  Future<void> _logInvoiceEvent({
    required String invoiceId,
    required String eventType,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _client.from('invoice_activity_logs').insert({
      'invoice_id': invoiceId,
      'event_type': eventType,
      'message': message,
      'metadata': metadata,
    });
    final updatePayload = <String, dynamic>{'last_activity_at': nowIso};
    if (eventType == 'sent') {
      updatePayload['last_sent_at'] = nowIso;
    }
    await _client.from('invoices').update(updatePayload).eq('id', invoiceId);
  }

  Future<void> updateFilingStatus({
    required String liabilityId,
    required String status,
    String? filingReference,
  }) async {
    final allowed = {
      'unpaid',
      'draft',
      'ready',
      'submitted',
      'acknowledged',
      'paid',
      'rejected',
    };
    if (!allowed.contains(status)) {
      throw Exception('Unsupported filing status: $status');
    }
    final userId = _client.auth.currentUser?.id;
    final orgRows = await _client
        .from('tax_liabilities')
        .select('org_id')
        .eq('id', liabilityId)
        .limit(1);
    if (orgRows is! List || orgRows.isEmpty) throw Exception('Liability not found.');
    final orgId = orgRows.first['org_id']?.toString();
    final now = DateTime.now().toUtc().toIso8601String();
    await _client.from('tax_liabilities').update({
      'status': status,
      'filing_reference': filingReference,
      'submitted_at': status == 'submitted' || status == 'acknowledged' || status == 'paid'
          ? now
          : null,
      'paid_at': status == 'paid' ? now : null,
    }).eq('id', liabilityId);
    if (orgId != null) {
      await _client.from('filing_activity_logs').insert({
        'liability_id': liabilityId,
        'org_id': orgId,
        'event_type': 'status_updated',
        'message': 'Filing status updated to ${status.replaceAll('_', ' ')}.',
        'metadata': {
          'status': status,
          'filing_reference': filingReference,
        },
        'created_by': userId,
      });
    }
  }

  Future<void> addFilingEvidence({
    required String liabilityId,
    required String evidenceType,
    String? referenceNo,
    String? fileUrl,
    String? note,
  }) async {
    final userId = _client.auth.currentUser?.id;
    final orgRows = await _client
        .from('tax_liabilities')
        .select('org_id')
        .eq('id', liabilityId)
        .limit(1);
    if (orgRows is! List || orgRows.isEmpty) throw Exception('Liability not found.');
    final orgId = orgRows.first['org_id']?.toString();
    if (orgId == null) throw Exception('Organization not found for liability.');
    await _client.from('filing_evidence').insert({
      'liability_id': liabilityId,
      'org_id': orgId,
      'evidence_type': evidenceType,
      'reference_no': referenceNo,
      'file_url': fileUrl,
      'note': note,
      'uploaded_by': userId,
    });
    await _client.from('filing_activity_logs').insert({
      'liability_id': liabilityId,
      'org_id': orgId,
      'event_type': 'evidence_added',
      'message': 'Filing evidence attached (${evidenceType.replaceAll('_', ' ')}).',
      'metadata': {
        'reference_no': referenceNo,
        'file_url': fileUrl,
      },
      'created_by': userId,
    });
  }

  Future<void> bulkUpdateFilingStatus({
    required List<String> liabilityIds,
    required String status,
  }) async {
    for (final liabilityId in liabilityIds) {
      await updateFilingStatus(
        liabilityId: liabilityId,
        status: status,
      );
    }
  }

  Future<void> bulkAssignFilings({
    required List<String> liabilityIds,
    required String assigneeUserId,
  }) async {
    if (liabilityIds.isEmpty) return;
    for (final liabilityId in liabilityIds) {
      final rows = await _client
          .from('tax_liabilities')
          .select('org_id')
          .eq('id', liabilityId)
          .limit(1);
      if (rows is! List || rows.isEmpty) continue;
      final orgId = rows.first['org_id']?.toString();
      await _client.from('tax_liabilities').update({
        'assigned_to': assigneeUserId,
      }).eq('id', liabilityId);
      if (orgId != null) {
        await _client.from('filing_activity_logs').insert({
          'liability_id': liabilityId,
          'org_id': orgId,
          'event_type': 'assigned',
          'message': 'Filing assigned to a team member.',
          'metadata': {'assigned_to': assigneeUserId},
          'created_by': _client.auth.currentUser?.id,
        });
      }
    }
  }

  Future<void> bulkSetFilingEscalation({
    required List<String> liabilityIds,
    required String escalationLevel,
  }) async {
    if (liabilityIds.isEmpty) return;
    for (final liabilityId in liabilityIds) {
      final rows = await _client
          .from('tax_liabilities')
          .select('org_id')
          .eq('id', liabilityId)
          .limit(1);
      if (rows is! List || rows.isEmpty) continue;
      final orgId = rows.first['org_id']?.toString();
      await _client.from('tax_liabilities').update({
        'escalation_level': escalationLevel,
      }).eq('id', liabilityId);
      if (orgId != null) {
        await _client.from('filing_activity_logs').insert({
          'liability_id': liabilityId,
          'org_id': orgId,
          'event_type': 'escalation_updated',
          'message':
              'Escalation level updated to ${escalationLevel.replaceAll('_', ' ')}.',
          'metadata': {'escalation_level': escalationLevel},
          'created_by': _client.auth.currentUser?.id,
        });
      }
    }
  }

  Future<int> autoEscalateFilings({
    required String orgId,
  }) async {
    final response = await _client.functions.invoke(
      'filing-automation-sweep',
      body: {
        'org_id': orgId,
        'run_mode': 'manual',
      },
    );
    final data = response.data;
    if (data is! Map || data['ok'] != true) {
      throw Exception('Filing automation sweep failed.');
    }
    final escalations = (data['escalations_changed'] as num?)?.toInt() ?? 0;
    final reminders = (data['reminders_created'] as num?)?.toInt() ?? 0;
    return escalations + reminders;
  }

  Future<void> scheduleReportJob({
    required String orgId,
    required String reportType,
    required String periodKey,
    required String taxTypeFilter,
    required String deliveryChannel,
    required List<String> recipients,
    String? cronExpression,
  }) async {
    await _ensureReportOpsPermission(orgId: orgId);
    await _client.from('report_jobs').insert({
      'org_id': orgId,
      'report_type': reportType,
      'period_key': periodKey,
      'tax_type_filter': taxTypeFilter,
      'status': 'scheduled',
      'delivery_channel': deliveryChannel,
      'recipients': recipients,
      'cron_expression': cronExpression,
      'created_by': _client.auth.currentUser?.id,
    });
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': 'report_job_scheduled',
      'target_resource': 'report_jobs',
      'severity': 'medium',
      'metadata': {
        'report_type': reportType,
        'period_key': periodKey,
        'tax_type_filter': taxTypeFilter,
        'delivery_channel': deliveryChannel,
        'recipients_count': recipients.length,
      },
      'created_by': _client.auth.currentUser?.id,
    });
  }

  Future<void> logReportDelivery({
    required String orgId,
    required String reportJobId,
    required String deliveryChannel,
    required String recipient,
    required String status,
    String? errorMessage,
  }) async {
    await _ensureReportOpsPermission(orgId: orgId);
    await _client.from('report_delivery_logs').insert({
      'org_id': orgId,
      'report_job_id': reportJobId,
      'delivery_channel': deliveryChannel,
      'recipient': recipient,
      'status': status,
      'delivered_at':
          status == 'delivered' ? DateTime.now().toUtc().toIso8601String() : null,
      'error_message': errorMessage,
      'payload': const {'source': 'manual_report_dispatch'},
    });
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': 'report_delivery_logged',
      'target_resource': 'report_delivery_logs',
      'severity': status == 'failed' ? 'high' : 'medium',
      'metadata': {
        'report_job_id': reportJobId,
        'delivery_channel': deliveryChannel,
        'recipient': recipient,
        'status': status,
        'error_message': errorMessage,
      },
      'created_by': _client.auth.currentUser?.id,
    });
  }

  Future<void> updateReportJobStatus({
    required String reportJobId,
    required String status,
    String? errorMessage,
  }) async {
    const allowed = {'scheduled', 'running', 'success', 'failed', 'paused'};
    if (!allowed.contains(status)) {
      throw Exception('Unsupported report job status.');
    }
    final payload = <String, dynamic>{
      'status': status,
      'error_message': errorMessage,
    };
    if (status == 'running') {
      payload['last_run_at'] = DateTime.now().toUtc().toIso8601String();
    }
    final rows = await _client
        .from('report_jobs')
        .select('org_id, status')
        .eq('id', reportJobId)
        .limit(1);
    if (rows is! List || rows.isEmpty) {
      throw Exception('Report job not found.');
    }
    final row = Map<String, dynamic>.from(rows.first as Map);
    final orgId = row['org_id']?.toString();
    final previousStatus = row['status']?.toString();
    if (orgId != null && orgId.isNotEmpty) {
      await _ensureReportOpsPermission(orgId: orgId);
    }
    await _client.from('report_jobs').update(payload).eq('id', reportJobId);
    if (orgId != null && orgId.isNotEmpty) {
      await _client.from('compliance_audit_logs').insert({
        'org_id': orgId,
        'action_type': 'report_job_status_changed',
        'target_resource': 'report_jobs',
        'severity': status == 'failed' ? 'high' : 'medium',
        'metadata': {
          'report_job_id': reportJobId,
          'from_status': previousStatus,
          'to_status': status,
          'error_message': errorMessage,
        },
        'created_by': _client.auth.currentUser?.id,
      });
    }
  }
}
