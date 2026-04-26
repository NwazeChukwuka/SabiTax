import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sabi_tax/src/app.dart';
import 'package:sabi_tax/src/shared/observability/observability_service.dart';
import 'package:sabi_tax/src/shared/routing/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const sentryDsn = String.fromEnvironment('SENTRY_DSN', defaultValue: '');
  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://example.supabase.co',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'demo-anon-key',
  );
  const mixpanelToken = String.fromEnvironment('MIXPANEL_TOKEN', defaultValue: '');
  const appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  Future<void> bootstrapApp() async {
    // 1. Initialize Hive & Offline Sync
    await Hive.initFlutter();
    // Hive.registerAdapter(SyncActionAdapter()); // Generated later
    await Hive.openBox('sync_queue');

    // 2. Initialize Supabase
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
    await ObservabilityService.initialize(
      mixpanelToken: mixpanelToken,
      environment: appEnv,
    );

    final appRouter = AppRouter();

    runApp(
      ProviderScope(
        child: SabiTaxApp(router: appRouter.router),
      ),
    );
  }

  // 3. Initialize Sentry only when DSN is provided
  if (sentryDsn.isNotEmpty) {
    await SentryFlutter.init(
      (options) {
        options.dsn = sentryDsn;
        options.tracesSampleRate = 1.0;
      },
      appRunner: () async {
        await bootstrapApp();
      },
    );
    return;
  }

  await bootstrapApp();
}
