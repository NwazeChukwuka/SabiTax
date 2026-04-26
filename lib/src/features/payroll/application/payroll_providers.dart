import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;
import 'dart:typed_data';

class EmployeeRecord {
  final String id;
  final String fullName;
  final String? email;
  final double salaryMonthly;
  final String status;

  const EmployeeRecord({
    required this.id,
    required this.fullName,
    required this.salaryMonthly,
    required this.status,
    this.email,
  });

  factory EmployeeRecord.fromMap(Map<String, dynamic> map) {
    return EmployeeRecord(
      id: map['id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      email: map['email']?.toString(),
      salaryMonthly: (map['salary_monthly'] as num?)?.toDouble() ?? 0.0,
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
  final String? executedAt;

  const PayrollRunRecord({
    required this.id,
    required this.periodStart,
    required this.periodEnd,
    required this.grossPay,
    required this.totalTax,
    required this.netPay,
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

  const PayrollRemittanceAlertSummary({
    required this.overdueCount,
    required this.overdueAmount,
    this.nearestDueDate,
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
      .select('id, full_name, email, salary_monthly, status')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => EmployeeRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final payrollRunsProvider = FutureProvider<List<PayrollRunRecord>>((ref) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payroll_runs')
      .select('id, period_start, period_end, gross_pay, total_tax, net_pay, executed_at')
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

  final totalPayroll = employees.fold<double>(
    0.0,
    (sum, e) => sum + (e.status == 'active' ? e.salaryMonthly : 0.0),
  );
  final payeDue = totalPayroll * 0.10;
  return PayrollSummary(
    totalEmployees: employees.where((e) => e.status == 'active').length,
    totalPayroll: totalPayroll,
    payeDue: payeDue,
    nextRemittanceDate: runs.isEmpty ? null : runs.first.periodEnd,
  );
});

final payrollPayslipsByRunProvider =
    FutureProvider.family<List<PayrollPayslipRecord>, String>((ref, runId) async {
  ref.watch(payrollRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null || runId.isEmpty) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payroll_payslips')
      .select('id, payroll_run_id, employee_id, gross_pay, paye_tax, net_pay, employees!inner(full_name)')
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
      .map((row) =>
          PayrollRemittanceRecord.fromMap(Map<String, dynamic>.from(row as Map)))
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
    return unresolved && due.isBefore(DateTime(today.year, today.month, today.day));
  }).toList();

  overdue.sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return PayrollRemittanceAlertSummary(
    overdueCount: overdue.length,
    overdueAmount: overdue.fold<double>(0.0, (sum, row) => sum + row.amountDue),
    nearestDueDate: overdue.isEmpty ? null : overdue.first.dueDate,
  );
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
  }) async {
    await _client.from('employees').insert({
      'org_id': orgId,
      'full_name': fullName,
      'email': email,
      'salary_monthly': salaryMonthly,
      'status': 'active',
    });
  }

  Future<void> runPayroll({
    required String orgId,
    required DateTime periodStart,
    required DateTime periodEnd,
    required List<EmployeeRecord> employees,
  }) async {
    final grossPay =
        employees.fold<double>(0.0, (sum, e) => sum + e.salaryMonthly);
    final totalTax = grossPay * 0.10;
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
            'paye_tax': e.salaryMonthly * 0.10,
            'net_pay': e.salaryMonthly * 0.90,
          },
        )
        .toList();
    if (slips.isNotEmpty) {
      await _client.from('payroll_payslips').insert(slips);
    }
  }

  Future<void> scheduleRemittanceForRun({
    required String orgId,
    required PayrollRunRecord run,
  }) async {
    final dueDate = DateTime.tryParse(run.periodEnd)?.add(const Duration(days: 10)) ??
        DateTime.now().add(const Duration(days: 10));
    await _client.from('payroll_remittances').insert({
      'org_id': orgId,
      'payroll_run_id': run.id,
      'due_date': _date(dueDate),
      'amount_due': run.totalTax,
      'status': 'pending',
      'reference': 'PAYE-${run.id.substring(0, 8).toUpperCase()}',
    });
  }

  Future<void> markRemittanceSubmitted({
    required String remittanceId,
  }) async {
    await setRemittanceStatus(remittanceId: remittanceId, status: 'submitted');
  }

  Future<void> setRemittanceStatus({
    required String remittanceId,
    required String status,
  }) async {
    if (!{'pending', 'submitted', 'paid', 'failed'}.contains(status)) {
      throw Exception('Invalid remittance status: $status');
    }
    await _client.from('payroll_remittances').update({
      'status': status,
    }).eq('id', remittanceId);
  }

  Future<String> generateAndUploadPayslipPack({
    required String orgId,
    required PayrollRunRecord run,
  }) async {
    final rows = await _client
        .from('payroll_payslips')
        .select('id, payroll_run_id, employee_id, gross_pay, paye_tax, net_pay, employees!inner(full_name)')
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
          pw.Text('Generated: ${DateTime.now().toIso8601String().split("T").first}'),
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
