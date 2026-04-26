import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

class PlanRecord {
  final String id;
  final String name;
  final int priceKobo;
  final List<String> features;

  const PlanRecord({
    required this.id,
    required this.name,
    required this.priceKobo,
    required this.features,
  });

  factory PlanRecord.fromMap(Map<String, dynamic> map) {
    final raw = map['features'];
    final features = <String>[];
    if (raw is List) {
      for (final item in raw) {
        final value = item?.toString().trim();
        if (value != null && value.isNotEmpty) {
          features.add(value);
        }
      }
    }
    return PlanRecord(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      priceKobo: (map['price_kobo'] as num?)?.toInt() ?? 0,
      features: features,
    );
  }
}

class BillingSubscriptionRecord {
  final String id;
  final String planId;
  final String provider;
  final String status;
  final String startsAt;
  final String? endsAt;

  const BillingSubscriptionRecord({
    required this.id,
    required this.planId,
    required this.provider,
    required this.status,
    required this.startsAt,
    this.endsAt,
  });

  factory BillingSubscriptionRecord.fromMap(Map<String, dynamic> map) {
    return BillingSubscriptionRecord(
      id: map['id']?.toString() ?? '',
      planId: map['plan_id']?.toString() ?? '',
      provider: map['provider']?.toString() ?? 'paystack',
      status: map['status']?.toString() ?? 'inactive',
      startsAt: map['starts_at']?.toString() ?? '',
      endsAt: map['ends_at']?.toString(),
    );
  }
}

class PaymentTransactionRecord {
  final String id;
  final String reference;
  final String provider;
  final String status;
  final int amountKobo;
  final String type;
  final String createdAt;

  const PaymentTransactionRecord({
    required this.id,
    required this.reference,
    required this.provider,
    required this.status,
    required this.amountKobo,
    required this.type,
    required this.createdAt,
  });

  factory PaymentTransactionRecord.fromMap(Map<String, dynamic> map) {
    return PaymentTransactionRecord(
      id: map['id']?.toString() ?? '',
      reference: map['reference']?.toString() ?? '',
      provider: map['provider']?.toString() ?? 'paystack',
      status: map['status']?.toString() ?? 'pending',
      amountKobo: (map['amount_kobo'] as num?)?.toInt() ?? 0,
      type: map['type']?.toString() ?? 'subscription',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

class BillingReceiptRecord {
  final String id;
  final String transactionId;
  final String receiptNumber;
  final int amountKobo;
  final String issuedAt;

  const BillingReceiptRecord({
    required this.id,
    required this.transactionId,
    required this.receiptNumber,
    required this.amountKobo,
    required this.issuedAt,
  });

  factory BillingReceiptRecord.fromMap(Map<String, dynamic> map) {
    return BillingReceiptRecord(
      id: map['id']?.toString() ?? '',
      transactionId: map['transaction_id']?.toString() ?? '',
      receiptNumber: map['receipt_number']?.toString() ?? '',
      amountKobo: (map['amount_kobo'] as num?)?.toInt() ?? 0,
      issuedAt: map['issued_at']?.toString() ?? '',
    );
  }
}

class BillingRefundRecord {
  final String id;
  final String transactionId;
  final int amountKobo;
  final String status;
  final String reason;
  final String createdAt;

  const BillingRefundRecord({
    required this.id,
    required this.transactionId,
    required this.amountKobo,
    required this.status,
    required this.reason,
    required this.createdAt,
  });

  factory BillingRefundRecord.fromMap(Map<String, dynamic> map) {
    return BillingRefundRecord(
      id: map['id']?.toString() ?? '',
      transactionId: map['transaction_id']?.toString() ?? '',
      amountKobo: (map['amount_kobo'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'requested',
      reason: map['reason']?.toString() ?? '',
      createdAt: map['created_at']?.toString() ?? '',
    );
  }
}

final billingRefreshProvider = StateProvider<int>((ref) => 0);

final plansProvider = FutureProvider<List<PlanRecord>>((ref) async {
  ref.watch(billingRefreshProvider);
  final client = ref.watch(supabaseClientProvider);
  final rows = await client.from('plans').select('id, name, price_kobo, features');
  if (rows is! List) return const [];
  return rows
      .map((row) => PlanRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final activeSubscriptionProvider = FutureProvider<BillingSubscriptionRecord?>((ref) async {
  ref.watch(billingRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return null;
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('billing_subscriptions')
      .select('id, plan_id, provider, status, starts_at, ends_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false)
      .limit(1);
  if (rows is! List || rows.isEmpty) return null;
  return BillingSubscriptionRecord.fromMap(Map<String, dynamic>.from(rows.first as Map));
});

final paymentTransactionsProvider = FutureProvider<List<PaymentTransactionRecord>>((ref) async {
  ref.watch(billingRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('payment_transactions')
      .select('id, reference, provider, status, amount_kobo, type, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) =>
          PaymentTransactionRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final billingReceiptsProvider = FutureProvider<List<BillingReceiptRecord>>((ref) async {
  ref.watch(billingRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('billing_receipts')
      .select('id, transaction_id, receipt_number, amount_kobo, issued_at')
      .eq('org_id', orgId)
      .order('issued_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => BillingReceiptRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final billingRefundsProvider = FutureProvider<List<BillingRefundRecord>>((ref) async {
  ref.watch(billingRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];
  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('billing_refunds')
      .select('id, transaction_id, amount_kobo, status, reason, created_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);
  if (rows is! List) return const [];
  return rows
      .map((row) => BillingRefundRecord.fromMap(Map<String, dynamic>.from(row as Map)))
      .toList();
});

final hasFeatureProvider = FutureProvider.family<bool, String>((ref, featureKey) async {
  final subscription = await ref.watch(activeSubscriptionProvider.future);
  final plans = await ref.watch(plansProvider.future);
  if (subscription == null || subscription.status != 'active') return false;
  PlanRecord? plan;
  for (final item in plans) {
    if (item.id == subscription.planId) {
      plan = item;
      break;
    }
  }
  if (plan == null) return false;
  return plan.features.contains(featureKey);
});

final billingServiceProvider = Provider<BillingService>((ref) {
  return BillingService(ref.read(supabaseClientProvider));
});

class BillingService {
  BillingService(this._client);
  final SupabaseClient _client;

  Future<String> startSubscriptionCheckout({
    required String orgId,
    required String planId,
    required String provider,
    required int amountKobo,
  }) async {
    final response = await _client.functions.invoke(
      'initialize-billing-checkout',
      body: {
        'org_id': orgId,
        'plan_id': planId,
        'provider': provider,
        'amount_kobo': amountKobo,
      },
    );
    final payload = response.data;
    if (payload is Map && payload['checkout_url'] != null) {
      return payload['checkout_url'].toString();
    }
    throw Exception('Billing checkout initialization failed.');
  }

  Future<void> verifyWebhook({
    required String reference,
    required String signature,
    required bool success,
  }) async {
    final txRows = await _client
        .from('payment_transactions')
        .select('id, org_id, amount_kobo, metadata')
        .eq('reference', reference)
        .limit(1);
    if (txRows is! List || txRows.isEmpty) {
      throw Exception('Transaction reference not found.');
    }
    final tx = Map<String, dynamic>.from(txRows.first as Map);
    final orgId = tx['org_id']?.toString() ?? '';
    final amountKobo = (tx['amount_kobo'] as num?)?.toInt() ?? 0;
    final metadata = Map<String, dynamic>.from((tx['metadata'] as Map?) ?? {});
    final planId = metadata['plan_id']?.toString() ?? 'starter';

    await _client.from('billing_webhook_events').insert({
      'org_id': orgId,
      'provider': reference.startsWith('FLUTTERWAVE') ? 'flutterwave' : 'paystack',
      'reference': reference,
      'signature': signature,
      'is_verified': success,
      'payload': {'reference': reference, 'success': success},
    });

    final status = success ? 'successful' : 'failed';
    await _client
        .from('payment_transactions')
        .update({'status': status}).eq('reference', reference);

    if (success) {
      final starts = DateTime.now();
      final ends = starts.add(const Duration(days: 30));
      await _client.from('billing_subscriptions').insert({
        'org_id': orgId,
        'plan_id': planId,
        'provider': reference.startsWith('FLUTTERWAVE') ? 'flutterwave' : 'paystack',
        'status': 'active',
        'starts_at': _date(starts),
        'ends_at': _date(ends),
      });
      await _client.from('organizations').update({
        'plan_id': planId,
        'sub_status': 'active',
        'plan_expiry_date': ends.toIso8601String(),
      }).eq('id', orgId);
      await _client.from('billing_receipts').insert({
        'org_id': orgId,
        'transaction_id': tx['id'],
        'receipt_number': 'RCPT-${DateTime.now().millisecondsSinceEpoch}',
        'amount_kobo': amountKobo,
      });
    }
  }

  Future<void> requestRefund({
    required String transactionId,
    required String orgId,
    required int amountKobo,
    required String reason,
  }) async {
    await _client.from('billing_refunds').insert({
      'org_id': orgId,
      'transaction_id': transactionId,
      'amount_kobo': amountKobo,
      'reason': reason,
      'status': 'requested',
    });
  }
}

String _date(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
