import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client.auth.onAuthStateChange;
});

final currentSessionProvider = Provider<Session?>((ref) {
  return ref.watch(supabaseClientProvider).auth.currentSession;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(currentSessionProvider)?.user;
});

final currentUserRoleProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final fromUser = user.userMetadata?['role']?.toString();
  final fromApp = user.appMetadata['role']?.toString();
  return fromUser ?? fromApp;
});

final isAdminUserProvider = Provider<bool>((ref) {
  final role = ref.watch(currentUserRoleProvider);
  return role == 'admin' || role == 'owner';
});

final accountRefreshProvider = StateProvider<int>((ref) => 0);

final currentProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(accountRefreshProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('profiles')
      .select('id, org_id, full_name, email, role')
      .eq('id', user.id)
      .limit(1);

  if (rows is List && rows.isNotEmpty) {
    return Map<String, dynamic>.from(rows.first as Map);
  }
  return null;
});

final currentOrgIdProvider = FutureProvider<String?>((ref) async {
  final profile = await ref.watch(currentProfileProvider.future);
  return profile?['org_id']?.toString();
});

final currentOrganizationProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(accountRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return null;

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('organizations')
      .select('id, name, tin, company_size, is_verified')
      .eq('id', orgId)
      .limit(1);

  if (rows is List && rows.isNotEmpty) {
    return Map<String, dynamic>.from(rows.first as Map);
  }
  return null;
});

final teamMembersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(accountRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('profiles')
      .select('id, full_name, email, role, org_id')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);

  if (rows is! List) return const [];
  return rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
});

final teamInvitationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(accountRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('team_invitations')
      .select('id, email, role, token, status, created_at, expires_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);

  if (rows is! List) return const [];
  return rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
});

final accountConversionRequestsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(accountRefreshProvider);
  final orgId = await ref.watch(currentOrgIdProvider.future);
  if (orgId == null) return const [];

  final client = ref.watch(supabaseClientProvider);
  final rows = await client
      .from('account_conversion_requests')
      .select('id, requested_by, from_role, to_role, reason, status, created_at, reviewed_at')
      .eq('org_id', orgId)
      .order('created_at', ascending: false);

  if (rows is! List) return const [];
  return rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
});
