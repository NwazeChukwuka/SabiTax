import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class InvoiceRecord {
  final String id;
  final String customerName;
  final String issueDate;
  final String? dueDate;
  final double totalAmount;
  final String status;
  final String? nrsIrn;

  const InvoiceRecord({
    required this.id,
    required this.customerName,
    required this.issueDate,
    required this.totalAmount,
    required this.status,
    this.dueDate,
    this.nrsIrn,
  });

  factory InvoiceRecord.fromMap(Map<String, dynamic> map) {
    return InvoiceRecord(
      id: map['id']?.toString() ?? '',
      customerName: map['customer_name']?.toString() ?? '',
      issueDate: map['issue_date']?.toString() ?? '',
      dueDate: map['due_date']?.toString(),
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0,
      status: map['status']?.toString() ?? 'draft',
      nrsIrn: map['nrs_irn']?.toString(),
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

  const TaxLiabilityRecord({
    required this.id,
    required this.taxType,
    required this.period,
    required this.amountDue,
    required this.status,
    required this.dueDate,
  });

  factory TaxLiabilityRecord.fromMap(Map<String, dynamic> map) {
    return TaxLiabilityRecord(
      id: map['id']?.toString() ?? '',
      taxType: map['tax_type']?.toString() ?? '',
      period: map['period']?.toString() ?? '',
      amountDue: (map['amount_due'] as num?)?.toDouble() ?? 0,
      status: map['status']?.toString() ?? 'unpaid',
      dueDate: map['due_date']?.toString() ?? '',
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
    return TransactionRecord(
      id: map['id']?.toString() ?? '',
      date: map['date']?.toString() ?? '',
      description: map['description']?.toString() ?? 'Untitled transaction',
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
      .select('id, customer_name, issue_date, due_date, total_amount, status, nrs_irn')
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
      .select('id, tax_type, period, amount_due, status, due_date')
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

  for (final row in rows) {
    if (row.type.toLowerCase() == 'credit') {
      revenue += row.amount;
    } else {
      expense += row.amount;
    }
  }

  final netProfit = revenue - expense;
  return FinancialSummary(
    revenue: revenue,
    expense: expense,
    netProfit: netProfit,
    cashPosition: netProfit,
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
  final categories = <String>{};
  for (final tx in transactions) {
    final category = tx.category?.trim();
    if (category != null && category.isNotEmpty) {
      categories.add(category);
    }
  }

  final materialityThreshold = statements.revenue == 0 ? 0 : statements.revenue * 0.10;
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
          'Materiality threshold is set at 10% of revenue (NGN ${materialityThreshold.toStringAsFixed(2)}). Review unusual postings across ${categories.length} transaction categories for final statutory reporting.',
    ),
  ];
  return notes;
});

final financialsServiceProvider = Provider<FinancialsService>((ref) {
  return FinancialsService(ref.read(supabaseClientProvider));
});

class FinancialsService {
  FinancialsService(this._client);
  final SupabaseClient _client;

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
      return payload['irn'].toString();
    }
    throw Exception('NRS fiscalization failed.');
  }
}
