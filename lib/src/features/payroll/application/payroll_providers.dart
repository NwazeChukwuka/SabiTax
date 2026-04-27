import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;
import 'dart:typed_data';

class EmployeeRecord {
  final String id;
  final String fullName;
  final String? email;
  final double salaryMonthly;
  final String? taxId;
  final double pensionPercent;
  final String? stateCode;
  final String? employmentType;
  final String status;

  const EmployeeRecord({
    required this.id,
    required this.fullName,
    required this.salaryMonthly,
    required this.status,
    this.email,
    this.taxId,
    this.pensionPercent = 0.08,
    this.stateCode,
    this.employmentType,
  });

  factory EmployeeRecord.fromMap(Map<String, dynamic> map) {
    return EmployeeRecord(
      id: map['id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      email: map['email']?.toString(),
      salaryMonthly: (map['salary_monthly'] as num?)?.toDouble() ?? 0.0,
      taxId: map['tax_id']?.toString(),
      pensionPercent: (map['pension_percent'] as num?)?.toDouble() ?? 0.08,
      stateCode: map['state_code']?.toString(),
      employmentType: map['employment_type']?.toString(),
      status: map['status']?.toString() ?? 'active',
    );
  }
}

class PayrollRunRecord {
  final String id;
  final String periodStart;
  final String periodEnd;
  final double grossPay;
  final double totalTax;
  final double netPay;
  final String status;
  final String? executedAt;

  const PayrollRunRecord({
    required this.id,
    required this.periodStart,
    required this.periodEnd,
    required this.grossPay,
    required this.totalTax,
    required this.netPay,
    required this.status,
    this.executedAt,
  });

  factory PayrollRunRecord.fromMap(Map<String, dynamic> map) {
    return PayrollRunRecord(
      id: map['id']?.toString() ?? '',
      periodStart: map['period_start']?.toString() ?? '',
      periodEnd: map['period_end']?.toString() ?? '',
      grossPay: (map['gross_pay'] as num?)?.toDouble() ?? 0.0,
      totalTax: (map['total_tax'] as num?)?.toDouble() ?? 0.0,
      netPay: (map['net_pay'] as num?)?.toDouble() ?? 0.0,
      status: map['status']?.toString() ?? 'calculated',
      executedAt: map['executed_at']?.toString(),
    );
  }
}

class PayrollSummary {
  final int totalEmployees;
  final double totalPayroll;
  final double payeDue;
  final String? nextRemittanceDate;

  const PayrollSummary({
    required this.totalEmployees,
    required this.totalPayroll,
    required this.payeDue,
    this.nextRemittanceDate,
  });
}

class PayrollPayslipRecord {
  final String id;
  final String payrollRunId;
  final String employeeId;
  final double grossPay;
  final double payeTax;
  final double netPay;
  final String? employeeName;

  const PayrollPayslipRecord({
    required this.id,
    required this.payrollRunId,
    required this.employeeId,
    required this.grossPay,
    required this.payeTax,
    required this.netPay,
    this.employeeName,
  });
}

class PayrollRemittanceRecord {
  final String id;
  final String payrollRunId;
  final String dueDate;
  final double amountDue;
  final String status;
  final String? reference;

  const PayrollRemittanceRecord({
    required this.id,
    required this.payrollRunId,
    required this.dueDate,
    required this.amountDue,
    required this.status,
    this.reference,
  });

  factory PayrollRemittanceRecord.fromMap(Map<String, dynamic> map) {
    return PayrollRemittanceRecord(
      id: map['id']?.toString() ?? '',
      payrollRunId: map['payroll_run_id']?.toString() ?? '',
      dueDate: map['due_date']?.toString() ?? '',
      amountDue: (map['amount_due'] as num?)?.toDouble() ?? 0.0,
      status: map['status']?.toString() ?? 'pending',
      reference: map['reference']?.toString(),
    );
  }
}

class PayrollRemittanceAlertSummary {
  final int overdueCount;
  final double overdueAmount;
  final String? nearestDueDate;
  final int dueSoonCount;
  final double dueSoonAmount;

  const PayrollRemittanceAlertSummary({
    required this.overdueCount,
    required this.overdueAmount,
    this.nearestDueDate,
    this.dueSoonCount = 0,
    this.dueSoonAmount = 0,
  });
}

class PayrollAuditLogRecord {
  final String id;
  final String actionType;
  final String? actorUserId;
  final String? targetEntity;
  final String? targetId;
  final String createdAt;

  const PayrollAuditLogRecord({
    required this.id,
    required this.actionType,
    required this.actorUserId,
    required this.targetEntity,
    required this.targetId,
    required this.createdAt,
  });
}

final payrollRefreshProvider = StateProvider<int>((ref) => 0);

final employeesProvider = FutureProvider<List<EmployeeRecord>>((ref) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('employees')
      .select(
          'id, full_name, email, salary_monthly, tax_id, pension_percent, state_code, employment_type, status')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          EmployeeRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final payrollRunsProvider = FutureProvider<List<PayrollRunRecord>>((ref) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payroll_runs')
      .select(
          'id, period_start, period_end, gross_pay, total_tax, net_pay, status, executed_at')
      .eq('org_id', orgId)
      .order('executed_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          PayrollRunRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final payrollSummaryProvider = FutureProvider<PayrollSummary>((ref) async {
  final employees = await ref.watch(employeesProvider.future);
  final runs = await ref.watch(payrollRunsProvider.future);
  final configs = await ref.watch(publishedTaxLawConfigsProvider.future);
  final regimeState = ref.watch(taxRegimeProvider);

  final totalPayroll = employees.fold<double>(
    0.0,
    (sum, e) => sum + (e.status == 'active' ? e.salaryMonthly : 0.0),
  );
  final payeDue = TaxCalculatorEngine()
      .computePayeWht(
        input: PayeWhtComputationInput(
          assessmentYear: regimeState.assessmentYear,
          payrollBase: totalPayroll,
          vendorPaymentBase: 0,
          assessableProfit: 0,
          turnover: 0,
          fuelLitres: 0,
        ),
        selection: regimeState.regimeSelection,
        configs: configs,
      )
      .totalTax;
  return PayrollSummary(
    totalEmployees: employees.where((e) => e.status == 'active').length,
    totalPayroll: totalPayroll,
    payeDue: payeDue,
    nextRemittanceDate: runs.isEmpty ? null : runs.first.periodEnd,
  );
});

final payrollPayslipsByRunProvider =
    FutureProvider.family<List<PayrollPayslipRecord>, String>(
        (ref, runId) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null || runId.isEmpty) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payroll_payslips')
      .select(
          'id, payroll_run_id, employee_id, gross_pay, paye_tax, net_pay, employees!inner(full_name)')
      .eq('org_id', orgId)
      .eq('payroll_run_id', runId);
  if (rows is! List) return const [];
  return rows.map((row) {
    final map = Map<String, dynamic>.from(row as Map);
    final employeeMap = map['employees'] as Map?;
    return PayrollPayslipRecord(
      id: map['id']?.toString() ?? '',
      payrollRunId: map['payroll_run_id']?.toString() ?? '',
      employeeId: map['employee_id']?.toString() ?? '',
      grossPay: (map['gross_pay'] as num?)?.toDouble() ?? 0.0,
      payeTax: (map['paye_tax'] as num?)?.toDouble() ?? 0.0,
      netPay: (map['net_pay'] as num?)?.toDouble() ?? 0.0,
      employeeName: employeeMap?['full_name']?.toString(),
    );
  }).toList();
});

final payrollRemittancesProvider =
    FutureProvider<List<PayrollRemittanceRecord>>((ref) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payroll_remittances')
      .select('id, payroll_run_id, due_date, amount_due, status, reference')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => PayrollRemittanceRecord.fromMap(
          Map<String, dynamic>.from(row as Map)))
      .toList();
});

final payrollRemittanceAlertProvider =
    FutureProvider<PayrollRemittanceAlertSummary>((ref) async {
  final remittances = await ref.watch(payrollRemittancesProvider.future);
  final today = DateTime.now();
  final overdue = remittances.where((row) {
    final due = DateTime.tryParse(row.dueDate);
    if (due == null) return false;
    final unresolved = row.status == 'pending' || row.status == 'submitted';
    return unresolved &&
        due.isBefore(DateTime(today.year, today.month, today.day));
  }).toList();
  final dueSoon = remittances.where((row) {
    final due = DateTime.tryParse(row.dueDate);
    if (due == null) return false;
    final unresolved = row.status == 'pending' || row.status == 'submitted';
    final days = due.difference(today).inDays;
    return unresolved && days >= 0 && days <= 7;
  }).toList();

  overdue.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return PayrollRemittanceAlertSummary(
    overdueCount: overdue.length,
    overdueAmount: overdue.fold<double>(0.0, (sum, row) => sum + row.amountDue),
    nearestDueDate: overdue.isEmpty ? null : overdue.first.dueDate,
    dueSoonCount: dueSoon.length,
    dueSoonAmount: dueSoon.fold<double>(0.0, (sum, row) => sum + row.amountDue),
  );
});

final payrollAuditLogsProvider =
    FutureProvider<List<PayrollAuditLogRecord>>((ref) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payroll_audit_logs')
      .select(
          'id, action_type, actor_user_id, target_entity, target_id, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false)
      .limit(40);
  if (rows is! List) return const [];
  return rows.map((row) {
    final map = Map<String, dynamic>.from(row as Map);
    return PayrollAuditLogRecord(
      id: map['id']?.toString() ?? '',
      actionType: map['action_type']?.toString() ?? '',
      actorUserId: map['actor_user_id']?.toString(),
      targetEntity: map['target_entity']?.toString(),
      targetId: map['target_id']?.toString(),
      createdAt: map['created_at']?.toString() ?? '',
    );
  }).toList();
});

final payrollServiceProvider = Provider<PayrollService>((ref) {
  return PayrollService(ref.read(supabaseClientProvider));
});

class PayrollService {
  PayrollService(this._client);
  final SupabaseClient _client;

  Future<void> createEmployee({
    required String orgId,
    required String fullName,
    String? email,
    required double salaryMonthly,
    String? taxId,
    double pensionPercent = 0.08,
    String? stateCode,
    String? employmentType,
    String? actorUserId,
  }) async {
    await _client.from('employees').insert({
      'org_id': orgId,
      'full_name': fullName,
      'email': email,
      'salary_monthly': salaryMonthly,
      'tax_id': taxId,
      'pension_percent': pensionPercent,
      'state_code': stateCode,
      'employment_type': employmentType,
      'status': 'active',
    });
    await _insertAuditLog(
      orgId: orgId,
      actionType: 'employee_created',
      actorUserId: actorUserId,
      targetEntity: 'employee',
    );
  }

  Future<void> runPayroll({
    required String orgId,
    required DateTime periodStart,
    required DateTime periodEnd,
    required List<EmployeeRecord> employees,
    required int assessmentYear,
    required RegimeSelection regimeSelection,
    required List<TaxLawConfigRecord> taxConfigs,
    String? actorUserId,
  }) async {
    final grossPay =
        employees.fold<double>(0.0, (sum, e) => sum + e.salaryMonthly);
    final taxResult = TaxCalculatorEngine().computePayeWht(
      input: PayeWhtComputationInput(
        assessmentYear: assessmentYear,
        payrollBase: grossPay,
        vendorPaymentBase: 0,
        assessableProfit: 0,
        turnover: 0,
        fuelLitres: 0,
      ),
      selection: regimeSelection,
      configs: taxConfigs,
    );
    final totalTax = taxResult.totalTax;
    final netPay = grossPay - totalTax;

    final runRows = await _client
        .from('payroll_runs')
        .insert({
          'org_id': orgId,
          'period_start': _date(periodStart),
          'period_end': _date(periodEnd),
          'gross_pay': grossPay,
          'total_tax': totalTax,
          'net_pay': netPay,
          'status': 'calculated',
        })
        .select('id')
        .limit(1);

    final runId = (runRows as List).first['id']?.toString();
    if (runId == null) return;

    final slips = employees
        .map(
          (e) => {
            'org_id': orgId,
            'payroll_run_id': runId,
            'employee_id': e.id,
            'gross_pay': e.salaryMonthly,
            'paye_tax':
                grossPay <= 0 ? 0 : (e.salaryMonthly / grossPay) * totalTax,
            'net_pay': e.salaryMonthly -
                (grossPay <= 0 ? 0 : (e.salaryMonthly / grossPay) * totalTax),
          },
        )
        .toList();
    if (slips.isNotEmpty) {
      await _client.from('payroll_payslips').insert(slips);
    }
    await _insertAuditLog(
      orgId: orgId,
      actionType: 'payroll_run_calculated',
      actorUserId: actorUserId,
      targetEntity: 'payroll_run',
      targetId: runId,
      metadata: {
        'gross_pay': grossPay,
        'total_tax': totalTax,
        'net_pay': netPay,
      },
    );
  }

  Future<void> scheduleRemittanceForRun({
    required String orgId,
    required PayrollRunRecord run,
    String? actorUserId,
  }) async {
    final dueDate =
        DateTime.tryParse(run.periodEnd)?.add(const Duration(days: 10)) ??
            DateTime.now().add(const Duration(days: 10));
    await _client.from('payroll_remittances').insert({
      'org_id': orgId,
      'payroll_run_id': run.id,
      'due_date': _date(dueDate),
      'amount_due': run.totalTax,
      'status': 'pending',
      'reference': 'PAYE-${run.id.substring(0, 8).toUpperCase()}',
    });
    await _insertAuditLog(
      orgId: orgId,
      actionType: 'remittance_scheduled',
      actorUserId: actorUserId,
      targetEntity: 'payroll_run',
      targetId: run.id,
    );
  }

  Future<void> markRemittanceSubmitted({
    required String remittanceId,
    String? actorUserId,
  }) async {
    await setRemittanceStatus(
      remittanceId: remittanceId,
      status: 'submitted',
      actorUserId: actorUserId,
    );
  }

  Future<void> setRemittanceStatus({
    required String remittanceId,
    required String status,
    String? actorUserId,
  }) async {
    if (!{'pending', 'submitted', 'paid', 'failed'}.contains(status)) {
      throw Exception('Invalid remittance status: $status');
    }
    final rows = await _client
        .from('payroll_remittances')
        .select('org_id')
        .eq('id', remittanceId)
        .limit(1);
    await _client
        .from('payroll_remittances')
        .update({'status': status}).eq('id', remittanceId);
    final rowList = rows is List ? rows : const [];
    final orgId =
        rowList.isNotEmpty ? rowList.first['org_id']?.toString() : null;
    if (orgId != null) {
      await _insertAuditLog(
        orgId: orgId,
        actionType: 'remittance_status_updated',
        actorUserId: actorUserId,
        targetEntity: 'remittance',
        targetId: remittanceId,
        metadata: {'status': status},
      );
    }
  }

  Future<void> setPayrollRunStatus({
    required String runId,
    required String status,
    String? actorUserId,
  }) async {
    const allowed = {'calculated', 'approved', 'posted'};
    if (!allowed.contains(status)) {
      throw Exception('Invalid payroll run status: $status');
    }
    final rows = await _client
        .from('payroll_runs')
        .select(
            'org_id, period_start, period_end, gross_pay, total_tax, net_pay')
        .eq('id', runId)
        .limit(1);
    final rowList = rows is List ? rows : const [];
    final run = rowList.isNotEmpty
        ? Map<String, dynamic>.from(rowList.first as Map)
        : null;
    await _client
        .from('payroll_runs')
        .update({'status': status}).eq('id', runId);
    final orgId = run?['org_id']?.toString();
    if (orgId != null) {
      await _insertAuditLog(
        orgId: orgId,
        actionType: 'payroll_run_status_updated',
        actorUserId: actorUserId,
        targetEntity: 'payroll_run',
        targetId: runId,
        metadata: {'status': status},
      );
      if (status == 'posted') {
        final grossPay = (run?['gross_pay'] as num?)?.toDouble() ?? 0;
        final totalTax = (run?['total_tax'] as num?)?.toDouble() ?? 0;
        final netPay = (run?['net_pay'] as num?)?.toDouble() ?? 0;
        final date = run?['period_end']?.toString() ?? _date(DateTime.now());
        await _client.from('transactions').insert([
          {
            'org_id': orgId,
            'date': date,
            'description':
                'Payroll expense posted for run ${runId.substring(0, 8)}',
            'amount': grossPay,
            'type': 'debit',
            'category': 'payroll_expense',
          },
          {
            'org_id': orgId,
            'date': date,
            'description':
                'PAYE liability accrued for run ${runId.substring(0, 8)}',
            'amount': totalTax,
            'type': 'credit',
            'category': 'tax_payable',
          },
          {
            'org_id': orgId,
            'date': date,
            'description':
                'Net salary payable for run ${runId.substring(0, 8)}',
            'amount': netPay,
            'type': 'credit',
            'category': 'salary_payable',
          },
        ]);
      }
    }
  }

  Future<String> generateAndUploadPayslipPack({
    required String orgId,
    required PayrollRunRecord run,
  }) async {
    final rows = await _client
        .from('payroll_payslips')
        .select(
            'id, payroll_run_id, employee_id, gross_pay, paye_tax, net_pay, employees!inner(full_name)')
        .eq('org_id', orgId)
        .eq('payroll_run_id', run.id);
    if (rows is! List || rows.isEmpty) {
      throw Exception('No payslips found for selected payroll run.');
    }

    final slips = rows.map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      final employeeMap = map['employees'] as Map?;
      return PayrollPayslipRecord(
        id: map['id']?.toString() ?? '',
        payrollRunId: map['payroll_run_id']?.toString() ?? '',
        employeeId: map['employee_id']?.toString() ?? '',
        grossPay: (map['gross_pay'] as num?)?.toDouble() ?? 0.0,
        payeTax: (map['paye_tax'] as num?)?.toDouble() ?? 0.0,
        netPay: (map['net_pay'] as num?)?.toDouble() ?? 0.0,
        employeeName: employeeMap?['full_name']?.toString(),
      );
    }).toList();

    final pdfBytes = await _buildPayslipPackPdf(run: run, slips: slips);
    final filename =
        'payroll_payslips_${run.periodStart}_${run.periodEnd}_${run.id.substring(0, 8)}.pdf';
    final path = '$orgId/$filename';
    await _client.storage.from('documents').uploadBinary(
          path,
          pdfBytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'application/pdf',
          ),
        );
    return path;
  }

  Future<void> _insertAuditLog({
    required String orgId,
    required String actionType,
    String? actorUserId,
    String? targetEntity,
    String? targetId,
    Map<String, dynamic>? metadata,
  }) async {
    await _client.from('payroll_audit_logs').insert({
      'org_id': orgId,
      'action_type': actionType,
      'actor_user_id': actorUserId,
      'target_entity': targetEntity,
      'target_id': targetId,
      'metadata': metadata ?? const {},
    });
  }
}

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _money(double amount) => amount.toStringAsFixed(2);

Future<Uint8List> _buildPayslipPackPdf({
  required PayrollRunRecord run,
  required List<PayrollPayslipRecord> slips,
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
      build: (_) {
        return [
          pw.Text(
            'SabiTax Payroll Payslip Pack',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Period: ${run.periodStart} to ${run.periodEnd}'),
          pw.Text(
              'Generated: ${DateTime.now().toIso8601String().split("T").first}'),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: const [
              'Employee',
              'Gross Pay',
              'PAYE',
              'Net Pay',
            ],
            data: slips
                .map((s) => [
                      s.employeeName ?? s.employeeId,
                      _money(s.grossPay),
                      _money(s.payeTax),
                      _money(s.netPay),
                    ])
                .toList(),
          ),
        ];
      },
    ),
  );
  return doc.save();
}
