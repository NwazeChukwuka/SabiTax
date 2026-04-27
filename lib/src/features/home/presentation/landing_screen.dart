import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/features/home/application/landing_content_providers.dart';
import 'package:sabi_tax/src/shared/tax_engine/data/tax_law_config_repository.dart';
import 'package:sabi_tax/src/shared/tax_engine/domain/tax_engine_models.dart';
import 'package:sabi_tax/src/shared/tax_engine/engine/tax_calculator_engine.dart';
import 'package:sabi_tax/src/shared/tax_engine/providers/tax_regime_provider.dart';
import 'package:sabi_tax/src/shared/widgets/glass_container.dart';
import 'package:sabi_tax/src/shared/widgets/sabitax_branding.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LandingScreen extends ConsumerWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = Supabase.instance.client.auth.currentUser != null;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _TopNav(
              onPitTap: () => context.go('/pit'),
              onCitTap: () => context.go('/cit'),
              onAdminTap: () => context.go('/admin/tax-laws'),
              onLoginTap: () => context.go('/auth/login'),
              onSignupTap: () => context.go('/auth/signup'),
              onBasicTaxTap: () => _showBasicTaxEstimator(context, ref),
              onCompareTap: () => _showRegimeComparison(context, ref),
              onOpenAppTap:
                  loggedIn ? () => context.go('/app/dashboard') : null,
              loggedIn: loggedIn,
            ),
          ),
          SliverToBoxAdapter(
            child: _HeroSection(
              onPrimaryTap: () => _showBasicTaxEstimator(context, ref),
              onSecondaryTap: () => _showRegimeComparison(context, ref),
              onAuthTap: () => context.go('/auth/signup'),
            ),
          ),
          const SliverToBoxAdapter(child: _TrustMetricsSection()),
          const SliverToBoxAdapter(child: _ProductModulesSection()),
          const SliverToBoxAdapter(child: _WorkflowSection()),
          const SliverToBoxAdapter(child: _WhySabiTaxSection()),
          const SliverToBoxAdapter(child: _PricingStyleSection()),
          SliverToBoxAdapter(
            child: _CtaSection(
              onPrimaryTap: () => context.go('/pit'),
              onSecondaryTap: () => context.go('/cit'),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

final List<TaxLawConfigRecord> _landingTaxFallbackConfigs = [
  TaxLawConfigRecord(
    regimeKey: 'legacy',
    taxType: 'pit',
    assessmentYearStart: 1900,
    assessmentYearEnd: 2025,
    configJson: const {
      'bands': [
        {'limit': 300000, 'rate': 0.07, 'label': 'First NGN 300,000 @ 7%'},
        {'limit': 300000, 'rate': 0.11, 'label': 'Next NGN 300,000 @ 11%'},
        {'limit': 500000, 'rate': 0.15, 'label': 'Next NGN 500,000 @ 15%'},
        {'limit': 500000, 'rate': 0.19, 'label': 'Next NGN 500,000 @ 19%'},
        {'limit': 1600000, 'rate': 0.21, 'label': 'Next NGN 1,600,000 @ 21%'},
        {'limit': null, 'rate': 0.24, 'label': 'Above NGN 3,200,000 @ 24%'},
      ],
      'reliefs': {
        'cra_percent': 0.20,
        'cra_additional_percent': 0.01,
        'cra_fixed_floor': 200000,
      },
      'minimum_tax_rate': 0.01,
    },
    legalCitations: const [
      'Personal Income Tax Act (legacy)',
    ],
    status: 'published',
    isActive: true,
  ),
  TaxLawConfigRecord(
    regimeKey: 'nta_2025',
    taxType: 'pit',
    assessmentYearStart: 2026,
    configJson: const {
      'zero_tax_threshold': 800000,
      'bands': [
        {'limit': 2200000, 'rate': 0.15, 'label': 'Next NGN 2,200,000 @ 15%'},
        {'limit': 9000000, 'rate': 0.18, 'label': 'Next NGN 9,000,000 @ 18%'},
        {'limit': 13000000, 'rate': 0.21, 'label': 'Next NGN 13,000,000 @ 21%'},
        {'limit': 25000000, 'rate': 0.23, 'label': 'Next NGN 25,000,000 @ 23%'},
        {'limit': null, 'rate': 0.25, 'label': 'Above threshold @ 25%'},
      ],
      'reliefs': {
        'rent_relief_percent': 0.20,
        'rent_relief_cap': 500000,
      },
      'minimum_tax_rate': 0.00,
    },
    legalCitations: const [
      'Nigeria Tax Act 2025 - PIT schedule',
      'Nigeria Tax Act 2025 - rent relief provisions',
    ],
    status: 'published',
    isActive: true,
  ),
];

Future<({List<TaxLawConfigRecord> configs, bool usedFallback})>
    _loadLandingPitConfigs(WidgetRef ref) async {
  try {
    final published = await ref.read(publishedTaxLawConfigsProvider.future);
    final pitConfigs = published.where((c) => c.taxType == 'pit').toList();
    if (pitConfigs.isNotEmpty) {
      return (configs: pitConfigs, usedFallback: false);
    }
  } catch (error) {
    debugPrint('Landing PIT config fallback activated: $error');
  }
  return (configs: _landingTaxFallbackConfigs, usedFallback: true);
}

void _showBasicTaxEstimator(BuildContext context, WidgetRef ref) {
  final incomeController = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (context) {
      double estimate = 0;
      String? error;
      bool loading = false;
      bool usingOfflineFallback = false;
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Basic Tax Calculator'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Quick estimate only. Use full calculator after sign in for detailed reliefs and legal citations.'),
                const SizedBox(height: 10),
                TextField(
                  controller: incomeController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Annual income (NGN)',
                  ),
                ),
                const SizedBox(height: 10),
                if (error != null) ...[
                  Text(error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 10),
                ],
                if (usingOfflineFallback) ...[
                  Text(
                    'Using offline fallback tax-law data (NTA 2025+ baseline).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  'Estimated annual tax: ₦${estimate.toStringAsFixed(2)}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            FilledButton.tonal(
              onPressed: loading
                  ? null
                  : () async {
                      try {
                        setState(() {
                          loading = true;
                          error = null;
                        });
                        final income =
                            double.tryParse(incomeController.text.trim()) ?? 0;
                        final source = await _loadLandingPitConfigs(ref);
                        final engine = ref.read(taxCalculatorEngineProvider);
                        final result = engine.computePit(
                          input: PitComputationInput(
                            assessmentYear: DateTime.now().year >= 2026
                                ? DateTime.now().year
                                : 2026,
                            annualGrossIncome: income,
                          ),
                          selection: RegimeSelection.nta2025,
                          configs: source.configs,
                        );
                        setState(() {
                          estimate = result.totalTax;
                          usingOfflineFallback = source.usedFallback;
                        });
                      } catch (e) {
                        final raw = e.toString().toLowerCase();
                        final likelyAccessIssue = raw.contains('row-level') ||
                            raw.contains('permission') ||
                            raw.contains('not authorized') ||
                            raw.contains('jwt') ||
                            raw.contains('network') ||
                            raw.contains('socket') ||
                            raw.contains('timeout');
                        setState(() {
                          error = likelyAccessIssue
                              ? 'Estimator could not reach tax-law data. Check Supabase connection and public read policy for published laws.'
                              : 'Could not compute estimate right now.';
                        });
                      } finally {
                        setState(() => loading = false);
                      }
                    },
              child: Text(loading ? 'Calculating...' : 'Estimate'),
            ),
            FilledButton(
              onPressed: () => context.go('/auth/signup'),
              child: const Text('Sign up for full calculator'),
            ),
          ],
        ),
      );
    },
  );
}

void _showRegimeComparison(BuildContext context, WidgetRef ref) {
  final incomeController = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (context) {
      double legacy = 0;
      double nta = 0;
      String? error;
      bool loading = false;
      bool usingOfflineFallback = false;
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Legacy vs NTA 2025'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick comparison estimate based on annual income.'),
                const SizedBox(height: 10),
                TextField(
                  controller: incomeController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Annual income (NGN)'),
                ),
                const SizedBox(height: 12),
                if (error != null) ...[
                  Text(error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                ],
                if (usingOfflineFallback) ...[
                  Text(
                    'Using offline fallback tax-law data.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                    'Legacy estimate (AY 2025): ₦${legacy.toStringAsFixed(2)}'),
                const SizedBox(height: 4),
                Text('NTA estimate (AY 2026+): ₦${nta.toStringAsFixed(2)}'),
                const SizedBox(height: 8),
                Text(
                  'Difference: ₦${(nta - legacy).toStringAsFixed(2)}',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            FilledButton.tonal(
              onPressed: loading
                  ? null
                  : () async {
                      try {
                        setState(() {
                          loading = true;
                          error = null;
                        });
                        final income =
                            double.tryParse(incomeController.text.trim()) ?? 0;
                        final source = await _loadLandingPitConfigs(ref);
                        final engine = ref.read(taxCalculatorEngineProvider);
                        final legacyResult = engine.computePit(
                          input: PitComputationInput(
                            assessmentYear: 2025,
                            annualGrossIncome: income,
                          ),
                          selection: RegimeSelection.legacy,
                          configs: source.configs,
                        );
                        final ntaResult = engine.computePit(
                          input: PitComputationInput(
                            assessmentYear: DateTime.now().year >= 2026
                                ? DateTime.now().year
                                : 2026,
                            annualGrossIncome: income,
                          ),
                          selection: RegimeSelection.nta2025,
                          configs: source.configs,
                        );
                        setState(() {
                          legacy = legacyResult.totalTax;
                          nta = ntaResult.totalTax;
                          usingOfflineFallback = source.usedFallback;
                        });
                      } catch (e) {
                        final raw = e.toString().toLowerCase();
                        final likelyAccessIssue = raw.contains('row-level') ||
                            raw.contains('permission') ||
                            raw.contains('not authorized') ||
                            raw.contains('jwt') ||
                            raw.contains('network') ||
                            raw.contains('socket') ||
                            raw.contains('timeout');
                        setState(() {
                          error = likelyAccessIssue
                              ? 'Comparison could not reach tax-law data. Check Supabase connection and public read policy for published laws.'
                              : 'Could not compute comparison right now.';
                        });
                      } finally {
                        setState(() => loading = false);
                      }
                    },
              child: Text(loading ? 'Comparing...' : 'Compare'),
            ),
            FilledButton(
              onPressed: () => context.go('/auth/signup'),
              child: const Text('Use full calculator'),
            ),
          ],
        ),
      );
    },
  );
}

class _TopNav extends StatelessWidget {
  const _TopNav({
    required this.onPitTap,
    required this.onCitTap,
    required this.onAdminTap,
    required this.onLoginTap,
    required this.onSignupTap,
    required this.onBasicTaxTap,
    required this.onCompareTap,
    required this.onOpenAppTap,
    required this.loggedIn,
  });

  final VoidCallback onPitTap;
  final VoidCallback onCitTap;
  final VoidCallback onAdminTap;
  final VoidCallback onLoginTap;
  final VoidCallback onSignupTap;
  final VoidCallback onBasicTaxTap;
  final VoidCallback onCompareTap;
  final VoidCallback? onOpenAppTap;
  final bool loggedIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          return Row(
            children: [
              Row(
                children: const [
                  SabiTaxFullLogo(height: SabiTaxBrandSizes.fullLandingHeader),
                ],
              ),
              const Spacer(),
              if (compact)
                IconButton(
                  onPressed: onBasicTaxTap,
                  icon: const Icon(Icons.arrow_forward),
                  tooltip: 'Open Basic Tax Calculator',
                )
              else
                Wrap(
                  spacing: 12,
                  children: [
                    TextButton(
                        onPressed: onBasicTaxTap,
                        child: const Text('Basic Tax')),
                    TextButton(
                        onPressed: onCompareTap,
                        child: const Text('Compare Regimes')),
                    TextButton(onPressed: onPitTap, child: const Text('PIT')),
                    TextButton(onPressed: onCitTap, child: const Text('CIT')),
                    TextButton(
                        onPressed: onAdminTap,
                        child: const Text('Tax Law Admin')),
                    if (loggedIn)
                      FilledButton.tonal(
                          onPressed: onOpenAppTap,
                          child: const Text('Open App'))
                    else ...[
                      OutlinedButton(
                          onPressed: onLoginTap, child: const Text('Login')),
                      FilledButton(
                          onPressed: onSignupTap, child: const Text('Sign up')),
                    ],
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.onPrimaryTap,
    required this.onSecondaryTap,
    required this.onAuthTap,
  });

  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;
  final VoidCallback onAuthTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 920;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primaryContainer,
                  Theme.of(context).colorScheme.secondaryContainer,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(28),
            child: wide
                ? Row(
                    children: [
                      Expanded(
                          child: _HeroCopy(
                              onPrimaryTap: onPrimaryTap,
                              onSecondaryTap: onSecondaryTap,
                              onAuthTap: onAuthTap)),
                      const SizedBox(width: 24),
                      const Expanded(child: _HeroHighlights()),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroCopy(
                          onPrimaryTap: onPrimaryTap,
                          onSecondaryTap: onSecondaryTap,
                          onAuthTap: onAuthTap),
                      const SizedBox(height: 20),
                      const _HeroHighlights(),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.onPrimaryTap,
    required this.onSecondaryTap,
    required this.onAuthTap,
  });

  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;
  final VoidCallback onAuthTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final contrastOutlinedStyle = OutlinedButton.styleFrom(
      foregroundColor: cs.onSurface,
      backgroundColor: cs.surface.withValues(alpha: 0.88),
      side: BorderSide(color: cs.outline.withValues(alpha: 0.55)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text('Nigeria Tax App • Old + New Tax Rules'),
        ),
        const SizedBox(height: 16),
        Text(
          'Do your taxes and filings in one place.',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'Calculate tax, run payroll, send invoices, and keep records. Admins can update tax rules anytime.',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: onPrimaryTap,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Calculate Basic Tax'),
            ),
            OutlinedButton.icon(
              style: contrastOutlinedStyle,
              onPressed: onSecondaryTap,
              icon: const Icon(Icons.compare_arrows_outlined),
              label: const Text('Compare Legacy vs NTA'),
            ),
            OutlinedButton.icon(
              style: contrastOutlinedStyle,
              onPressed: onAuthTap,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Sign up / Login'),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroHighlights extends StatelessWidget {
  const _HeroHighlights();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        _HighlightCard(
            title: 'Year-Based Rules',
            detail: 'Pick any year and get the right tax rules.'),
        SizedBox(height: 12),
        _HighlightCard(
            title: 'Editable Rates',
            detail: 'Update rates from admin. No code changes needed.'),
        SizedBox(height: 12),
        _HighlightCard(
            title: 'Admin Control',
            detail: 'Review, approve, and publish tax updates safely.'),
      ],
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 16,
      child: Row(
        children: [
          Icon(Icons.check_circle_outline,
              color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(detail),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustMetricsSection extends ConsumerWidget {
  const _TrustMetricsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(landingContentProvider).valueOrNull ?? const [];
    final metrics = content.where((e) => e.sectionKey == 'metrics').toList();
    final metricWidgets = metrics.isEmpty
        ? const [
            _MetricCard(label: 'Regimes Supported', value: '2+'),
            _MetricCard(label: 'Tax Modules', value: 'PIT • CIT • VAT • CGT'),
            _MetricCard(label: 'Rule Updates', value: 'From Admin'),
            _MetricCard(label: 'Deployment Model', value: 'Web-ready'),
          ]
        : metrics
            .map((item) => _MetricCard(
                  label: item.payload['label']?.toString() ?? '',
                  value: item.payload['value']?.toString() ?? '',
                ))
            .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: metricWidgets,
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 220),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(label),
        ],
      ),
    );
  }
}

class _ProductModulesSection extends StatelessWidget {
  const _ProductModulesSection();

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final content =
            ref.watch(landingContentProvider).valueOrNull ?? const [];
        final moduleRecords =
            content.where((e) => e.sectionKey == 'product_modules').toList();
        final sectionRecord = content
            .where((e) => e.sectionKey == 'product_modules_meta')
            .cast<LandingContentRecord?>()
            .firstOrNull;
        final items = moduleRecords.isEmpty
            ? const [
                (
                  'Tax Calculator',
                  'Simple PIT, CIT, VAT, and CGT flows.',
                  Icons.person_outline
                ),
                (
                  'Business Tax',
                  'Company tax checks and summaries.',
                  Icons.business_outlined
                ),
                (
                  'Tax Rule Admin',
                  'Edit rates, dates, and legal references.',
                  Icons.admin_panel_settings_outlined
                ),
                (
                  'Compliance',
                  'Track filing health and deadlines.',
                  Icons.monitor_heart_outlined
                ),
                (
                  'Invoicing',
                  'Create invoices and track status.',
                  Icons.receipt_long_outlined
                ),
                (
                  'Offline Ready',
                  'Keep working even with poor network.',
                  Icons.cloud_off_outlined
                ),
              ]
            : moduleRecords
                .map((item) => (
                      item.payload['title']?.toString() ?? '',
                      item.payload['detail']?.toString() ?? '',
                      _landingIconFromKey(item.payload['icon']?.toString()),
                    ))
                .where((item) => item.$1.trim().isNotEmpty)
                .toList();

        return _SectionWrapper(
          title:
              sectionRecord?.payload['title']?.toString() ?? 'Platform Modules',
          subtitle: sectionRecord?.payload['subtitle']?.toString() ??
              'Everything your team needs to run tax and finance work.',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1200
                  ? 3
                  : constraints.maxWidth > 760
                      ? 2
                      : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: items.map((item) {
                  return SizedBox(
                    width: width,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(item.$3,
                                size: 28,
                                color: Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 10),
                            Text(item.$1,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(item.$2),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        );
      },
    );
  }
}

class _WorkflowSection extends ConsumerWidget {
  const _WorkflowSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(landingContentProvider).valueOrNull ?? const [];
    final stepRecords =
        content.where((e) => e.sectionKey == 'workflow_steps').toList();
    final steps = stepRecords.isEmpty
        ? const [
            'Pick a year and tax type.',
            'Enter your numbers.',
            'Get your tax result instantly.',
            'Review a clear breakdown.',
            'Update tax rules from admin when laws change.',
          ]
        : stepRecords
            .map((item) => item.payload['text']?.toString() ?? '')
            .where((text) => text.trim().isNotEmpty)
            .toList();
    return _SectionWrapper(
      title: 'How It Works',
      subtitle: 'A simple flow you can follow daily.',
      child: Column(
        children: List.generate(steps.length, (index) {
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 0),
            leading: CircleAvatar(child: Text('${index + 1}')),
            title: Text(steps[index]),
          );
        }),
      ),
    );
  }
}

class _WhySabiTaxSection extends ConsumerWidget {
  const _WhySabiTaxSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(landingContentProvider).valueOrNull ?? const [];
    final quoteRecords =
        content.where((e) => e.sectionKey == 'quotes').toList();
    final quotes = quoteRecords.isEmpty
        ? const [
            (
              '“The legal explainability and data-driven rules are exactly what we need for cross-year audits and board reporting.”',
              'Finance Lead • Growth SME'
            ),
            (
              '“Policy updates happen centrally in admin. We do not redeploy the app when rates change anymore.”',
              'Tax Operations Manager • Advisory Firm'
            ),
          ]
        : quoteRecords
            .map((item) => (
                  item.payload['quote']?.toString() ?? '',
                  item.payload['byline']?.toString() ?? '',
                ))
            .where((q) => q.$1.trim().isNotEmpty)
            .toList();
    return _SectionWrapper(
      title: 'Why Teams Choose SabiTax',
      subtitle: 'Designed for CFOs, tax consultants, and modern finance teams.',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _QuoteCard(
              quote: quotes.first.$1,
              byline: quotes.first.$2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuoteCard(
              quote: quotes.length > 1 ? quotes[1].$1 : quotes.first.$1,
              byline: quotes.length > 1 ? quotes[1].$2 : quotes.first.$2,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote, required this.byline});
  final String quote;
  final String byline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(quote, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 10),
          Text(byline,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _PricingStyleSection extends ConsumerWidget {
  const _PricingStyleSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(landingContentProvider).valueOrNull ?? const [];
    final planRecords = content.where((e) => e.sectionKey == 'plans').toList();
    final plans = planRecords.isEmpty
        ? const [
            (
              'Starter',
              'For founders and solo consultants',
              [
                'PIT and basic CIT estimation',
                'Legacy vs NTA regime comparison',
                'Legal explanation layer'
              ],
              false
            ),
            (
              'Growth',
              'For SMEs and finance teams',
              [
                'Tax law admin controls',
                'Compliance dashboards',
                'Workflow and invoice tooling'
              ],
              true
            ),
            (
              'Enterprise',
              'For multi-entity organizations',
              [
                'Advanced audit trails',
                'Custom filing integrations',
                'Governance and approval workflows'
              ],
              false
            ),
          ]
        : planRecords.map((item) {
            final bulletsRaw = item.payload['bullets'];
            final bullets = bulletsRaw is List
                ? bulletsRaw.map((e) => e.toString()).toList()
                : <String>[];
            return (
              item.payload['tier']?.toString() ?? '',
              item.payload['headline']?.toString() ?? '',
              bullets,
              item.payload['highlighted'] == true
            );
          }).toList();
    return _SectionWrapper(
      title: 'Built To Scale With Your Team',
      subtitle: 'Start simple, then unlock advanced operational depth.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 900;
          return Flex(
            direction: compact ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PlanCard(
                  tier: plans[0].$1,
                  headline: plans[0].$2,
                  bullets: plans[0].$3,
                  highlighted: plans[0].$4,
                ),
              ),
              const SizedBox(width: 12, height: 12),
              Expanded(
                child: _PlanCard(
                  tier: plans.length > 1 ? plans[1].$1 : plans[0].$1,
                  headline: plans.length > 1 ? plans[1].$2 : plans[0].$2,
                  bullets: plans.length > 1 ? plans[1].$3 : plans[0].$3,
                  highlighted: plans.length > 1 ? plans[1].$4 : plans[0].$4,
                ),
              ),
              const SizedBox(width: 12, height: 12),
              Expanded(
                child: _PlanCard(
                  tier: plans.length > 2 ? plans[2].$1 : plans[0].$1,
                  headline: plans.length > 2 ? plans[2].$2 : plans[0].$2,
                  bullets: plans.length > 2 ? plans[2].$3 : plans[0].$3,
                  highlighted: plans.length > 2 ? plans[2].$4 : plans[0].$4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.tier,
    required this.headline,
    required this.bullets,
    this.highlighted = false,
  });

  final String tier;
  final String headline;
  final List<String> bullets;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).dividerColor;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: highlighted ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tier,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(headline),
          const SizedBox(height: 12),
          ...bullets.map((bullet) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(bullet)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _CtaSection extends ConsumerWidget {
  const _CtaSection({
    required this.onPrimaryTap,
    required this.onSecondaryTap,
  });

  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final content = ref.watch(landingContentProvider).valueOrNull ?? const [];
    final cta = content
        .where((e) => e.sectionKey == 'cta')
        .cast<LandingContentRecord?>()
        .firstOrNull;
    final title = cta?.payload['title']?.toString() ??
        'Ready to operate tax with confidence?';
    final subtitle = cta?.payload['subtitle']?.toString() ??
        'Move from manual spreadsheets to a policy-aware platform that scales with your business.';
    final primaryLabel =
        cta?.payload['primary_label']?.toString() ?? 'Open PIT Wizard';
    final secondaryLabel =
        cta?.payload['secondary_label']?.toString() ?? 'Open CIT Dashboard';
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 10, 24, 0),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .primaryContainer
            .withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                ),
                onPressed: onPrimaryTap,
                child: Text(primaryLabel),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.onSurface,
                  backgroundColor: cs.surface.withValues(alpha: 0.9),
                  side: BorderSide(color: cs.outline.withValues(alpha: 0.55)),
                ),
                onPressed: onSecondaryTap,
                child: Text(secondaryLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

IconData _landingIconFromKey(String? key) {
  switch (key) {
    case 'business':
      return Icons.business_outlined;
    case 'admin':
      return Icons.admin_panel_settings_outlined;
    case 'compliance':
      return Icons.monitor_heart_outlined;
    case 'invoicing':
      return Icons.receipt_long_outlined;
    case 'offline':
      return Icons.cloud_off_outlined;
    case 'calculator':
    default:
      return Icons.person_outline;
  }
}

class _SectionWrapper extends StatelessWidget {
  const _SectionWrapper({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
