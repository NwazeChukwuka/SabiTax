import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/shared/theme/app_theme.dart';

class MobileAppShell extends StatelessWidget {
  const MobileAppShell({
    super.key,
    required this.currentIndex,
    required this.title,
    required this.child,
  });

  final int currentIndex;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: child,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: NavigationBar(
            selectedIndex: currentIndex,
            indicatorColor: AppTheme.lightPrimary.withValues(alpha: 0.15),
            backgroundColor: Colors.transparent,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: 'Filings'),
              NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Invoices'),
              NavigationDestination(icon: Icon(Icons.menu), label: 'Menu'),
            ],
            onDestinationSelected: (index) {
              switch (index) {
                case 0:
                  context.go('/m/home');
                  break;
                case 1:
                  context.go('/m/filings');
                  break;
                case 2:
                  context.go('/m/invoices');
                  break;
                default:
                  context.go('/m/menu');
              }
            },
          ),
        ),
      ),
    );
  }
}
