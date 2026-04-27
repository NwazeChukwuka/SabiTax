-- SabiTax Unified Seed Data
-- Execute after 01_schema_and_policies.sql

insert into public.plans (id, name, price_kobo, features)
values
  ('free', 'Individual', 0, '{PIT Calculator, CGT Calculator, 1 Bank Connection}'),
  ('sme', 'SME Business', 1500000, '{All Individual features, Payroll, Invoicing, VAT, WHT, CIT Engine, 5 Bank Connections}'),
  ('agent', 'Tax Agent', 5000000, '{All SME features, Agent Dashboard, Unlimited Clients}')
on conflict (id) do update
set
  name = excluded.name,
  price_kobo = excluded.price_kobo,
  features = excluded.features;

insert into public.tax_law_configs (
  regime_key,
  tax_type,
  assessment_year_start,
  assessment_year_end,
  config_json,
  legal_citations,
  status,
  published_at,
  change_reason
)
values
  (
    'legacy',
    'pit',
    1900,
    2025,
    '{
      "bands": [
        {"limit": 300000, "rate": 0.07, "label": "First ₦300,000 @ 7%"},
        {"limit": 300000, "rate": 0.11, "label": "Next ₦300,000 @ 11%"},
        {"limit": 500000, "rate": 0.15, "label": "Next ₦500,000 @ 15%"},
        {"limit": 500000, "rate": 0.19, "label": "Next ₦500,000 @ 19%"},
        {"limit": 1600000, "rate": 0.21, "label": "Next ₦1,600,000 @ 21%"},
        {"limit": null, "rate": 0.24, "label": "Above ₦3,200,000 @ 24%"}
      ],
      "reliefs": {
        "cra_percent": 0.20,
        "cra_additional_percent": 0.01,
        "cra_fixed_floor": 200000
      },
      "minimum_tax_rate": 0.01
    }'::jsonb,
    '[
      "Personal Income Tax Act (legacy)",
      "Finance Act 2020 CRA basis update"
    ]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'nta_2025',
    'pit',
    2026,
    null,
    '{
      "bands": [
        {"limit": 800000, "rate": 0.00, "label": "First ₦800,000 @ 0%"},
        {"limit": 2200000, "rate": 0.15, "label": "Next ₦2,200,000 @ 15%"},
        {"limit": 9000000, "rate": 0.18, "label": "Next ₦9,000,000 @ 18%"},
        {"limit": 13000000, "rate": 0.21, "label": "Next ₦13,000,000 @ 21%"},
        {"limit": 25000000, "rate": 0.23, "label": "Next ₦25,000,000 @ 23%"},
        {"limit": null, "rate": 0.25, "label": "Above threshold @ 25%"}
      ],
      "reliefs": {
        "rent_relief_percent": 0.20,
        "rent_relief_cap": 500000
      },
      "minimum_tax_rate": 0.00
    }'::jsonb,
    '[
      "Nigeria Tax Act 2025 - PIT schedule",
      "Nigeria Tax Act 2025 - rent relief provisions"
    ]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'legacy',
    'cit',
    1900,
    2025,
    '{
      "small_company_turnover_max": 25000000,
      "medium_company_turnover_max": 100000000,
      "rates": {
        "small": 0.0,
        "medium": 0.20,
        "large": 0.30
      },
      "minimum_tax_rate": 0.005
    }'::jsonb,
    '[
      "Companies Income Tax Act - legacy tier rates",
      "Legacy minimum tax rules"
    ]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'nta_2025',
    'cit',
    2026,
    null,
    '{
      "small_company_turnover_max": 50000000,
      "rate_standard": 0.30,
      "development_levy_rate": 0.04,
      "minimum_tax_rate": 0.00,
      "minimum_etr_rate": 0.15,
      "minimum_etr_turnover_threshold": 20000000000
    }'::jsonb,
    '[
      "Nigeria Tax Act 2025 - CIT and small company threshold",
      "Nigeria Tax Act 2025 - development levy and minimum ETR"
    ]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'legacy',
    'vat',
    1900,
    2025,
    '{
      "standard_rate": 0.075,
      "invoice_controls": {
        "approval_threshold_amount": 5000000
      }
    }'::jsonb,
    '["Value Added Tax Act (legacy framework)"]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'nta_2025',
    'vat',
    2026,
    null,
    '{
      "standard_rate": 0.075,
      "fiscalization_required": true,
      "invoice_controls": {
        "approval_threshold_amount": 5000000
      }
    }'::jsonb,
    '["Nigeria Tax Act 2025 - VAT reforms and fiscalization"]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'legacy',
    'cgt',
    1900,
    2025,
    '{"rate": 0.10}'::jsonb,
    '["Capital Gains Tax Act (legacy framework)"]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  ),
  (
    'nta_2025',
    'cgt',
    2026,
    null,
    '{"individual_linked_to_pit": true, "corporate_linked_to_cit": true}'::jsonb,
    '["Nigeria Tax Act 2025 - CGT harmonization model"]'::jsonb,
    'published',
    now(),
    'Initial legal baseline seed'
  )
on conflict (regime_key, tax_type, assessment_year_start) do update
set
  assessment_year_end = excluded.assessment_year_end,
  config_json = excluded.config_json,
  legal_citations = excluded.legal_citations,
  status = excluded.status,
  published_at = excluded.published_at,
  change_reason = excluded.change_reason,
  is_active = true;
