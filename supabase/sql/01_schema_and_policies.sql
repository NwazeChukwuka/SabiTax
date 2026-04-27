-- SabiTax Unified Schema + Policies
-- This file consolidates the structural SQL from migration files into one place.

-- Extensions
create extension if not exists pgsodium;
create extension if not exists btree_gist;

-- Core tables
create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  tin text unique,
  is_verified boolean default false,
  company_size text check (company_size in ('small', 'medium', 'large')),
  plan_id text,
  sub_status text default 'free_trial',
  plan_expiry_date timestamptz,
  created_at timestamptz default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id),
  org_id uuid references public.organizations(id),
  full_name text,
  email text unique,
  role text check (role in ('owner', 'admin', 'accountant', 'employee', 'agent')),
  pin_hash text,
  created_at timestamptz default now()
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  date date not null,
  description text,
  amount numeric(15, 2) not null,
  type text check (type in ('credit', 'debit')),
  category text,
  attachment_url text,
  is_synced boolean default true,
  created_at timestamptz default now()
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  customer_name text not null,
  issue_date date not null,
  due_date date,
  total_amount numeric(15, 2) not null,
  vat_amount numeric(15, 2) default 0,
  wht_amount numeric(15, 2) default 0,
  status text default 'draft',
  nrs_irn text,
  created_at timestamptz default now()
);

create table if not exists public.invoice_activity_logs (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id) on delete cascade,
  event_type text not null,
  message text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.invoice_reminder_dispatches (
  id uuid primary key default gen_random_uuid(),
  invoice_id uuid not null references public.invoices(id) on delete cascade,
  stage_key text not null,
  dispatched_on date not null,
  created_at timestamptz not null default now(),
  unique(invoice_id, stage_key, dispatched_on)
);

alter table public.invoices
  add column if not exists amount_paid numeric(15, 2) not null default 0;
alter table public.invoices
  add column if not exists balance_due numeric(15, 2);
alter table public.invoices
  add column if not exists compliance_status text not null default 'not_fiscalized';
alter table public.invoices
  add column if not exists fiscalization_error text;
alter table public.invoices
  add column if not exists line_items jsonb not null default '[]'::jsonb;
alter table public.invoices
  add column if not exists delivery_status text not null default 'not_sent';
alter table public.invoices
  add column if not exists last_activity_at timestamptz;
alter table public.invoices
  add column if not exists last_sent_at timestamptz;
alter table public.invoices
  add column if not exists approval_status text not null default 'not_required';
alter table public.invoices
  add column if not exists requires_approval boolean not null default false;
alter table public.invoices
  add column if not exists approved_by uuid;
alter table public.invoices
  add column if not exists approved_at timestamptz;
alter table public.invoices
  add column if not exists delivery_provider_message_id text;
alter table public.invoices
  add column if not exists delivery_webhook_payload jsonb;

update public.invoices
set balance_due = coalesce(total_amount, 0) - coalesce(amount_paid, 0)
where balance_due is null;

create index if not exists idx_invoice_activity_logs_invoice_id_created_at
  on public.invoice_activity_logs(invoice_id, created_at desc);
create index if not exists idx_invoice_reminder_dispatches_invoice_id_stage_date
  on public.invoice_reminder_dispatches(invoice_id, stage_key, dispatched_on);

create table if not exists public.payroll_runs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  period_start date not null,
  period_end date not null,
  gross_pay numeric(15, 2) not null,
  total_tax numeric(15, 2) not null,
  net_pay numeric(15, 2) not null,
  status text not null default 'calculated'
    check (status in ('calculated', 'approved', 'posted')),
  executed_at timestamptz default now()
);

alter table public.payroll_runs
  add column if not exists status text not null default 'calculated';

alter table public.payroll_runs
  drop constraint if exists payroll_runs_status_ck;

alter table public.payroll_runs
  add constraint payroll_runs_status_ck
  check (status in ('calculated', 'approved', 'posted'));

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  full_name text not null,
  email text,
  salary_monthly numeric(15, 2) not null default 0,
  tax_id text,
  pension_percent numeric(6, 4) not null default 0.08,
  state_code text,
  employment_type text,
  status text not null default 'active' check (status in ('active', 'inactive')),
  created_at timestamptz default now()
);

alter table public.employees
  add column if not exists pension_percent numeric(6, 4) not null default 0.08;
alter table public.employees
  add column if not exists state_code text;
alter table public.employees
  add column if not exists employment_type text;

create table if not exists public.payroll_payslips (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  payroll_run_id uuid not null references public.payroll_runs(id),
  employee_id uuid not null references public.employees(id),
  gross_pay numeric(15, 2) not null,
  paye_tax numeric(15, 2) not null default 0,
  net_pay numeric(15, 2) not null,
  created_at timestamptz default now()
);

create table if not exists public.payroll_remittances (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  payroll_run_id uuid not null references public.payroll_runs(id),
  due_date date not null,
  amount_due numeric(15, 2) not null,
  status text not null default 'pending' check (status in ('pending', 'submitted', 'paid', 'failed')),
  reference text,
  created_at timestamptz default now()
);

create table if not exists public.payroll_audit_logs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  action_type text not null,
  actor_user_id uuid references auth.users(id),
  target_entity text,
  target_id text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.document_records (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  storage_path text not null unique,
  display_name text not null,
  tags text[] not null default '{}',
  access_level text not null default 'org'
    check (access_level in ('org', 'restricted', 'owner_admin')),
  allowed_roles text[] not null default '{}',
  file_size integer,
  uploaded_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

alter table public.document_records
  add column if not exists document_status text not null default 'active';
alter table public.document_records
  add column if not exists linked_entity_type text;
alter table public.document_records
  add column if not exists linked_entity_id text;
alter table public.document_records
  add column if not exists expiry_date date;
alter table public.document_records
  add column if not exists checksum_sha256 text;
alter table public.document_records
  add column if not exists superseded_by uuid references public.document_records(id);

create table if not exists public.tax_liabilities (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  tax_type text not null,
  period text not null,
  amount_due numeric(15, 2) not null,
  status text default 'unpaid',
  due_date date not null
);

alter table public.tax_liabilities
  add column if not exists assigned_to uuid references auth.users(id);
alter table public.tax_liabilities
  add column if not exists filing_reference text;
alter table public.tax_liabilities
  add column if not exists submitted_at timestamptz;
alter table public.tax_liabilities
  add column if not exists paid_at timestamptz;
alter table public.tax_liabilities
  add column if not exists escalation_level text not null default 'normal';

create table if not exists public.filing_evidence (
  id uuid primary key default gen_random_uuid(),
  liability_id uuid not null references public.tax_liabilities(id) on delete cascade,
  org_id uuid not null references public.organizations(id),
  evidence_type text not null default 'receipt',
  file_url text,
  reference_no text,
  note text,
  uploaded_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.filing_activity_logs (
  id uuid primary key default gen_random_uuid(),
  liability_id uuid not null references public.tax_liabilities(id) on delete cascade,
  org_id uuid not null references public.organizations(id),
  event_type text not null,
  message text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.filing_reminder_dispatches (
  id uuid primary key default gen_random_uuid(),
  liability_id uuid not null references public.tax_liabilities(id) on delete cascade,
  stage_key text not null,
  dispatched_on date not null,
  created_at timestamptz not null default now(),
  unique(liability_id, stage_key, dispatched_on)
);

create table if not exists public.filing_automation_runs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  reminders_created integer not null default 0,
  escalations_changed integer not null default 0,
  triggered_by uuid references auth.users(id),
  run_mode text not null default 'manual',
  run_status text not null default 'success',
  error_message text,
  created_at timestamptz not null default now()
);

alter table public.filing_automation_runs
  add column if not exists run_status text not null default 'success';
alter table public.filing_automation_runs
  add column if not exists error_message text;

create index if not exists idx_filing_reminder_dispatches_liability_stage_day
  on public.filing_reminder_dispatches(liability_id, stage_key, dispatched_on);
create index if not exists idx_filing_automation_runs_org_created_at
  on public.filing_automation_runs(org_id, created_at desc);

create table if not exists public.team_invitations (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  email text not null,
  role text not null check (role in ('owner', 'admin', 'accountant', 'employee', 'agent')),
  token text not null unique,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'expired', 'revoked')),
  invited_by uuid references auth.users(id),
  expires_at timestamptz not null default (now() + interval '7 days'),
  created_at timestamptz not null default now()
);

create table if not exists public.plans (
  id text primary key,
  name text not null,
  price_kobo integer not null,
  features text[]
);

create table if not exists public.billing_subscriptions (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  plan_id text not null references public.plans(id),
  provider text not null check (provider in ('paystack', 'flutterwave')),
  status text not null default 'inactive'
    check (status in ('trial', 'active', 'past_due', 'inactive', 'cancelled')),
  starts_at date not null default current_date,
  ends_at date,
  created_at timestamptz not null default now()
);

create table if not exists public.payment_transactions (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  reference text not null unique,
  provider text not null check (provider in ('paystack', 'flutterwave')),
  amount_kobo integer not null,
  type text not null default 'subscription'
    check (type in ('subscription', 'addon', 'refund')),
  status text not null default 'pending'
    check (status in ('pending', 'successful', 'failed', 'refunded')),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.billing_webhook_events (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  provider text not null check (provider in ('paystack', 'flutterwave')),
  reference text not null,
  signature text,
  is_verified boolean not null default false,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.billing_receipts (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  transaction_id uuid not null references public.payment_transactions(id),
  receipt_number text not null unique,
  amount_kobo integer not null,
  issued_at timestamptz not null default now()
);

create table if not exists public.billing_refunds (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  transaction_id uuid not null references public.payment_transactions(id),
  amount_kobo integer not null,
  reason text not null,
  status text not null default 'requested'
    check (status in ('requested', 'approved', 'processed', 'rejected')),
  requested_by uuid references auth.users(id),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  review_note text,
  created_at timestamptz not null default now()
);

create table if not exists public.report_jobs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  report_type text not null default 'executive',
  period_key text not null default '30d',
  tax_type_filter text not null default 'all',
  status text not null default 'scheduled'
    check (status in ('scheduled', 'running', 'success', 'failed', 'paused')),
  delivery_channel text not null default 'email'
    check (delivery_channel in ('email', 'in_app')),
  recipients jsonb not null default '[]'::jsonb,
  cron_expression text,
  last_run_at timestamptz,
  next_run_at timestamptz,
  error_message text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.report_delivery_logs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  report_job_id uuid not null references public.report_jobs(id) on delete cascade,
  delivery_channel text not null default 'email'
    check (delivery_channel in ('email', 'in_app')),
  recipient text not null,
  status text not null default 'pending'
    check (status in ('pending', 'delivered', 'failed')),
  payload jsonb not null default '{}'::jsonb,
  error_message text,
  delivered_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default 'New chat',
  pinned boolean not null default false,
  archived boolean not null default false,
  last_message_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  role text not null check (role in ('user', 'assistant', 'system')),
  content text not null,
  model_name text,
  confidence_score numeric(5, 4),
  citations jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.ai_conversations
  add column if not exists pinned boolean not null default false;

alter table public.ai_messages
  add column if not exists confidence_score numeric(5, 4);

alter table public.ai_messages
  drop constraint if exists ai_messages_confidence_score_ck;
alter table public.ai_messages
  add constraint ai_messages_confidence_score_ck
  check (confidence_score is null or (confidence_score >= 0 and confidence_score <= 1));

create table if not exists public.ai_usage_metrics (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  user_id uuid not null references auth.users(id) on delete cascade,
  conversation_id uuid references public.ai_conversations(id) on delete set null,
  model_name text not null,
  prompt_chars integer not null default 0,
  response_chars integer not null default 0,
  estimated_tokens integer not null default 0,
  latency_ms integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.ai_governance_settings (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  retention_days_default integer not null default 30 check (retention_days_default >= 1),
  cost_cap_ngn_monthly integer not null default 10000 check (cost_cap_ngn_monthly >= 1),
  alert_threshold_percent integer not null default 80 check (alert_threshold_percent between 1 and 100),
  ai_enabled boolean not null default true,
  updated_by uuid references auth.users(id),
  updated_at timestamptz,
  created_at timestamptz not null default now(),
  unique (org_id)
);

create table if not exists public.ndpa_consents (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  subject_type text not null check (subject_type in ('customer', 'employee', 'vendor', 'partner')),
  legal_basis text not null check (legal_basis in ('consent', 'contract', 'legal_obligation', 'legitimate_interest', 'vital_interest', 'public_task')),
  purpose text not null,
  consent_given boolean not null default true,
  consented_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create table if not exists public.dpia_assessments (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  processing_activity text not null,
  risk_level text not null check (risk_level in ('low', 'medium', 'high')),
  status text not null default 'draft' check (status in ('draft', 'in_review', 'approved', 'rejected')),
  due_date date,
  controls jsonb not null default '[]'::jsonb,
  owner_user_id uuid references auth.users(id),
  escalation_level text not null default 'normal',
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create table if not exists public.retention_policies (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  data_class text not null,
  retention_days integer not null check (retention_days >= 1),
  action_on_expiry text not null check (action_on_expiry in ('archive', 'delete', 'anonymize')),
  enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (org_id, data_class)
);

create table if not exists public.compliance_audit_logs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  action_type text not null,
  target_resource text not null,
  severity text not null default 'medium' check (severity in ('low', 'medium', 'high', 'critical')),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create table if not exists public.incident_alerts (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  title text not null,
  description text,
  severity text not null check (severity in ('low', 'medium', 'high', 'critical')),
  status text not null default 'open' check (status in ('open', 'investigating', 'resolved', 'closed')),
  owner_user_id uuid references auth.users(id),
  escalation_level text not null default 'normal',
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  created_by uuid references auth.users(id)
);

create table if not exists public.compliance_exceptions (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  resource_type text not null,
  resource_id text,
  reason text not null,
  requested_by uuid references auth.users(id),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'expired')),
  approved_by uuid references auth.users(id),
  approved_at timestamptz,
  expires_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_compliance_exceptions_org_status
  on public.compliance_exceptions(org_id, status, created_at desc);

create index if not exists idx_document_records_status_linked
  on public.document_records(org_id, document_status, linked_entity_type, created_at desc);
create index if not exists idx_dpia_assessments_due_escalation
  on public.dpia_assessments(org_id, due_date, escalation_level, status);
create index if not exists idx_incident_alerts_escalation
  on public.incident_alerts(org_id, escalation_level, status, created_at desc);

create table if not exists public.account_conversion_requests (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  requested_by uuid not null references auth.users(id),
  from_role text not null,
  to_role text not null,
  reason text,
  status text not null default 'pending_review'
    check (status in ('pending_review', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references auth.users(id)
);

create table if not exists public.workflow_requests (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  workflow_type text not null
    check (workflow_type in ('filings', 'payroll', 'payments', 'settings')),
  title text not null,
  payload jsonb not null default '{}'::jsonb,
  owner_role text not null default 'accountant'
    check (owner_role in ('owner', 'admin', 'accountant', 'employee', 'agent')),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'cancelled')),
  due_at timestamptz,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  reviewed_at timestamptz,
  reviewed_by uuid references auth.users(id)
);

create table if not exists public.task_inbox (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  workflow_request_id uuid references public.workflow_requests(id),
  title text not null,
  description text,
  owner_role text not null
    check (owner_role in ('owner', 'admin', 'accountant', 'employee', 'agent')),
  priority text not null default 'medium'
    check (priority in ('low', 'medium', 'high', 'critical')),
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'completed', 'cancelled')),
  sla_due_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.bank_statement_entries (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  entry_date date not null,
  description text not null,
  amount numeric(15, 2) not null,
  type text not null check (type in ('credit', 'debit')),
  source text not null default 'manual',
  reconciled boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.reconciliation_matches (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  bank_entry_id uuid not null references public.bank_statement_entries(id),
  transaction_id uuid references public.transactions(id),
  match_status text not null default 'matched'
    check (match_status in ('matched', 'variance', 'unmatched')),
  variance_amount numeric(15, 2) not null default 0,
  variance_explanation text,
  matched_at timestamptz not null default now(),
  matched_by uuid references auth.users(id)
);

create table if not exists public.tenant_configurations (
  org_id uuid primary key references public.organizations(id),
  fiscal_year_start_month integer not null default 1 check (fiscal_year_start_month between 1 and 12),
  chart_of_accounts jsonb not null default '[]'::jsonb,
  filing_calendar jsonb not null default '[]'::jsonb,
  notification_channels jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);

create table if not exists public.import_templates (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  name text not null,
  target_entity text not null
    check (target_entity in ('transactions', 'invoices', 'employees', 'documents')),
  mapping jsonb not null default '{}'::jsonb,
  required_fields text[] not null default '{}',
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create table if not exists public.import_runs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  template_id uuid references public.import_templates(id),
  target_entity text not null,
  status text not null default 'pending'
    check (status in ('pending', 'validated', 'failed', 'completed')),
  rows_total integer not null default 0,
  rows_valid integer not null default 0,
  validation_report jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create table if not exists public.evidence_vault_rules (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  filing_type text not null,
  required_tags text[] not null default '{}',
  expiry_days integer not null default 365 check (expiry_days >= 1),
  compliance_weight integer not null default 10 check (compliance_weight between 1 and 100),
  enabled boolean not null default true,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create table if not exists public.evidence_vault_events (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  rule_id uuid references public.evidence_vault_rules(id),
  document_record_id uuid references public.document_records(id),
  event_type text not null
    check (event_type in ('required_missing', 'expiry_due', 'expired', 'fulfilled')),
  impact_score integer not null default 0,
  details text,
  created_at timestamptz not null default now()
);

-- Marketplace (agent-client network)
create table if not exists public.marketplace_agent_profiles (
  id uuid primary key default gen_random_uuid(),
  agent_user_id uuid not null unique references auth.users(id),
  agent_org_id uuid references public.organizations(id),
  display_name text not null,
  headline text not null default '',
  bio text,
  specialties text[] not null default '{}',
  service_regions text[] not null default '{}',
  hourly_rate_kobo integer not null default 0 check (hourly_rate_kobo >= 0),
  currency text not null default 'NGN',
  verification_status text not null default 'pending'
    check (verification_status in ('pending', 'in_review', 'verified', 'rejected')),
  is_active boolean not null default true,
  is_sabitax_team boolean not null default false,
  last_active_at timestamptz,
  is_public boolean not null default true,
  rating_average numeric(4,2) not null default 0,
  rating_count integer not null default 0,
  completed_engagements integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.marketplace_client_requests (
  id uuid primary key default gen_random_uuid(),
  requester_user_id uuid not null references auth.users(id),
  requester_org_id uuid references public.organizations(id),
  title text not null,
  description text not null,
  tax_type text not null default 'general',
  budget_min_kobo integer not null default 0,
  budget_max_kobo integer not null default 0,
  currency text not null default 'NGN',
  visibility text not null default 'public' check (visibility in ('public', 'private')),
  status text not null default 'open'
    check (status in ('open', 'negotiating', 'assigned', 'closed', 'cancelled')),
  requested_support_mode text not null default 'agent'
    check (requested_support_mode in ('agent', 'sabitax_team', 'either')),
  due_date date,
  assigned_agent_user_id uuid references auth.users(id),
  sabitax_team_requested boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.marketplace_request_proposals (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.marketplace_client_requests(id) on delete cascade,
  proposer_user_id uuid not null references auth.users(id),
  pitch text not null,
  fee_quote_kobo integer not null check (fee_quote_kobo >= 0),
  currency text not null default 'NGN',
  delivery_days integer not null default 7 check (delivery_days >= 1),
  status text not null default 'submitted'
    check (status in ('submitted', 'shortlisted', 'accepted', 'rejected', 'withdrawn')),
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_engagements (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.marketplace_client_requests(id),
  proposal_id uuid references public.marketplace_request_proposals(id),
  client_user_id uuid not null references auth.users(id),
  client_org_id uuid references public.organizations(id),
  agent_user_id uuid references auth.users(id),
  agent_org_id uuid references public.organizations(id),
  support_mode text not null default 'agent' check (support_mode in ('agent', 'sabitax_team')),
  sabitax_team_assigned_user_id uuid references auth.users(id),
  status text not null default 'active'
    check (status in ('active', 'paused', 'completed', 'cancelled', 'disputed')),
  total_fee_kobo integer not null default 0 check (total_fee_kobo >= 0),
  currency text not null default 'NGN',
  started_at timestamptz not null default now(),
  completed_at timestamptz
);

create table if not exists public.marketplace_conversations (
  id uuid primary key default gen_random_uuid(),
  engagement_id uuid not null references public.marketplace_engagements(id) on delete cascade,
  channel_type text not null default 'in_app'
    check (channel_type in ('in_app', 'support')),
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_conversation_participants (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.marketplace_conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id),
  role text not null default 'client' check (role in ('client', 'agent', 'sabitax_team')),
  created_at timestamptz not null default now(),
  unique (conversation_id, user_id)
);

create table if not exists public.marketplace_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.marketplace_conversations(id) on delete cascade,
  sender_user_id uuid not null references auth.users(id),
  message_type text not null default 'text' check (message_type in ('text', 'file', 'system')),
  body text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_message_attachments (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.marketplace_messages(id) on delete cascade,
  storage_path text not null,
  file_name text not null,
  mime_type text,
  size_bytes integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_files (
  id uuid primary key default gen_random_uuid(),
  engagement_id uuid not null references public.marketplace_engagements(id) on delete cascade,
  uploaded_by_user_id uuid not null references auth.users(id),
  storage_path text not null,
  file_category text not null default 'tax_document'
    check (file_category in ('kyc', 'tax_document', 'invoice', 'receipt', 'other')),
  visibility text not null default 'engagement' check (visibility in ('engagement', 'client_only', 'agent_only')),
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_payments (
  id uuid primary key default gen_random_uuid(),
  engagement_id uuid not null references public.marketplace_engagements(id) on delete cascade,
  payment_type text not null default 'milestone' check (payment_type in ('milestone', 'retainer', 'final', 'refund')),
  amount_kobo integer not null check (amount_kobo >= 0),
  currency text not null default 'NGN',
  status text not null default 'pending' check (status in ('pending', 'authorized', 'successful', 'failed', 'refunded', 'released')),
  payer_user_id uuid not null references auth.users(id),
  payee_user_id uuid not null references auth.users(id),
  provider text,
  provider_reference text,
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_disputes (
  id uuid primary key default gen_random_uuid(),
  engagement_id uuid not null references public.marketplace_engagements(id) on delete cascade,
  raised_by_user_id uuid not null references auth.users(id),
  dispute_type text not null default 'payment' check (dispute_type in ('payment', 'delivery', 'quality', 'other')),
  reason text not null,
  status text not null default 'open' check (status in ('open', 'in_review', 'resolved', 'closed')),
  resolution_note text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table if not exists public.marketplace_contact_exchanges (
  id uuid primary key default gen_random_uuid(),
  engagement_id uuid not null references public.marketplace_engagements(id) on delete cascade,
  requested_by_user_id uuid not null references auth.users(id),
  approved_by_counterparty boolean not null default false,
  approved_by_sabitax boolean not null default false,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.marketplace_managed_accounts (
  id uuid primary key default gen_random_uuid(),
  engagement_id uuid not null references public.marketplace_engagements(id) on delete cascade,
  agent_user_id uuid not null references auth.users(id),
  client_user_id uuid not null references auth.users(id),
  client_org_id uuid references public.organizations(id),
  account_name text not null,
  status text not null default 'active' check (status in ('active', 'on_hold', 'closed')),
  next_deadline date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.marketplace_agent_contact_requests (
  id uuid primary key default gen_random_uuid(),
  requester_user_id uuid not null references auth.users(id),
  requester_org_id uuid references public.organizations(id),
  target_agent_user_id uuid not null references auth.users(id),
  intro_message text not null,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'archived')),
  created_at timestamptz not null default now()
);

insert into public.plans (id, name, price_kobo, features)
values
  ('starter', 'Starter', 150000, array['invoicing', 'tax_calculator', 'documents']),
  ('growth', 'Growth', 500000, array['invoicing', 'tax_calculator', 'documents', 'payroll', 'filings']),
  ('scale', 'Scale', 1200000, array['invoicing', 'tax_calculator', 'documents', 'payroll', 'filings', 'reports', 'api_access'])
on conflict (id) do update
set
  name = excluded.name,
  price_kobo = excluded.price_kobo,
  features = excluded.features;

do $$
begin
  if not exists (select 1 from pg_type where typname = 'subscription_status') then
    create type subscription_status as enum ('free_trial', 'active', 'past_due', 'inactive');
  end if;
end
$$;

insert into storage.buckets (id, name, public)
values ('documents', 'documents', false)
on conflict (id) do nothing;

drop policy if exists "documents_bucket_read_auth" on storage.objects;
create policy "documents_bucket_read_auth"
on storage.objects
for select
to authenticated
using (bucket_id = 'documents');

drop policy if exists "documents_bucket_write_auth" on storage.objects;
create policy "documents_bucket_write_auth"
on storage.objects
for insert
to authenticated
with check (bucket_id = 'documents');

drop policy if exists "documents_bucket_update_auth" on storage.objects;
create policy "documents_bucket_update_auth"
on storage.objects
for update
to authenticated
using (bucket_id = 'documents')
with check (bucket_id = 'documents');

-- Tax law engine table
create table if not exists public.tax_law_configs (
  id bigint generated always as identity primary key,
  regime_key text not null,
  tax_type text not null check (tax_type in ('pit', 'cit', 'vat', 'cgt')),
  assessment_year_start integer not null,
  assessment_year_end integer null,
  config_json jsonb not null default '{}'::jsonb,
  legal_citations jsonb not null default '[]'::jsonb,
  status text not null default 'draft' check (status in ('draft', 'pending_review', 'published', 'archived')),
  published_at timestamptz null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint tax_law_configs_year_range_ck
    check (assessment_year_end is null or assessment_year_end >= assessment_year_start)
);

alter table public.tax_law_configs
  add column if not exists status text not null default 'draft';
alter table public.tax_law_configs
  add column if not exists published_at timestamptz null;
alter table public.tax_law_configs
  add column if not exists change_reason text null;
alter table public.tax_law_configs
  add column if not exists reviewed_by uuid null references auth.users(id);
alter table public.tax_law_configs
  add column if not exists reviewed_at timestamptz null;

alter table public.tax_law_configs
  drop constraint if exists tax_law_configs_status_ck;
alter table public.tax_law_configs
  add constraint tax_law_configs_status_ck
  check (status in ('draft', 'pending_review', 'published', 'archived'));

alter table public.tax_law_configs
  drop constraint if exists tax_law_configs_no_overlap_excl;
alter table public.tax_law_configs
  add constraint tax_law_configs_no_overlap_excl
  exclude using gist (
    regime_key with =,
    tax_type with =,
    int4range(
      assessment_year_start,
      coalesce(assessment_year_end, 2147483647),
      '[]'
    ) with &&
  )
  where (is_active = true and status in ('pending_review', 'published'));

create table if not exists public.tax_law_config_audit (
  id bigint generated always as identity primary key,
  tax_law_config_id bigint,
  action text not null check (action in ('insert', 'update', 'delete')),
  changed_by uuid,
  previous_data jsonb,
  new_data jsonb,
  reason text,
  changed_at timestamptz not null default now()
);

-- Helper functions
create or replace function public.can_access_org_data(target_org_id uuid, user_id uuid)
returns boolean
language plpgsql
security definer
as $$
begin
  return exists (
    select 1
    from public.profiles
    where profiles.id = user_id
      and profiles.org_id = target_org_id
  );
end;
$$;

create or replace function public.set_tax_law_configs_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.audit_tax_law_configs()
returns trigger
language plpgsql
security definer
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.tax_law_config_audit (
      tax_law_config_id, action, changed_by, new_data, reason
    )
    values (new.id, 'insert', auth.uid(), to_jsonb(new), new.change_reason);
    return new;
  elsif tg_op = 'UPDATE' then
    insert into public.tax_law_config_audit (
      tax_law_config_id, action, changed_by, previous_data, new_data, reason
    )
    values (new.id, 'update', auth.uid(), to_jsonb(old), to_jsonb(new), coalesce(new.change_reason, old.change_reason));
    return new;
  elsif tg_op = 'DELETE' then
    insert into public.tax_law_config_audit (
      tax_law_config_id, action, changed_by, previous_data, reason
    )
    values (old.id, 'delete', auth.uid(), to_jsonb(old), old.change_reason);
    return old;
  end if;
  return null;
end;
$$;

create or replace function public.accept_team_invitation(invite_token text)
returns jsonb
language plpgsql
security definer
as $$
declare
  v_user_id uuid := auth.uid();
  v_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  v_org_id uuid;
  v_role text;
begin
  if v_user_id is null then
    raise exception 'Unauthenticated request';
  end if;

  if invite_token is null or invite_token = '' then
    raise exception 'Invitation token is required';
  end if;

  select org_id, role
  into v_org_id, v_role
  from public.team_invitations
  where token = invite_token
    and status = 'pending'
    and expires_at > now()
    and lower(email) = v_email
  limit 1;

  if v_org_id is null then
    raise exception 'Invitation not found or expired';
  end if;

  update public.profiles
  set org_id = v_org_id,
      role = v_role
  where id = v_user_id;

  update public.team_invitations
  set status = 'accepted'
  where token = invite_token;

  return jsonb_build_object(
    'ok', true,
    'org_id', v_org_id,
    'role', v_role
  );
end;
$$;

grant execute on function public.accept_team_invitation(text) to authenticated;

create or replace function public.log_compliance_audit(
  p_org_id uuid,
  p_action_type text,
  p_target_resource text,
  p_severity text,
  p_metadata jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
as $$
begin
  insert into public.compliance_audit_logs (
    org_id, action_type, target_resource, severity, metadata, created_by
  )
  values (
    p_org_id, p_action_type, p_target_resource, p_severity, coalesce(p_metadata, '{}'::jsonb), auth.uid()
  );
end;
$$;

grant execute on function public.log_compliance_audit(uuid, text, text, text, jsonb) to authenticated;

drop trigger if exists trg_tax_law_configs_updated_at on public.tax_law_configs;
create trigger trg_tax_law_configs_updated_at
before update on public.tax_law_configs
for each row execute function public.set_tax_law_configs_updated_at();

drop trigger if exists trg_tax_law_configs_audit on public.tax_law_configs;
create trigger trg_tax_law_configs_audit
after insert or update or delete on public.tax_law_configs
for each row execute function public.audit_tax_law_configs();

-- Enable RLS
alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.transactions enable row level security;
alter table public.invoices enable row level security;
alter table public.payroll_runs enable row level security;
alter table public.employees enable row level security;
alter table public.payroll_payslips enable row level security;
alter table public.payroll_remittances enable row level security;
alter table public.payroll_audit_logs enable row level security;
alter table public.document_records enable row level security;
alter table public.tax_liabilities enable row level security;
alter table public.plans enable row level security;
alter table public.billing_subscriptions enable row level security;
alter table public.payment_transactions enable row level security;
alter table public.billing_webhook_events enable row level security;
alter table public.billing_receipts enable row level security;
alter table public.billing_refunds enable row level security;
alter table public.report_jobs enable row level security;
alter table public.report_delivery_logs enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.ai_messages enable row level security;
alter table public.ai_usage_metrics enable row level security;
alter table public.ai_governance_settings enable row level security;
alter table public.ndpa_consents enable row level security;
alter table public.dpia_assessments enable row level security;
alter table public.retention_policies enable row level security;
alter table public.compliance_audit_logs enable row level security;
alter table public.incident_alerts enable row level security;
alter table public.account_conversion_requests enable row level security;
alter table public.workflow_requests enable row level security;
alter table public.task_inbox enable row level security;
alter table public.bank_statement_entries enable row level security;
alter table public.reconciliation_matches enable row level security;
alter table public.tenant_configurations enable row level security;
alter table public.import_templates enable row level security;
alter table public.import_runs enable row level security;
alter table public.evidence_vault_rules enable row level security;
alter table public.evidence_vault_events enable row level security;
alter table public.team_invitations enable row level security;
alter table public.tax_law_configs enable row level security;
alter table public.tax_law_config_audit enable row level security;
alter table public.marketplace_agent_profiles enable row level security;
alter table public.marketplace_client_requests enable row level security;
alter table public.marketplace_request_proposals enable row level security;
alter table public.marketplace_engagements enable row level security;
alter table public.marketplace_conversations enable row level security;
alter table public.marketplace_conversation_participants enable row level security;
alter table public.marketplace_messages enable row level security;
alter table public.marketplace_message_attachments enable row level security;
alter table public.marketplace_files enable row level security;
alter table public.marketplace_payments enable row level security;
alter table public.marketplace_disputes enable row level security;
alter table public.marketplace_contact_exchanges enable row level security;
alter table public.marketplace_managed_accounts enable row level security;
alter table public.marketplace_agent_contact_requests enable row level security;

-- RLS policies
drop policy if exists "Org members can read their organization" on public.organizations;
create policy "Org members can read their organization"
on public.organizations
for select
using (public.can_access_org_data(id, auth.uid()));

drop policy if exists "Org owners can update their organization" on public.organizations;
create policy "Org owners can update their organization"
on public.organizations
for update
using (
  exists (
    select 1 from public.profiles
    where profiles.id = auth.uid()
      and profiles.org_id = organizations.id
      and profiles.role = 'owner'
  )
);

drop policy if exists "Users can view profiles in their organization" on public.profiles;
create policy "Users can view profiles in their organization"
on public.profiles
for select
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Users can update their own profile" on public.profiles;
create policy "Users can update their own profile"
on public.profiles
for update
using (id = auth.uid());

drop policy if exists "Isolated access by org_id" on public.transactions;
create policy "Isolated access by org_id"
on public.transactions
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.invoices;
create policy "Isolated access by org_id"
on public.invoices
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.payroll_runs;
create policy "Isolated access by org_id"
on public.payroll_runs
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.employees;
create policy "Isolated access by org_id"
on public.employees
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.payroll_payslips;
create policy "Isolated access by org_id"
on public.payroll_payslips
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.payroll_remittances;
create policy "Isolated access by org_id"
on public.payroll_remittances
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.payroll_audit_logs;
create policy "Isolated access by org_id"
on public.payroll_audit_logs
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.tax_liabilities;
create policy "Isolated access by org_id"
on public.tax_liabilities
for all
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "plans_read_all_auth" on public.plans;
create policy "plans_read_all_auth"
on public.plans
for select
to authenticated
using (true);

drop policy if exists "Isolated access by org_id" on public.billing_subscriptions;
create policy "Isolated access by org_id"
on public.billing_subscriptions
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.payment_transactions;
create policy "Isolated access by org_id"
on public.payment_transactions
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.billing_webhook_events;
create policy "Isolated access by org_id"
on public.billing_webhook_events
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.billing_receipts;
create policy "Isolated access by org_id"
on public.billing_receipts
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.billing_refunds;
create policy "Isolated access by org_id"
on public.billing_refunds
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.report_jobs;
create policy "Isolated access by org_id"
on public.report_jobs
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.report_delivery_logs;
create policy "Isolated access by org_id"
on public.report_delivery_logs
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "ai_conversations_access" on public.ai_conversations;
create policy "ai_conversations_access"
on public.ai_conversations
for all
to authenticated
using (
  public.can_access_org_data(org_id, auth.uid())
  and auth.uid() = user_id
)
with check (
  public.can_access_org_data(org_id, auth.uid())
  and auth.uid() = user_id
);

drop policy if exists "ai_messages_access" on public.ai_messages;
create policy "ai_messages_access"
on public.ai_messages
for all
to authenticated
using (
  public.can_access_org_data(org_id, auth.uid())
  and exists (
    select 1
    from public.ai_conversations c
    where c.id = ai_messages.conversation_id
      and c.user_id = auth.uid()
  )
)
with check (
  public.can_access_org_data(org_id, auth.uid())
  and exists (
    select 1
    from public.ai_conversations c
    where c.id = ai_messages.conversation_id
      and c.user_id = auth.uid()
  )
);

drop policy if exists "ai_usage_metrics_access" on public.ai_usage_metrics;
create policy "ai_usage_metrics_access"
on public.ai_usage_metrics
for all
to authenticated
using (
  public.can_access_org_data(org_id, auth.uid())
  and auth.uid() = user_id
)
with check (
  public.can_access_org_data(org_id, auth.uid())
  and auth.uid() = user_id
);

drop policy if exists "ai_governance_settings_access" on public.ai_governance_settings;
create policy "ai_governance_settings_access"
on public.ai_governance_settings
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.ndpa_consents;
create policy "Isolated access by org_id"
on public.ndpa_consents
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.dpia_assessments;
create policy "Isolated access by org_id"
on public.dpia_assessments
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.retention_policies;
create policy "Isolated access by org_id"
on public.retention_policies
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "compliance_audit_read_org" on public.compliance_audit_logs;
create policy "compliance_audit_read_org"
on public.compliance_audit_logs
for select
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "compliance_audit_insert_org" on public.compliance_audit_logs;
create policy "compliance_audit_insert_org"
on public.compliance_audit_logs
for insert
to authenticated
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "compliance_audit_no_update" on public.compliance_audit_logs;
create policy "compliance_audit_no_update"
on public.compliance_audit_logs
for update
to authenticated
using (false);

drop policy if exists "compliance_audit_no_delete" on public.compliance_audit_logs;
create policy "compliance_audit_no_delete"
on public.compliance_audit_logs
for delete
to authenticated
using (false);

drop policy if exists "Isolated access by org_id" on public.incident_alerts;
create policy "Isolated access by org_id"
on public.incident_alerts
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.account_conversion_requests;
create policy "Isolated access by org_id"
on public.account_conversion_requests
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.workflow_requests;
create policy "Isolated access by org_id"
on public.workflow_requests
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "task_inbox_role_access" on public.task_inbox;
create policy "task_inbox_role_access"
on public.task_inbox
for all
to authenticated
using (
  public.can_access_org_data(org_id, auth.uid())
  and exists (
    select 1 from public.profiles
    where profiles.id = auth.uid()
      and profiles.org_id = task_inbox.org_id
      and (
        profiles.role = task_inbox.owner_role
        or profiles.role in ('owner', 'admin')
      )
  )
)
with check (
  public.can_access_org_data(org_id, auth.uid())
);

drop policy if exists "Isolated access by org_id" on public.bank_statement_entries;
create policy "Isolated access by org_id"
on public.bank_statement_entries
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.reconciliation_matches;
create policy "Isolated access by org_id"
on public.reconciliation_matches
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.tenant_configurations;
create policy "Isolated access by org_id"
on public.tenant_configurations
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.import_templates;
create policy "Isolated access by org_id"
on public.import_templates
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.import_runs;
create policy "Isolated access by org_id"
on public.import_runs
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.evidence_vault_rules;
create policy "Isolated access by org_id"
on public.evidence_vault_rules
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "Isolated access by org_id" on public.evidence_vault_events;
create policy "Isolated access by org_id"
on public.evidence_vault_events
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (public.can_access_org_data(org_id, auth.uid()));

drop policy if exists "document_records_read_access" on public.document_records;
create policy "document_records_read_access"
on public.document_records
for select
to authenticated
using (
  public.can_access_org_data(org_id, auth.uid())
  and (
    access_level = 'org'
    or (
      access_level = 'owner_admin'
      and exists (
        select 1
        from public.profiles
        where profiles.id = auth.uid()
          and profiles.org_id = document_records.org_id
          and profiles.role in ('owner', 'admin')
      )
    )
    or (
      access_level = 'restricted'
      and exists (
        select 1
        from public.profiles
        where profiles.id = auth.uid()
          and profiles.org_id = document_records.org_id
          and (
            profiles.role = any(document_records.allowed_roles)
            or profiles.role in ('owner', 'admin')
          )
      )
    )
  )
);

drop policy if exists "document_records_write_access" on public.document_records;
create policy "document_records_write_access"
on public.document_records
for all
to authenticated
using (
  public.can_access_org_data(org_id, auth.uid())
)
with check (
  public.can_access_org_data(org_id, auth.uid())
  and exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.org_id = document_records.org_id
      and profiles.role in ('owner', 'admin', 'accountant')
  )
);

drop policy if exists "team_invitations_org_access" on public.team_invitations;
create policy "team_invitations_org_access"
on public.team_invitations
for all
to authenticated
using (public.can_access_org_data(org_id, auth.uid()))
with check (
  public.can_access_org_data(org_id, auth.uid())
  and exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.org_id = team_invitations.org_id
      and profiles.role in ('owner', 'admin')
  )
);

drop policy if exists "tax_law_configs_read_auth" on public.tax_law_configs;
create policy "tax_law_configs_read_auth"
on public.tax_law_configs
for select
to authenticated
using (true);

drop policy if exists "tax_law_configs_read_public_published" on public.tax_law_configs;
create policy "tax_law_configs_read_public_published"
on public.tax_law_configs
for select
to anon
using (
  is_active = true
  and status = 'published'
);

drop policy if exists "tax_law_configs_write_auth" on public.tax_law_configs;
create policy "tax_law_configs_write_auth"
on public.tax_law_configs
for all
to authenticated
using (
  exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.role in ('owner', 'admin')
  )
)
with check (
  exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.role in ('owner', 'admin')
  )
);

drop policy if exists "tax_law_config_audit_read_admin" on public.tax_law_config_audit;
create policy "tax_law_config_audit_read_admin"
on public.tax_law_config_audit
for select
to authenticated
using (
  exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.role in ('owner', 'admin')
  )
);

-- Marketplace RLS
drop policy if exists "marketplace_agent_profiles_select" on public.marketplace_agent_profiles;
create policy "marketplace_agent_profiles_select"
on public.marketplace_agent_profiles
for select
to authenticated
using (is_public = true or agent_user_id = auth.uid());

drop policy if exists "marketplace_agent_profiles_write" on public.marketplace_agent_profiles;
create policy "marketplace_agent_profiles_write"
on public.marketplace_agent_profiles
for all
to authenticated
using (agent_user_id = auth.uid())
with check (agent_user_id = auth.uid());

drop policy if exists "marketplace_client_requests_select" on public.marketplace_client_requests;
create policy "marketplace_client_requests_select"
on public.marketplace_client_requests
for select
to authenticated
using (
  visibility = 'public'
  or requester_user_id = auth.uid()
  or assigned_agent_user_id = auth.uid()
);

drop policy if exists "marketplace_client_requests_insert" on public.marketplace_client_requests;
create policy "marketplace_client_requests_insert"
on public.marketplace_client_requests
for insert
to authenticated
with check (requester_user_id = auth.uid());

drop policy if exists "marketplace_client_requests_update" on public.marketplace_client_requests;
create policy "marketplace_client_requests_update"
on public.marketplace_client_requests
for update
to authenticated
using (
  requester_user_id = auth.uid()
  or assigned_agent_user_id = auth.uid()
)
with check (
  requester_user_id = auth.uid()
  or assigned_agent_user_id = auth.uid()
);

drop policy if exists "marketplace_request_proposals_select" on public.marketplace_request_proposals;
create policy "marketplace_request_proposals_select"
on public.marketplace_request_proposals
for select
to authenticated
using (
  proposer_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_client_requests r
    where r.id = marketplace_request_proposals.request_id
      and (r.requester_user_id = auth.uid() or r.assigned_agent_user_id = auth.uid())
  )
);

drop policy if exists "marketplace_request_proposals_insert" on public.marketplace_request_proposals;
create policy "marketplace_request_proposals_insert"
on public.marketplace_request_proposals
for insert
to authenticated
with check (proposer_user_id = auth.uid());

drop policy if exists "marketplace_engagements_select" on public.marketplace_engagements;
create policy "marketplace_engagements_select"
on public.marketplace_engagements
for select
to authenticated
using (
  client_user_id = auth.uid()
  or agent_user_id = auth.uid()
  or sabitax_team_assigned_user_id = auth.uid()
);

drop policy if exists "marketplace_engagements_insert" on public.marketplace_engagements;
create policy "marketplace_engagements_insert"
on public.marketplace_engagements
for insert
to authenticated
with check (
  client_user_id = auth.uid()
  or agent_user_id = auth.uid()
);

drop policy if exists "marketplace_engagements_update" on public.marketplace_engagements;
create policy "marketplace_engagements_update"
on public.marketplace_engagements
for update
to authenticated
using (
  client_user_id = auth.uid()
  or agent_user_id = auth.uid()
  or sabitax_team_assigned_user_id = auth.uid()
);

drop policy if exists "marketplace_conversations_select" on public.marketplace_conversations;
create policy "marketplace_conversations_select"
on public.marketplace_conversations
for select
to authenticated
using (
  exists (
    select 1
    from public.marketplace_conversation_participants p
    where p.conversation_id = marketplace_conversations.id
      and p.user_id = auth.uid()
  )
);

drop policy if exists "marketplace_conversations_insert" on public.marketplace_conversations;
create policy "marketplace_conversations_insert"
on public.marketplace_conversations
for insert
to authenticated
with check (
  exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_conversations.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
);

drop policy if exists "marketplace_conversation_participants_select" on public.marketplace_conversation_participants;
create policy "marketplace_conversation_participants_select"
on public.marketplace_conversation_participants
for select
to authenticated
using (user_id = auth.uid());

drop policy if exists "marketplace_conversation_participants_insert" on public.marketplace_conversation_participants;
create policy "marketplace_conversation_participants_insert"
on public.marketplace_conversation_participants
for insert
to authenticated
with check (
  exists (
    select 1
    from public.marketplace_conversations c
    join public.marketplace_engagements e on e.id = c.engagement_id
    where c.id = marketplace_conversation_participants.conversation_id
      and (
        e.client_user_id = auth.uid()
        or e.agent_user_id = auth.uid()
        or e.sabitax_team_assigned_user_id = auth.uid()
      )
  )
);

drop policy if exists "marketplace_messages_select" on public.marketplace_messages;
create policy "marketplace_messages_select"
on public.marketplace_messages
for select
to authenticated
using (
  exists (
    select 1
    from public.marketplace_conversation_participants p
    where p.conversation_id = marketplace_messages.conversation_id
      and p.user_id = auth.uid()
  )
);

drop policy if exists "marketplace_messages_insert" on public.marketplace_messages;
create policy "marketplace_messages_insert"
on public.marketplace_messages
for insert
to authenticated
with check (
  sender_user_id = auth.uid()
  and exists (
    select 1
    from public.marketplace_conversation_participants p
    where p.conversation_id = marketplace_messages.conversation_id
      and p.user_id = auth.uid()
  )
);

drop policy if exists "marketplace_message_attachments_access" on public.marketplace_message_attachments;
create policy "marketplace_message_attachments_access"
on public.marketplace_message_attachments
for all
to authenticated
using (
  exists (
    select 1
    from public.marketplace_messages m
    join public.marketplace_conversation_participants p
      on p.conversation_id = m.conversation_id
    where m.id = marketplace_message_attachments.message_id
      and p.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.marketplace_messages m
    join public.marketplace_conversation_participants p
      on p.conversation_id = m.conversation_id
    where m.id = marketplace_message_attachments.message_id
      and p.user_id = auth.uid()
  )
);

drop policy if exists "marketplace_files_access" on public.marketplace_files;
create policy "marketplace_files_access"
on public.marketplace_files
for all
to authenticated
using (
  exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_files.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
)
with check (
  exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_files.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
);

drop policy if exists "marketplace_payments_access" on public.marketplace_payments;
create policy "marketplace_payments_access"
on public.marketplace_payments
for all
to authenticated
using (
  payer_user_id = auth.uid()
  or payee_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_payments.engagement_id
      and e.sabitax_team_assigned_user_id = auth.uid()
  )
)
with check (
  payer_user_id = auth.uid()
  or payee_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_payments.engagement_id
      and e.sabitax_team_assigned_user_id = auth.uid()
  )
);

drop policy if exists "marketplace_disputes_access" on public.marketplace_disputes;
create policy "marketplace_disputes_access"
on public.marketplace_disputes
for all
to authenticated
using (
  raised_by_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_disputes.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
)
with check (
  raised_by_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_disputes.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
);

drop policy if exists "marketplace_contact_exchange_access" on public.marketplace_contact_exchanges;
create policy "marketplace_contact_exchange_access"
on public.marketplace_contact_exchanges
for all
to authenticated
using (
  requested_by_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_contact_exchanges.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
)
with check (
  requested_by_user_id = auth.uid()
  or exists (
    select 1
    from public.marketplace_engagements e
    where e.id = marketplace_contact_exchanges.engagement_id
      and (e.client_user_id = auth.uid() or e.agent_user_id = auth.uid() or e.sabitax_team_assigned_user_id = auth.uid())
  )
);

drop policy if exists "marketplace_managed_accounts_access" on public.marketplace_managed_accounts;
create policy "marketplace_managed_accounts_access"
on public.marketplace_managed_accounts
for all
to authenticated
using (
  agent_user_id = auth.uid()
  or client_user_id = auth.uid()
)
with check (
  agent_user_id = auth.uid()
  or client_user_id = auth.uid()
);

drop policy if exists "marketplace_agent_contact_requests_select" on public.marketplace_agent_contact_requests;
create policy "marketplace_agent_contact_requests_select"
on public.marketplace_agent_contact_requests
for select
to authenticated
using (
  requester_user_id = auth.uid()
  or target_agent_user_id = auth.uid()
);

drop policy if exists "marketplace_agent_contact_requests_insert" on public.marketplace_agent_contact_requests;
create policy "marketplace_agent_contact_requests_insert"
on public.marketplace_agent_contact_requests
for insert
to authenticated
with check (requester_user_id = auth.uid());

drop policy if exists "marketplace_agent_contact_requests_update" on public.marketplace_agent_contact_requests;
create policy "marketplace_agent_contact_requests_update"
on public.marketplace_agent_contact_requests
for update
to authenticated
using (target_agent_user_id = auth.uid() or requester_user_id = auth.uid());

-- Performance indexes
create index if not exists idx_transactions_org_id on public.transactions(org_id);
create index if not exists idx_invoices_org_id on public.invoices(org_id);
create index if not exists idx_payroll_org_id on public.payroll_runs(org_id);
create index if not exists idx_employees_org_id on public.employees(org_id);
create index if not exists idx_payslips_org_id on public.payroll_payslips(org_id);
create index if not exists idx_payroll_remittances_org_id on public.payroll_remittances(org_id);
create index if not exists idx_payroll_audit_logs_org_id on public.payroll_audit_logs(org_id, created_at desc);
create index if not exists idx_document_records_org_id on public.document_records(org_id);
create index if not exists idx_billing_subscriptions_org_id on public.billing_subscriptions(org_id);
create index if not exists idx_payment_transactions_org_id on public.payment_transactions(org_id);
create index if not exists idx_billing_receipts_org_id on public.billing_receipts(org_id);
create index if not exists idx_billing_refunds_org_id on public.billing_refunds(org_id);
create index if not exists idx_report_jobs_org_id on public.report_jobs(org_id, created_at desc);
create index if not exists idx_report_delivery_logs_org_id on public.report_delivery_logs(org_id, created_at desc);
create index if not exists idx_ai_conversations_org_user
  on public.ai_conversations(org_id, user_id, created_at desc);
create index if not exists idx_ai_messages_conversation
  on public.ai_messages(conversation_id, created_at asc);
create index if not exists idx_ai_usage_metrics_org_user
  on public.ai_usage_metrics(org_id, user_id, created_at desc);
create index if not exists idx_ai_governance_settings_org
  on public.ai_governance_settings(org_id);
create index if not exists idx_ndpa_consents_org_id on public.ndpa_consents(org_id);
create index if not exists idx_dpia_assessments_org_id on public.dpia_assessments(org_id);
create index if not exists idx_retention_policies_org_id on public.retention_policies(org_id);
create index if not exists idx_compliance_audit_logs_org_id on public.compliance_audit_logs(org_id);
create index if not exists idx_incident_alerts_org_id on public.incident_alerts(org_id);
create index if not exists idx_account_conversion_requests_org_id on public.account_conversion_requests(org_id);
create index if not exists idx_workflow_requests_org_id on public.workflow_requests(org_id);
create index if not exists idx_task_inbox_org_id on public.task_inbox(org_id);
create index if not exists idx_bank_statement_entries_org_id on public.bank_statement_entries(org_id);
create index if not exists idx_reconciliation_matches_org_id on public.reconciliation_matches(org_id);
create index if not exists idx_import_templates_org_id on public.import_templates(org_id);
create index if not exists idx_import_runs_org_id on public.import_runs(org_id);
create index if not exists idx_evidence_vault_rules_org_id on public.evidence_vault_rules(org_id);
create index if not exists idx_evidence_vault_events_org_id on public.evidence_vault_events(org_id);
create index if not exists idx_profiles_id on public.profiles(id);
create index if not exists idx_team_invitations_org_id on public.team_invitations(org_id);
create index if not exists idx_marketplace_agent_profiles_public
  on public.marketplace_agent_profiles(is_public, verification_status, rating_average desc);
create index if not exists idx_marketplace_client_requests_status
  on public.marketplace_client_requests(status, tax_type, created_at desc);
create index if not exists idx_marketplace_client_requests_requester
  on public.marketplace_client_requests(requester_user_id, created_at desc);
create index if not exists idx_marketplace_request_proposals_request
  on public.marketplace_request_proposals(request_id, created_at desc);
create index if not exists idx_marketplace_request_proposals_proposer
  on public.marketplace_request_proposals(proposer_user_id, created_at desc);
create index if not exists idx_marketplace_engagements_client
  on public.marketplace_engagements(client_user_id, started_at desc);
create index if not exists idx_marketplace_engagements_agent
  on public.marketplace_engagements(agent_user_id, started_at desc);
create index if not exists idx_marketplace_conversations_engagement
  on public.marketplace_conversations(engagement_id, created_at desc);
create index if not exists idx_marketplace_conversation_participants_user
  on public.marketplace_conversation_participants(user_id, conversation_id);
create index if not exists idx_marketplace_messages_conversation
  on public.marketplace_messages(conversation_id, created_at desc);
create index if not exists idx_marketplace_files_engagement
  on public.marketplace_files(engagement_id, created_at desc);
create index if not exists idx_marketplace_payments_engagement
  on public.marketplace_payments(engagement_id, created_at desc);
create index if not exists idx_marketplace_disputes_engagement
  on public.marketplace_disputes(engagement_id, created_at desc);
create index if not exists idx_marketplace_managed_accounts_agent
  on public.marketplace_managed_accounts(agent_user_id, created_at desc);
create index if not exists idx_marketplace_managed_accounts_client
  on public.marketplace_managed_accounts(client_user_id, created_at desc);
create index if not exists idx_marketplace_agent_contact_requests_target
  on public.marketplace_agent_contact_requests(target_agent_user_id, created_at desc);
create index if not exists idx_marketplace_agent_contact_requests_requester
  on public.marketplace_agent_contact_requests(requester_user_id, created_at desc);

-- Marketplace trust and safety
create table if not exists public.marketplace_abuse_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_user_id uuid not null references auth.users(id) on delete cascade,
  target_user_id uuid references auth.users(id) on delete set null,
  target_request_id uuid references public.marketplace_client_requests(id) on delete set null,
  target_message_id uuid references public.marketplace_messages(id) on delete set null,
  reason text not null,
  status text not null default 'open',
  resolution_note text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

create table if not exists public.marketplace_user_trust_flags (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  trust_status text not null default 'standard',
  kyc_level text not null default 'none',
  is_blocked boolean not null default false,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id)
);

alter table public.marketplace_abuse_reports enable row level security;
alter table public.marketplace_user_trust_flags enable row level security;

drop policy if exists "marketplace_abuse_reports_access" on public.marketplace_abuse_reports;
create policy "marketplace_abuse_reports_access"
on public.marketplace_abuse_reports
for all
using (
  auth.uid() = reporter_user_id
  or auth.uid() = target_user_id
  or exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
)
with check (
  auth.uid() = reporter_user_id
  or exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
);

drop policy if exists "marketplace_user_trust_flags_select" on public.marketplace_user_trust_flags;
create policy "marketplace_user_trust_flags_select"
on public.marketplace_user_trust_flags
for select
using (
  auth.uid() = user_id
  or exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
);

drop policy if exists "marketplace_user_trust_flags_insert_self" on public.marketplace_user_trust_flags;
create policy "marketplace_user_trust_flags_insert_self"
on public.marketplace_user_trust_flags
for insert
with check (auth.uid() = user_id);

drop policy if exists "marketplace_user_trust_flags_update_team" on public.marketplace_user_trust_flags;
create policy "marketplace_user_trust_flags_update_team"
on public.marketplace_user_trust_flags
for update
using (
  auth.uid() = user_id
  or exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
)
with check (
  auth.uid() = user_id
  or exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
);

create index if not exists idx_marketplace_abuse_reports_reporter
  on public.marketplace_abuse_reports(reporter_user_id, created_at desc);
create index if not exists idx_marketplace_user_trust_flags_user
  on public.marketplace_user_trust_flags(user_id);

create table if not exists public.marketplace_idempotency_keys (
  id uuid primary key default gen_random_uuid(),
  function_name text not null,
  actor_user_id uuid not null references auth.users(id) on delete cascade,
  idempotency_key text not null,
  response_payload jsonb not null default '{}'::jsonb,
  status_code integer not null default 200,
  created_at timestamptz not null default now(),
  unique(function_name, actor_user_id, idempotency_key)
);

alter table public.marketplace_idempotency_keys enable row level security;

drop policy if exists "marketplace_idempotency_keys_self_access" on public.marketplace_idempotency_keys;
create policy "marketplace_idempotency_keys_self_access"
on public.marketplace_idempotency_keys
for all
using (auth.uid() = actor_user_id)
with check (auth.uid() = actor_user_id);

create index if not exists idx_marketplace_idempotency_lookup
  on public.marketplace_idempotency_keys(function_name, actor_user_id, idempotency_key);

create table if not exists public.marketplace_moderation_audit_logs (
  id uuid primary key default gen_random_uuid(),
  action_type text not null,
  actor_user_id uuid not null references auth.users(id) on delete cascade,
  target_user_id uuid references auth.users(id) on delete set null,
  target_report_id uuid references public.marketplace_abuse_reports(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.marketplace_moderation_audit_logs enable row level security;

drop policy if exists "marketplace_moderation_audit_team_access" on public.marketplace_moderation_audit_logs;
create policy "marketplace_moderation_audit_team_access"
on public.marketplace_moderation_audit_logs
for all
using (
  exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
)
with check (
  exists (
    select 1 from public.marketplace_agent_profiles ap
    where ap.agent_user_id = auth.uid()
      and ap.is_sabitax_team = true
  )
);

create index if not exists idx_marketplace_moderation_audit_created
  on public.marketplace_moderation_audit_logs(created_at desc);

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'marketplace_messages'
  ) then
    execute 'alter publication supabase_realtime add table public.marketplace_messages';
  end if;
end
$$;

create index if not exists idx_transactions_date on public.transactions(date);
create index if not exists idx_invoices_issue_date on public.invoices(issue_date);
create index if not exists idx_payroll_executed_at on public.payroll_runs(executed_at);

create index if not exists idx_transactions_description
  on public.transactions using gin(to_tsvector('english', coalesce(description, '')));
create index if not exists idx_profiles_email on public.profiles(email);

create table if not exists public.landing_content_blocks (
  id uuid primary key default gen_random_uuid(),
  section_key text not null,
  item_order integer not null default 0,
  payload jsonb not null default '{}'::jsonb,
  enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  unique(section_key, item_order)
);

alter table public.landing_content_blocks enable row level security;

drop policy if exists "landing_content_blocks_public_read" on public.landing_content_blocks;
create policy "landing_content_blocks_public_read"
on public.landing_content_blocks
for select
using (enabled = true);

drop policy if exists "landing_content_blocks_admin_write" on public.landing_content_blocks;
create policy "landing_content_blocks_admin_write"
on public.landing_content_blocks
for all
using (
  exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.role in ('owner', 'admin')
  )
)
with check (
  exists (
    select 1
    from public.profiles
    where profiles.id = auth.uid()
      and profiles.role in ('owner', 'admin')
  )
);

create index if not exists idx_landing_content_blocks_section_order
  on public.landing_content_blocks(section_key, item_order);

insert into public.landing_content_blocks (section_key, item_order, payload, enabled)
values
  ('metrics', 1, '{"label":"Regimes Supported","value":"2+"}'::jsonb, true),
  ('metrics', 2, '{"label":"Tax Modules","value":"PIT • CIT • VAT • CGT"}'::jsonb, true),
  ('metrics', 3, '{"label":"Rule Updates","value":"From Admin"}'::jsonb, true),
  ('metrics', 4, '{"label":"Deployment Model","value":"Web-ready"}'::jsonb, true),
  ('workflow_steps', 1, '{"text":"Pick a year and tax type."}'::jsonb, true),
  ('workflow_steps', 2, '{"text":"Enter your numbers."}'::jsonb, true),
  ('workflow_steps', 3, '{"text":"Get your tax result instantly."}'::jsonb, true),
  ('workflow_steps', 4, '{"text":"Review a clear breakdown."}'::jsonb, true),
  ('workflow_steps', 5, '{"text":"Update tax rules from admin when laws change."}'::jsonb, true),
  ('quotes', 1, '{"quote":"The legal explainability and data-driven rules are exactly what we need for cross-year audits and board reporting.","byline":"Finance Lead • Growth SME"}'::jsonb, true),
  ('quotes', 2, '{"quote":"Policy updates happen centrally in admin. We do not redeploy the app when rates change anymore.","byline":"Tax Operations Manager • Advisory Firm"}'::jsonb, true),
  ('plans', 1, '{"tier":"Starter","headline":"For founders and solo consultants","bullets":["PIT and basic CIT estimation","Legacy vs NTA regime comparison","Legal explanation layer"],"highlighted":false}'::jsonb, true),
  ('plans', 2, '{"tier":"Growth","headline":"For SMEs and finance teams","bullets":["Tax law admin controls","Compliance dashboards","Workflow and invoice tooling"],"highlighted":true}'::jsonb, true),
  ('plans', 3, '{"tier":"Enterprise","headline":"For multi-entity organizations","bullets":["Advanced audit trails","Custom filing integrations","Governance and approval workflows"],"highlighted":false}'::jsonb, true),
  ('product_modules_meta', 1, '{"title":"Platform Modules","subtitle":"Everything your team needs to run tax and finance work."}'::jsonb, true),
  ('product_modules', 1, '{"title":"Tax Calculator","detail":"Simple PIT, CIT, VAT, and CGT flows.","icon":"calculator"}'::jsonb, true),
  ('product_modules', 2, '{"title":"Business Tax","detail":"Company tax checks and summaries.","icon":"business"}'::jsonb, true),
  ('product_modules', 3, '{"title":"Tax Rule Admin","detail":"Edit rates, dates, and legal references.","icon":"admin"}'::jsonb, true),
  ('product_modules', 4, '{"title":"Compliance","detail":"Track filing health and deadlines.","icon":"compliance"}'::jsonb, true),
  ('product_modules', 5, '{"title":"Invoicing","detail":"Create invoices and track status.","icon":"invoicing"}'::jsonb, true),
  ('product_modules', 6, '{"title":"Offline Ready","detail":"Keep working even with poor network.","icon":"offline"}'::jsonb, true),
  ('cta', 1, '{"title":"Ready to operate tax with confidence?","subtitle":"Move from manual spreadsheets to a policy-aware platform that scales with your business.","primary_label":"Open PIT Wizard","secondary_label":"Open CIT Dashboard"}'::jsonb, true)
on conflict do nothing;

create unique index if not exists ux_tax_law_configs_unique_window
  on public.tax_law_configs(regime_key, tax_type, assessment_year_start);
create index if not exists ix_tax_law_configs_lookup
  on public.tax_law_configs(tax_type, regime_key, assessment_year_start, assessment_year_end);
create index if not exists ix_tax_law_configs_status
  on public.tax_law_configs(status, is_active, published_at);
create index if not exists ix_tax_law_config_audit_time
  on public.tax_law_config_audit(changed_at desc);
