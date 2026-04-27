import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sabi_tax/src/features/auth/presentation/login_screen.dart';
import 'package:sabi_tax/src/features/auth/presentation/signup_screen.dart';
import 'package:sabi_tax/src/features/auth/presentation/accept_invite_screen.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/dashboard_screen.dart';
import 'package:sabi_tax/src/features/dashboard/presentation/module_screens.dart';
import 'package:sabi_tax/src/features/home/presentation/landing_screen.dart';
import 'package:sabi_tax/src/features/marketplace/presentation/marketplace_screen.dart';
import 'package:sabi_tax/src/features/marketplace/presentation/marketplace_moderation_screen.dart';
import 'package:sabi_tax/src/features/mobile/presentation/mobile_screens.dart';
import 'package:sabi_tax/src/features/settings/presentation/tax_law_audit_screen.dart';
import 'package:sabi_tax/src/features/settings/presentation/tax_law_admin_screen.dart';
import 'package:sabi_tax/src/features/tax_calculator/presentation/cit_dashboard_screen.dart';
import 'package:sabi_tax/src/features/tax_calculator/presentation/pit_wizard_screen.dart';

class AppRouter {
  late final router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final user = Supabase.instance.client.auth.currentUser;
      final role = user?.userMetadata?['role']?.toString() ??
          user?.appMetadata['role']?.toString();
      final isAdmin = role == 'admin' || role == 'owner';
      final isAuthPage = state.matchedLocation == '/auth/login' ||
          state.matchedLocation == '/auth/signup';
      final isAdminPage = state.matchedLocation.startsWith('/admin/');
      final isAppPage = state.matchedLocation.startsWith('/app/');

      if (isAdminPage && user == null) {
        return '/auth/login';
      }
      if (isAdminPage && !isAdmin) {
        return '/app/dashboard';
      }
      if (isAppPage && user == null) {
        return '/auth/login';
      }
      if (isAuthPage && user != null) {
        return '/app/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: '/app/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/app/tax-calculator',
        builder: (context, state) => const TaxCalculatorModuleScreen(),
      ),
      GoRoute(
        path: '/app/payroll',
        builder: (context, state) => const PayrollModuleScreen(),
      ),
      GoRoute(
        path: '/app/filings',
        builder: (context, state) => const FilingsModuleScreen(),
      ),
      GoRoute(
        path: '/app/ai-assistant',
        builder: (context, state) => const AiAssistantModuleScreen(),
      ),
      GoRoute(
        path: '/app/invoicing',
        builder: (context, state) => const InvoicingModuleScreen(),
      ),
      GoRoute(
        path: '/app/financials',
        builder: (context, state) => const FinancialsModuleScreen(),
      ),
      GoRoute(
        path: '/app/documents',
        builder: (context, state) => const DocumentsModuleScreen(),
      ),
      GoRoute(
        path: '/app/compliance',
        builder: (context, state) => const ComplianceModuleScreen(),
      ),
      GoRoute(
        path: '/app/payments',
        builder: (context, state) => const PaymentsModuleScreen(),
      ),
      GoRoute(
        path: '/app/reports',
        builder: (context, state) => const ReportsModuleScreen(),
      ),
      GoRoute(
        path: '/app/marketplace',
        builder: (context, state) => const MarketplaceScreen(),
      ),
      GoRoute(
        path: '/app/operations',
        builder: (context, state) => const OperationsModuleScreen(),
      ),
      GoRoute(
        path: '/app/settings',
        builder: (context, state) => const SettingsModuleScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingFlowScreen(),
      ),
      GoRoute(
        path: '/m/home',
        builder: (context, state) => const MobileHomeScreen(),
      ),
      GoRoute(
        path: '/m/filings',
        builder: (context, state) => const MobileFilingsScreen(),
      ),
      GoRoute(
        path: '/m/filings/details',
        builder: (context, state) => const MobileFilingDetailsScreen(),
      ),
      GoRoute(
        path: '/m/invoices',
        builder: (context, state) => const MobileInvoicesScreen(),
      ),
      GoRoute(
        path: '/m/invoices/create',
        builder: (context, state) => const MobileCreateInvoiceScreen(),
      ),
      GoRoute(
        path: '/m/menu',
        builder: (context, state) => const MobileMenuScreen(),
      ),
      GoRoute(
        path: '/m/tax-calculator',
        builder: (context, state) => const MobileTaxCalculatorScreen(),
      ),
      GoRoute(
        path: '/m/tax-calculator/result',
        builder: (context, state) => const MobileTaxResultScreen(),
      ),
      GoRoute(
        path: '/m/payroll',
        builder: (context, state) => const MobilePayrollDashboardScreen(),
      ),
      GoRoute(
        path: '/m/payroll/run',
        builder: (context, state) => const MobileRunPayrollScreen(),
      ),
      GoRoute(
        path: '/m/ai',
        builder: (context, state) => const MobileAiAssistantScreen(),
      ),
      GoRoute(
        path: '/pit',
        builder: (context, state) => const PitWizardScreen(),
      ),
      GoRoute(
        path: '/cit',
        builder: (context, state) => const CitDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/tax-laws',
        builder: (context, state) => const TaxLawAdminScreen(),
      ),
      GoRoute(
        path: '/admin/tax-laws/audit',
        builder: (context, state) => const TaxLawAuditScreen(),
      ),
      GoRoute(
        path: '/admin/marketplace-moderation',
        builder: (context, state) => const MarketplaceModerationScreen(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/auth/accept-invite',
        builder: (context, state) => AcceptInviteScreen(
          token: state.uri.queryParameters['token'] ?? '',
        ),
      ),
    ],
  );
}
