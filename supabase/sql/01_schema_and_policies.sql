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

create table if not exists public.payroll_runs (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  period_start date not null,
  period_end date not null,
  gross_pay numeric(15, 2) not null,
  total_tax numeric(15, 2) not null,
  net_pay numeric(15, 2) not null,
  executed_at timestamptz default now()
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  full_name text not null,
  email text,
  salary_monthly numeric(15, 2) not null default 0,
  tax_id text,
  status text not null default 'active' check (status in ('active', 'inactive')),
  created_at timestamptz default now()
);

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

create table if not exists public.tax_liabilities (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations(id),
  tax_type text not null,
  period text not null,
  amount_due numeric(15, 2) not null,
  status text default 'unpaid',
  due_date date not null
);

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
  created_at timestamptz not null default now()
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
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  created_by uuid references auth.users(id)
);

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
alter table public.document_records enable row level security;
alter table public.tax_liabilities enable row level security;
alter table public.plans enable row level security;
alter table public.billing_subscriptions enable row level security;
alter table public.payment_transactions enable row level security;
alter table public.billing_webhook_events enable row level security;
alter table public.billing_receipts enable row level security;
alter table public.billing_refunds enable row level security;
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

-- Performance indexes
create index if not exists idx_transactions_org_id on public.transactions(org_id);
create index if not exists idx_invoices_org_id on public.invoices(org_id);
create index if not exists idx_payroll_org_id on public.payroll_runs(org_id);
create index if not exists idx_employees_org_id on public.employees(org_id);
create index if not exists idx_payslips_org_id on public.payroll_payslips(org_id);
create index if not exists idx_payroll_remittances_org_id on public.payroll_remittances(org_id);
create index if not exists idx_document_records_org_id on public.document_records(org_id);
create index if not exists idx_billing_subscriptions_org_id on public.billing_subscriptions(org_id);
create index if not exists idx_payment_transactions_org_id on public.payment_transactions(org_id);
create index if not exists idx_billing_receipts_org_id on public.billing_receipts(org_id);
create index if not exists idx_billing_refunds_org_id on public.billing_refunds(org_id);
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

create index if not exists idx_transactions_date on public.transactions(date);
create index if not exists idx_invoices_issue_date on public.invoices(issue_date);
create index if not exists idx_payroll_executed_at on public.payroll_runs(executed_at);

create index if not exists idx_transactions_description
  on public.transactions using gin(to_tsvector('english', coalesce(description, '')));
create index if not exists idx_profiles_email on public.profiles(email);

create unique index if not exists ux_tax_law_configs_unique_window
  on public.tax_law_configs(regime_key, tax_type, assessment_year_start);
create index if not exists ix_tax_law_configs_lookup
  on public.tax_law_configs(tax_type, regime_key, assessment_year_start, assessment_year_end);
create index if not exists ix_tax_law_configs_status
  on public.tax_law_configs(status, is_active, published_at);
create index if not exists ix_tax_law_config_audit_time
  on public.tax_law_config_audit(changed_at desc);
