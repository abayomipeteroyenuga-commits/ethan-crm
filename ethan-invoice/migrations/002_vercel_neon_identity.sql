-- ETHAN INVOICE: Vercel + Neon identity and business foundation.
-- Additive migration: preserves the existing invoices, invoice_items and invoice_payments tables.
-- Legacy Appwrite identifiers are retained for a controlled data migration.

CREATE TABLE IF NOT EXISTS public.app_users (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  email text NOT NULL,
  name text NOT NULL DEFAULT '',
  password_hash text NOT NULL,
  email_verified_at timestamptz,
  legacy_appwrite_user_id text,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','disabled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS app_users_email_lower_uq ON public.app_users (lower(email));
CREATE UNIQUE INDEX IF NOT EXISTS app_users_legacy_appwrite_user_uq
  ON public.app_users (legacy_appwrite_user_id) WHERE legacy_appwrite_user_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.businesses (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  name text NOT NULL,
  industry text,
  phone text,
  currency text NOT NULL DEFAULT 'NGN',
  timezone text NOT NULL DEFAULT 'Africa/Lagos',
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','inactive')),
  legacy_appwrite_team_id text,
  legacy_appwrite_business_id text,
  created_by text NOT NULL REFERENCES public.app_users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS businesses_legacy_team_uq
  ON public.businesses (legacy_appwrite_team_id) WHERE legacy_appwrite_team_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.business_members (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  business_id text NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  user_id text NOT NULL REFERENCES public.app_users(id) ON DELETE CASCADE,
  role text NOT NULL DEFAULT 'owner' CHECK (role IN ('owner','admin','manager','accountant','staff','viewer')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','inactive','invited')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, user_id)
);
CREATE INDEX IF NOT EXISTS business_members_user_status_idx ON public.business_members (user_id, status);

CREATE TABLE IF NOT EXISTS public.customers (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  business_id text NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  name text NOT NULL,
  phone text,
  email text,
  address text,
  customer_type text NOT NULL DEFAULT 'individual',
  opening_balance numeric(14,2) NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','inactive')),
  legacy_appwrite_customer_id text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS customers_business_idx ON public.customers (business_id, status, name);
CREATE UNIQUE INDEX IF NOT EXISTS customers_legacy_id_uq
  ON public.customers (business_id, legacy_appwrite_customer_id) WHERE legacy_appwrite_customer_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.products (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  business_id text NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  name text NOT NULL,
  description text,
  sku text,
  selling_price numeric(14,2) NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','inactive')),
  legacy_appwrite_product_id text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS products_business_idx ON public.products (business_id, status, name);
CREATE UNIQUE INDEX IF NOT EXISTS products_legacy_id_uq
  ON public.products (business_id, legacy_appwrite_product_id) WHERE legacy_appwrite_product_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.auth_sessions (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  user_id text NOT NULL REFERENCES public.app_users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  last_seen_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS auth_sessions_user_expiry_idx ON public.auth_sessions (user_id, expires_at);

CREATE TABLE IF NOT EXISTS public.email_action_tokens (
  id text PRIMARY KEY DEFAULT gen_random_uuid()::text,
  user_id text NOT NULL REFERENCES public.app_users(id) ON DELETE CASCADE,
  token_hash text NOT NULL UNIQUE,
  purpose text NOT NULL CHECK (purpose IN ('verify_email','password_reset')),
  expires_at timestamptz NOT NULL,
  consumed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS email_action_tokens_user_purpose_idx
  ON public.email_action_tokens (user_id, purpose, expires_at);
