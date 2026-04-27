import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';
import 'package:sabi_tax/src/shared/theme/app_theme.dart';
import 'package:sabi_tax/src/shared/theme/theme_mode_provider.dart';
import 'package:sabi_tax/src/shared/widgets/sabitax_branding.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ShellMenuItem {
  final String key;
  final String label;
  final IconData icon;
  final String route;

  const ShellMenuItem({
    required this.key,
    required this.label,
    required this.icon,
    required this.route,
  });
}

const shellMenuItems = <ShellMenuItem>[
  ShellMenuItem(key: 'dashboard', label: 'Dashboard', icon: Icons.dashboard_outlined, route: '/app/dashboard'),
  ShellMenuItem(key: 'tax', label: 'Tax Calculator', icon: Icons.calculate_outlined, route: '/app/tax-calculator'),
  ShellMenuItem(key: 'payroll', label: 'Payroll', icon: Icons.payments_outlined, route: '/app/payroll'),
  ShellMenuItem(key: 'invoicing', label: 'Invoicing', icon: Icons.receipt_long_outlined, route: '/app/invoicing'),
  ShellMenuItem(key: 'financials', label: 'Financials', icon: Icons.account_balance_outlined, route: '/app/financials'),
  ShellMenuItem(key: 'filings', label: 'Filings', icon: Icons.task_alt_outlined, route: '/app/filings'),
  ShellMenuItem(key: 'documents', label: 'Documents', icon: Icons.folder_open_outlined, route: '/app/documents'),
  ShellMenuItem(key: 'compliance', label: 'Compliance', icon: Icons.verified_user_outlined, route: '/app/compliance'),
  ShellMenuItem(key: 'payments', label: 'Payments', icon: Icons.wallet_outlined, route: '/app/payments'),
  ShellMenuItem(key: 'reports', label: 'Reports', icon: Icons.analytics_outlined, route: '/app/reports'),
  ShellMenuItem(key: 'ai', label: 'AI Help', icon: Icons.auto_awesome_outlined, route: '/app/ai-assistant'),
  ShellMenuItem(key: 'marketplace', label: 'Marketplace', icon: Icons.storefront_outlined, route: '/app/marketplace'),
  ShellMenuItem(key: 'operations', label: 'Operations', icon: Icons.hub_outlined, route: '/app/operations'),
  ShellMenuItem(key: 'settings', label: 'Settings', icon: Icons.settings_outlined, route: '/app/settings'),
];

class SabiTaxShell extends ConsumerWidget {
  const SabiTaxShell({
    super.key,
    required this.pageTitle,
    required this.activeMenuKey,
    required this.child,
  });

  final String pageTitle;
  final String activeMenuKey;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1024;
        if (!isDesktop) {
          return _MobileShell(
            pageTitle: pageTitle,
            activeMenuKey: activeMenuKey,
            child: child,
          );
        }
        return Scaffold(
          backgroundColor: AppTheme.lightBackground,
          body: Row(
            children: [
              AppSidebar(activeMenuKey: activeMenuKey),
              Expanded(
                child: Column(
                  children: [
                    TopNavbar(pageTitle: pageTitle),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key, required this.activeMenuKey});
  final String activeMenuKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final user = ref.watch(currentUserProvider);
    final fullName = profileAsync.valueOrNull?['full_name']?.toString().trim();
    final role = profileAsync.valueOrNull?['role']?.toString().trim();
    final displayName = (fullName != null && fullName.isNotEmpty)
        ? fullName
        : (user?.email?.split('@').first ?? 'User');
    final roleLabel = (role != null && role.isNotEmpty) ? role : 'Member';
    return Container(
      width: 272,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
            child: const Align(
              alignment: Alignment.centerLeft,
              child: SabiTaxFullLogo(height: SabiTaxBrandSizes.fullSidebarHeader),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: shellMenuItems.length,
              itemBuilder: (context, index) {
                final item = shellMenuItems[index];
                final active = item.key == activeMenuKey;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.go(item.route),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: active ? AppTheme.lightPrimary : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Icon(item.icon, size: 18, color: active ? Colors.white : const Color(0xFF6B7280)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: active ? Colors.white : const Color(0xFF374151),
                                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(roleLabel, style: const TextStyle(color: Color(0xFF6B7280))),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.dark_mode_outlined, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Dark mode')),
                    Switch(
                      value: ref.watch(themeModeProvider) == ThemeMode.dark,
                      onChanged: (_) => ref.read(themeModeProvider.notifier).toggleLightDark(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TopNavbar extends StatelessWidget {
  const TopNavbar({super.key, required this.pageTitle});
  final String pageTitle;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final profileAsync = ref.watch(currentProfileProvider);
        final user = ref.watch(currentUserProvider);
        final fullName = profileAsync.valueOrNull?['full_name']?.toString().trim();
        final displayName = (fullName != null && fullName.isNotEmpty)
            ? fullName
            : (user?.email?.split('@').first ?? 'U');
        final parts = displayName
            .split(' ')
            .where((e) => e.trim().isNotEmpty)
            .map((e) => e.trim())
            .toList();
        final initials = parts.isEmpty
            ? 'U'
            : parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Row(
        children: [
          Text(pageTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(width: 22),
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search',
                  prefixIcon: const Icon(Icons.search),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  fillColor: const Color(0xFFF9FAFB),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          const _TopIconButton(icon: Icons.notifications_none_outlined),
          const SizedBox(width: 8),
          const _TopIconButton(icon: Icons.mail_outline),
          const SizedBox(width: 10),
          CircleAvatar(radius: 17, child: Text(initials)),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add),
            label: const Text('New'),
          ),
        ],
      ),
    );
      },
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Icon(icon, size: 19, color: const Color(0xFF4B5563)),
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.pageTitle,
    required this.activeMenuKey,
    required this.child,
  });

  final String pageTitle;
  final String activeMenuKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final index = switch (activeMenuKey) {
      'dashboard' => 0,
      'filings' => 1,
      'invoicing' => 2,
      _ => 3,
    };
    return Scaffold(
      appBar: AppBar(title: Text(pageTitle)),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: child,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: 'Filings'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Invoices'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'Menu'),
        ],
        onDestinationSelected: (value) {
          switch (value) {
            case 0:
              context.go('/app/dashboard');
              break;
            case 1:
              context.go('/app/filings');
              break;
            case 2:
              context.go('/app/invoicing');
              break;
            default:
              context.go('/app/settings');
              break;
          }
        },
      ),
    );
  }
}
