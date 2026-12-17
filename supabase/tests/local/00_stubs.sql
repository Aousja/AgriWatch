create extension if not exists pgcrypto;
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth;
create table auth.users (id uuid primary key default gen_random_uuid(), email text);
create function auth.jwt() returns jsonb language sql stable as $$ select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
create function auth.uid() returns uuid language sql stable as $$ select nullif(auth.jwt() ->> 'sub', '')::uuid $$;
grant usage on schema auth to anon, authenticated, service_role;
grant execute on all functions in schema auth to anon, authenticated, service_role;
grant usage on schema public to anon, authenticated, service_role;
-- web tables (from AgriWatch_web/supabase/*.sql)
create table public.farmer_fields (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  field_name text not null, crop text not null,
  area_acres numeric(10,2) not null check (area_acres > 0),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
alter table public.farmer_fields enable row level security;
create policy "Farmers can view own fields" on public.farmer_fields for select using (auth.uid() = user_id);
create policy "Farmers can insert own fields" on public.farmer_fields for insert with check (auth.uid() = user_id);
grant select, insert, update, delete on public.farmer_fields to authenticated;
create table public.website_signup_requests (user_id uuid not null, role text not null, status text, email text,
  full_name text, district text, phone text, documents jsonb, submitted_at timestamptz default now(), city text,
  primary key (user_id, role));
create table public.complaints (id uuid primary key default gen_random_uuid(), user_id uuid, firebase_uid text, body text);
alter table public.complaints enable row level security;
grant select on public.complaints to authenticated;
-- app tables (from AgriWatch-main/supabase/migrations/2026100*/202612*)
create table public.mobile_firebase_profiles (firebase_uid text primary key, name text, phone_number text, email text,
  photo_url text, role text not null default 'citizen', district text, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.farm_fields (owner_uid text not null, id text not null, name text not null, crop text not null,
  area_acres double precision not null, primary key(owner_uid,id));
