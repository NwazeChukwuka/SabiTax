import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Provider;

final settingsSecurityServiceProvider = Provider<SettingsSecurityService>((ref) {
  return SettingsSecurityService(ref.read(supabaseClientProvider));
});

class SettingsSecurityService {
  SettingsSecurityService(this._client);
  final SupabaseClient _client;

  Future<String> requireRoleForOrg({
    required String orgId,
    required Set<String> allowedRoles,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('No signed in user.');
    final rows = await _client
        .from('profiles')
        .select('org_id, role')
        .eq('id', user.id)
        .limit(1);
    if (rows is! List || rows.isEmpty) throw Exception('Profile not found.');
    final row = Map<String, dynamic>.from(rows.first as Map);
    final role = row['role']?.toString() ?? '';
    final profileOrgId = row['org_id']?.toString() ?? '';
    if (profileOrgId != orgId || !allowedRoles.contains(role)) {
      throw Exception('You do not have permission for this action.');
    }
    return user.id;
  }

  Future<void> requireAal2() async {
    final aal = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    if (aal.currentLevel?.name != 'aal2') {
      throw Exception('Step-up authentication required. Verify with MFA first.');
    }
  }

  Future<void> requireRecentTotpVerification({
    Duration maxAge = const Duration(minutes: 10),
  }) async {
    final aal = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    if (aal.currentLevel?.name != 'aal2') {
      throw Exception('Step-up authentication required. Verify with MFA first.');
    }
    final now = DateTime.now();
    final latestTotp = aal.currentAuthenticationMethods
        .where((entry) => entry.method.name == 'totp')
        .map((entry) => entry.timestamp)
        .fold<DateTime?>(null, (latest, ts) {
      if (latest == null || ts.isAfter(latest)) return ts;
      return latest;
    });
    if (latestTotp == null || now.difference(latestTotp) > maxAge) {
      throw Exception(
          'Recent MFA verification required. Please verify again and retry.');
    }
  }

  Future<void> verifyStepUpWithTotpCode({
    required String code,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      throw Exception('Verification code is required.');
    }
    final factors = await _client.auth.mfa.listFactors();
    final candidates = factors.totp.isNotEmpty ? factors.totp : factors.all;
    if (candidates.isEmpty) {
      throw Exception('No enrolled MFA factor found.');
    }
    await _client.auth.mfa.challengeAndVerify(
      factorId: candidates.first.id,
      code: trimmed,
    );
  }

  ({bool isAal2, DateTime? latestTotpAt, bool isFresh}) getMfaFreshness({
    Duration maxAge = const Duration(minutes: 10),
  }) {
    final aal = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    final latestTotp = aal.currentAuthenticationMethods
        .where((entry) => entry.method.name == 'totp')
        .map((entry) => entry.timestamp)
        .fold<DateTime?>(null, (latest, ts) {
      if (latest == null || ts.isAfter(latest)) return ts;
      return latest;
    });
    final isAal2 = aal.currentLevel?.name == 'aal2';
    final isFresh =
        isAal2 && latestTotp != null && DateTime.now().difference(latestTotp) <= maxAge;
    return (isAal2: isAal2, latestTotpAt: latestTotp, isFresh: isFresh);
  }

  Future<void> logAudit({
    required String orgId,
    required String createdBy,
    required String actionType,
    required String severity,
    required Map<String, dynamic> metadata,
  }) async {
    await _client.from('compliance_audit_logs').insert({
      'org_id': orgId,
      'action_type': actionType,
      'target_resource': 'settings_security',
      'severity': severity,
      'metadata': metadata,
      'created_by': createdBy,
    });
  }

  Future<void> saveCoreSettings({
    required String userId,
    required String orgId,
    required String fullName,
    required String orgName,
    required String? tin,
    required String companySize,
  }) async {
    await _client.from('profiles').update({
      'full_name': fullName,
    }).eq('id', userId);
    await _client.from('organizations').update({
      'name': orgName,
      'tin': tin,
      'company_size': companySize,
    }).eq('id', orgId);
  }

  Future<void> updateCurrentUserMetadata({
    required Map<String, dynamic> data,
  }) async {
    await _client.auth.updateUser(UserAttributes(data: data));
  }

  Future<void> updateTeamRole({
    required String userId,
    required String role,
  }) async {
    await _client.from('profiles').update({
      'role': role,
    }).eq('id', userId);
  }

  Future<void> createTeamInvitation({
    required String orgId,
    required String email,
    required String role,
    required String token,
    required String invitedBy,
  }) async {
    await _client.from('team_invitations').insert({
      'org_id': orgId,
      'email': email,
      'role': role,
      'token': token,
      'status': 'pending',
      'invited_by': invitedBy,
    });
  }

  Future<void> requestAccountConversion({
    required String orgId,
    required String requestedBy,
    required String fromRole,
    required String toRole,
  }) async {
    await _client.from('account_conversion_requests').insert({
      'org_id': orgId,
      'requested_by': requestedBy,
      'from_role': fromRole,
      'to_role': toRole,
      'reason': 'Requested from settings conversion journey',
      'status': 'pending_review',
    });
  }
}
