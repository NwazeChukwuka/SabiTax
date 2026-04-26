import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/auth/application/auth_providers.dart';

class AdminGuard extends ConsumerWidget {
  const AdminGuard({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isAdmin = ref.watch(isAdminUserProvider);

    if (user == null) {
      return _GuardMessage(
        title: 'Login required',
        detail: 'You need to login to access tax law administration.',
        actionLabel: 'Go to Login',
        onAction: () => context.go('/auth/login'),
      );
    }

    if (!isAdmin) {
      return _GuardMessage(
        title: 'Admin access only',
        detail: 'Your current account role is not permitted for this page.',
        actionLabel: 'Back to Home',
        onAction: () => context.go('/'),
      );
    }

    return child;
  }
}

class _GuardMessage extends StatelessWidget {
  const _GuardMessage({
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String detail;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Access Control')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(detail, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
