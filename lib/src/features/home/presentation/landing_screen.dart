import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sabi_tax/src/shared/widgets/glass_container.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _TopNav(
              onPitTap: () => context.go('/pit'),
              onCitTap: () => context.go('/cit'),
              onAdminTap: () => context.go('/admin/tax-laws'),
              onLoginTap: () => context.go('/auth/login'),
            ),
          ),
          SliverToBoxAdapter(
            child: _HeroSection(
              onPrimaryTap: () => context.go('/pit'),
              onSecondaryTap: () => context.go('/admin/tax-laws'),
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

class _TopNav extends StatelessWidget {
  const _TopNav({
    required this.onPitTap,
    required this.onCitTap,
    required this.onAdminTap,
    required this.onLoginTap,
  });

  final VoidCallback onPitTap;
  final VoidCallback onCitTap;
  final VoidCallback onAdminTap;
  final VoidCallback onLoginTap;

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
                children: [
                  Icon(Icons.shield_outlined, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'SabiTax',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const Spacer(),
              if (compact)
                IconButton(
                  onPressed: onPitTap,
                  icon: const Icon(Icons.arrow_forward),
                  tooltip: 'Open PIT Wizard',
                )
              else
                Wrap(
                  spacing: 12,
                  children: [
                    TextButton(onPressed: onPitTap, child: const Text('PIT')),
                    TextButton(onPressed: onCitTap, child: const Text('CIT')),
                    TextButton(onPressed: onAdminTap, child: const Text('Tax Law Admin')),
                    FilledButton.tonal(onPressed: onLoginTap, child: const Text('Login')),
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
  });

  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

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
                      Expanded(child: _HeroCopy(onPrimaryTap: onPrimaryTap, onSecondaryTap: onSecondaryTap)),
                      const SizedBox(width: 24),
                      const Expanded(child: _HeroHighlights()),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeroCopy(onPrimaryTap: onPrimaryTap, onSecondaryTap: onSecondaryTap),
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
  });

  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text('Nigeria Tax Platform • Legacy + NTA 2025'),
        ),
        const SizedBox(height: 16),
        Text(
          'Run tax operations like a modern global finance stack.',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'Calculate PIT, CIT, VAT and CGT across multiple legal regimes, maintain audit trails, and update rules centrally from your own admin law console.',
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
              label: const Text('Start PIT Calculation'),
            ),
            OutlinedButton.icon(
              onPressed: onSecondaryTap,
              icon: const Icon(Icons.tune),
              label: const Text('Manage Tax Rules'),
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
        _HighlightCard(title: 'Law Versioning', detail: 'Switch by year or force regime for comparisons.'),
        SizedBox(height: 12),
        _HighlightCard(title: 'Data-Driven Rates', detail: 'All bands and thresholds loaded from Supabase configs.'),
        SizedBox(height: 12),
        _HighlightCard(title: 'Admin Governance', detail: 'Centrally manage rules without app redeployments.'),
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
          Icon(Icons.check_circle_outline, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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

class _TrustMetricsSection extends StatelessWidget {
  const _TrustMetricsSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: const [
          _MetricCard(label: 'Regimes Supported', value: '2+'),
          _MetricCard(label: 'Tax Modules', value: 'PIT • CIT • VAT • CGT'),
          _MetricCard(label: 'Policy Updates', value: 'Data-driven'),
          _MetricCard(label: 'Deployment Model', value: 'Web-ready'),
        ],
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
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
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
    const items = [
      ('PIT Intelligence', 'Guided wizard, bracket-level breakdown, and legal citations.', Icons.person_outline),
      ('CIT Workspace', 'Classification logic, minimum tax checks, and scenario modeling.', Icons.business_outlined),
      ('Rule Administration', 'Editable law configs with year windows and citations.', Icons.admin_panel_settings_outlined),
      ('Compliance Visibility', 'Tax health scoring and filing-readiness visibility.', Icons.monitor_heart_outlined),
      ('Invoicing & Workflows', 'Generate and request invoices with traceable audit context.', Icons.receipt_long_outlined),
      ('Offline Resilience', 'Queue-first architecture for unstable network conditions.', Icons.cloud_off_outlined),
    ];

    return _SectionWrapper(
      title: 'Platform Modules',
      subtitle: 'Built like a modern tax operations suite, not a single calculator.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 1200
              ? 3
              : constraints.maxWidth > 760
                  ? 2
                  : 1;
          final width = (constraints.maxWidth - (columns - 1) * 12) / columns;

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
                        Icon(item.$3, size: 28, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 10),
                        Text(item.$1, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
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
  }
}

class _WorkflowSection extends StatelessWidget {
  const _WorkflowSection();

  @override
  Widget build(BuildContext context) {
    const steps = [
      'Set year and regime (Auto, Legacy, or NTA 2025).',
      'Enter financial inputs for PIT/CIT.',
      'Compute tax using live Supabase law configurations.',
      'Review explanation layer: brackets, reliefs, legal citations.',
      'Adjust laws centrally from admin when regulations evolve.',
    ];
    return _SectionWrapper(
      title: 'How It Works',
      subtitle: 'A reliable policy-to-calculation workflow for Nigerian businesses.',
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

class _WhySabiTaxSection extends StatelessWidget {
  const _WhySabiTaxSection();

  @override
  Widget build(BuildContext context) {
    return _SectionWrapper(
      title: 'Why Teams Choose SabiTax',
      subtitle: 'Designed for CFOs, tax consultants, and modern finance teams.',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _QuoteCard(
              quote:
                  '“The legal explainability and data-driven rules are exactly what we need for cross-year audits and board reporting.”',
              byline: 'Finance Lead • Growth SME',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuoteCard(
              quote:
                  '“Policy updates happen centrally in admin. We do not redeploy the app when rates change anymore.”',
              byline: 'Tax Operations Manager • Advisory Firm',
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
          Text(byline, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _PricingStyleSection extends StatelessWidget {
  const _PricingStyleSection();

  @override
  Widget build(BuildContext context) {
    return _SectionWrapper(
      title: 'Built To Scale With Your Team',
      subtitle: 'Start simple, then unlock advanced operational depth.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 900;
          return Flex(
            direction: compact ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Expanded(
                child: _PlanCard(
                  tier: 'Starter',
                  headline: 'For founders and solo consultants',
                  bullets: [
                    'PIT and basic CIT estimation',
                    'Legacy vs NTA regime comparison',
                    'Legal explanation layer',
                  ],
                ),
              ),
              SizedBox(width: 12, height: 12),
              Expanded(
                child: _PlanCard(
                  tier: 'Growth',
                  headline: 'For SMEs and finance teams',
                  bullets: [
                    'Tax law admin controls',
                    'Compliance dashboards',
                    'Workflow and invoice tooling',
                  ],
                  highlighted: true,
                ),
              ),
              SizedBox(width: 12, height: 12),
              Expanded(
                child: _PlanCard(
                  tier: 'Enterprise',
                  headline: 'For multi-entity organizations',
                  bullets: [
                    'Advanced audit trails',
                    'Custom filing integrations',
                    'Governance and approval workflows',
                  ],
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
    final borderColor = highlighted ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: highlighted ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tier, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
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

class _CtaSection extends StatelessWidget {
  const _CtaSection({
    required this.onPrimaryTap,
    required this.onSecondaryTap,
  });

  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 10, 24, 0),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ready to operate tax with confidence?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Move from manual spreadsheets to a policy-aware platform that scales with your business.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(onPressed: onPrimaryTap, child: const Text('Open PIT Wizard')),
              OutlinedButton(onPressed: onSecondaryTap, child: const Text('Open CIT Dashboard')),
            ],
          ),
        ],
      ),
    );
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
          Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
