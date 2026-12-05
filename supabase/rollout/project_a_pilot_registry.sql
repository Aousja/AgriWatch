-- Initially empty. Enrollment is a separate approved operator action.
create table public.aw_pilot_subjects (
  issuer text not null,
  subject text not null check (length(subject) between 1 and 255),
  scope text not null check (scope in ('authority','farm','authority_admin')),
  expires_at timestamptz not null,
  enabled boolean not null default true,
  primary key (issuer, subject, scope),
  check (issuer in ('https://securetoken.google.com/agriwatch-pakistan',
                     'https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1')),
  check (isfinite(expires_at))
);
alter table public.aw_pilot_subjects enable row level security;
revoke all on public.aw_pilot_subjects from public, anon, authenticated, service_role;

create function public.aw_pilot_allowed(scope_name text) returns boolean
language sql stable security definer set search_path = pg_catalog, public as $$
  select coalesce(auth.jwt()->>'role' = 'authenticated', false) and exists (
    select 1 from public.aw_pilot_subjects p
    where p.issuer = auth.jwt()->>'iss' and p.subject = auth.jwt()->>'sub'
      and p.scope = scope_name and p.enabled and p.expires_at > now()
      and case p.issuer
        when 'https://securetoken.google.com/agriwatch-pakistan' then
          auth.jwt()->>'aud' = 'agriwatch-pakistan'
          and coalesce(auth.jwt()->'firebase'->>'sign_in_provider','') not in ('','anonymous')
        else auth.jwt()->>'aud' = 'authenticated'
          and coalesce(auth.jwt()->>'is_anonymous','false') = 'false'
      end
  )
$$;
revoke all on function public.aw_pilot_allowed(text) from public, anon, authenticated, service_role;
