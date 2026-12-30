-- Admin access is role- and permission-based. Sensitive admin routes require a
-- registered second-factor session before RLS grants any administrative access.
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check
  check (role in ('user', 'moderator', 'admin', 'super_admin'));
alter table public.profiles drop constraint if exists profiles_status_check;
alter table public.profiles add constraint profiles_status_check
  check (status in ('active', 'suspended', 'banned'));

create table public.admin_roles (
  code text primary key check (code in ('super_admin', 'admin', 'moderator')),
  name text not null,
  description text not null default ''
);
create table public.admin_permissions (
  code text primary key,
  description text not null
);
create table public.admin_role_permissions (
  role_code text not null references public.admin_roles(code) on delete cascade,
  permission_code text not null references public.admin_permissions(code) on delete cascade,
  primary key (role_code, permission_code)
);
insert into public.admin_roles(code, name, description) values
  ('super_admin', 'Super Admin', 'Full platform access including administrator and system settings.'),
  ('admin', 'Admin', 'Manage users, content, and platform operations.'),
  ('moderator', 'Moderator', 'Review users and moderate community content.')
on conflict (code) do update set name = excluded.name, description = excluded.description;
insert into public.admin_permissions(code, description) values
  ('dashboard.view', 'View dashboard summaries.'),
  ('statistics.view', 'View platform statistics.'),
  ('users.view', 'View user accounts and account history.'),
  ('users.manage', 'Suspend, ban, and reactivate user accounts.'),
  ('content.view', 'View videos, games, and categories.'),
  ('content.manage', 'Manage videos, games, and categories.'),
  ('comments.view', 'View comments and reports.'),
  ('comments.manage', 'Moderate comments and reports.'),
  ('licenses.view', 'View masked license details and ownership.'),
  ('licenses.manage', 'Generate, reassign, and revoke licenses.'),
  ('admins.view', 'View administrator accounts.'),
  ('admins.manage', 'Manage administrator roles and invitations.'),
  ('audit.view', 'View immutable audit history.'),
  ('security.view', 'View security events and administrator sessions.'),
  ('security.manage', 'Revoke administrator sessions and manage security policy.'),
  ('notifications.view', 'View announcements and delivery metrics.'),
  ('notifications.manage', 'Create and manage announcements.'),
  ('settings.view', 'View system settings.'),
  ('settings.manage', 'Change system settings.')
on conflict (code) do update set description = excluded.description;
insert into public.admin_role_permissions(role_code, permission_code)
select 'admin', code from public.admin_permissions
where code not in ('admins.manage', 'settings.manage')
on conflict do nothing;
insert into public.admin_role_permissions(role_code, permission_code)
select 'moderator', code from public.admin_permissions
where code in ('dashboard.view', 'users.view', 'content.view', 'comments.view', 'comments.manage', 'notifications.view')
on conflict do nothing;

create table public.admin_sessions (
  id uuid primary key default gen_random_uuid(),
  session_id text not null unique,
  user_id uuid not null references public.profiles(id) on delete cascade,
  mfa_source text not null check (mfa_source in ('totp', 'recovery')),
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  expires_at timestamptz not null,
  revoked_at timestamptz
);
create index admin_sessions_user_active_idx on public.admin_sessions(user_id, last_seen_at desc) where revoked_at is null;
create table public.admin_mfa_recovery_codes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  code_hash bytea not null,
  created_at timestamptz not null default now(),
  used_at timestamptz,
  unique(user_id, code_hash)
);
create index admin_mfa_recovery_unused_idx on public.admin_mfa_recovery_codes(user_id) where used_at is null;

create table public.admin_audit_events (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id) on delete set null,
  action text not null,
  target_type text not null,
  target_id text,
  result text not null default 'success' check (result in ('success', 'denied', 'failure')),
  metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata) = 'object'),
  created_at timestamptz not null default now()
);
create index admin_audit_events_created_idx on public.admin_audit_events(created_at desc);
create index admin_audit_events_actor_idx on public.admin_audit_events(actor_id, created_at desc);
create table public.security_events (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id) on delete set null,
  event_type text not null check (event_type in ('login_success', 'login_failed', 'rate_limited', 'mfa_failed', 'recovery_code_used', 'unauthorized_access', 'session_revoked')),
  identifier_hash text,
  ip_hash text,
  metadata jsonb not null default '{}'::jsonb check (jsonb_typeof(metadata) = 'object'),
  created_at timestamptz not null default now()
);
create index security_events_created_idx on public.security_events(created_at desc);
create index security_events_type_created_idx on public.security_events(event_type, created_at desc);
create table public.auth_rate_limits (
  identifier_hash text not null,
  ip_hash text not null,
  window_started_at timestamptz not null default now(),
  attempt_count integer not null default 0,
  blocked_until timestamptz,
  primary key (identifier_hash, ip_hash)
);

-- Keep license data private. The full key is never stored; only a SHA-256 hash,
-- a short prefix/suffix, owner, status, and usage metadata are retained.
alter table public.games
  add column if not exists game_identifier text,
  add column if not exists supports_personal_license boolean not null default true,
  add column if not exists supports_universal_license boolean not null default true;
create unique index if not exists games_game_identifier_unique
  on public.games(game_identifier) where game_identifier is not null;
create table public.licenses (
  id uuid primary key default gen_random_uuid(),
  key_hash bytea not null unique,
  key_prefix text not null,
  key_suffix text not null,
  license_type text not null check (license_type in ('personal', 'universal')),
  user_id uuid references public.profiles(id) on delete set null,
  game_id uuid references public.games(id) on delete set null,
  status text not null default 'active' check (status in ('active', 'revoked')),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  bound_at timestamptz,
  revoked_at timestamptz,
  use_count bigint not null default 0 check (use_count >= 0),
  last_used_at timestamptz,
  check ((license_type = 'personal' and game_id is not null) or (license_type = 'universal' and game_id is null))
);
create index licenses_user_created_idx on public.licenses(user_id, created_at desc);
create index licenses_game_idx on public.licenses(game_id);
create index licenses_prefix_idx on public.licenses(key_prefix);
create unique index licenses_personal_owner_game_active_unique
  on public.licenses(user_id, game_id)
  where license_type = 'personal' and status = 'active' and user_id is not null;
create table public.license_uses (
  id uuid primary key default gen_random_uuid(),
  license_id uuid not null references public.licenses(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  game_id uuid not null references public.games(id) on delete cascade,
  request_id uuid not null,
  used_at timestamptz not null default now(),
  unique(license_id, request_id)
);
create index license_uses_user_idx on public.license_uses(user_id, used_at desc);
create table public.license_owner_history (
  id bigint generated always as identity primary key,
  license_id uuid not null references public.licenses(id) on delete cascade,
  previous_user_id uuid references public.profiles(id) on delete set null,
  new_user_id uuid references public.profiles(id) on delete set null,
  actor_id uuid references public.profiles(id) on delete set null,
  changed_at timestamptz not null default now()
);
create index license_owner_history_license_idx on public.license_owner_history(license_id,changed_at desc);
create index license_owner_history_user_idx on public.license_owner_history(new_user_id,changed_at desc);

create table public.system_settings (
  key text primary key check (key in (
    'site_name', 'maintenance_mode', 'registration_enabled', 'license_personal_enabled',
    'license_universal_enabled', 'admin_session_hours', 'login_attempt_limit', 'login_lock_minutes'
  )),
  value jsonb not null,
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);
insert into public.system_settings(key, value) values
  ('site_name', '"LustGameMod"'::jsonb),
  ('maintenance_mode', 'false'::jsonb),
  ('registration_enabled', 'true'::jsonb),
  ('license_personal_enabled', 'true'::jsonb),
  ('license_universal_enabled', 'true'::jsonb),
  ('admin_session_hours', '8'::jsonb),
  ('login_attempt_limit', '10'::jsonb),
  ('login_lock_minutes', '15'::jsonb)
on conflict (key) do nothing;

alter table public.admin_roles enable row level security;
alter table public.admin_permissions enable row level security;
alter table public.admin_role_permissions enable row level security;
alter table public.admin_sessions enable row level security;
alter table public.admin_mfa_recovery_codes enable row level security;
alter table public.admin_audit_events enable row level security;
alter table public.security_events enable row level security;
alter table public.auth_rate_limits enable row level security;
alter table public.licenses enable row level security;
alter table public.license_uses enable row level security;
alter table public.license_owner_history enable row level security;
alter table public.system_settings enable row level security;

create or replace function public.admin_session_authorized()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.admin_sessions s
    where s.session_id = (select auth.jwt() ->> 'session_id')
      and s.user_id = (select auth.uid())
      and s.revoked_at is null
      and s.expires_at > now()
  );
$$;
revoke all on function public.admin_session_authorized() from public;
grant execute on function public.admin_session_authorized() to authenticated;

create or replace function public.has_admin_permission(permission_code text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.status = 'active'
      and p.role in ('moderator', 'admin', 'super_admin')
      and (select public.admin_session_authorized())
      and (
        p.role = 'super_admin'
        or exists (
          select 1 from public.admin_role_permissions rp
          where rp.role_code = p.role and rp.permission_code = $1
        )
      )
  );
$$;
revoke all on function public.has_admin_permission(text) from public;
grant execute on function public.has_admin_permission(text) to authenticated;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.status = 'active'
      and p.role in ('admin', 'super_admin')
      and (select public.admin_session_authorized())
  );
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

create or replace function public.touch_admin_session()
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := auth.uid();
  v_session_id text := auth.jwt() ->> 'session_id';
  v_mfa_source text;
  v_session uuid;
  v_hours integer := 8;
begin
  if v_user_id is null or v_session_id is null then raise exception 'Administrator session required'; end if;
  if not exists (select 1 from public.profiles p where p.id = v_user_id and p.status = 'active' and p.role in ('moderator', 'admin', 'super_admin')) then
    raise exception 'Administrator access required';
  end if;
  if auth.jwt() ->> 'aal' = 'aal2' then
    v_mfa_source := 'totp';
  elsif exists (
    select 1 from public.admin_sessions s
    where s.session_id = v_session_id and s.user_id = v_user_id and s.mfa_source = 'recovery'
      and s.revoked_at is null and s.expires_at > now()
  ) then
    v_mfa_source := 'recovery';
  else
    raise exception 'Second-factor verification required';
  end if;
  select coalesce((value #>> '{}')::integer, 8) into v_hours
    from public.system_settings where key = 'admin_session_hours';
  v_hours := greatest(1, least(coalesce(v_hours, 8), 12));
  insert into public.admin_sessions(session_id, user_id, mfa_source, expires_at)
    values (v_session_id, v_user_id, v_mfa_source, now() + make_interval(hours => v_hours))
  on conflict (session_id) do update set last_seen_at = now()
    where public.admin_sessions.user_id = v_user_id
      and public.admin_sessions.revoked_at is null
      and public.admin_sessions.expires_at > now()
  returning id into v_session;
  if v_session is null then raise exception 'Administrator session has expired or was revoked'; end if;
end;
$$;
revoke all on function public.touch_admin_session() from public;
grant execute on function public.touch_admin_session() to authenticated;

create or replace function public.generate_admin_recovery_codes()
returns text[] language plpgsql security definer set search_path = '' as $$
declare
  v_codes text[] := array[]::text[];
  v_code text;
  i integer;
begin
  if auth.uid() is null or auth.jwt() ->> 'aal' <> 'aal2' then
    raise exception 'Verified administrator session required';
  end if;
  perform public.touch_admin_session();
  if not public.has_admin_permission('dashboard.view') then raise exception 'Permission denied'; end if;
  delete from public.admin_mfa_recovery_codes where user_id = auth.uid() and used_at is null;
  for i in 1..10 loop
    v_code := upper(encode(extensions.gen_random_bytes(5), 'hex'));
    insert into public.admin_mfa_recovery_codes(user_id, code_hash)
      values (auth.uid(), extensions.digest(v_code, 'sha256'));
    v_codes := array_append(v_codes, v_code);
  end loop;
  return v_codes;
end;
$$;
revoke all on function public.generate_admin_recovery_codes() from public;
grant execute on function public.generate_admin_recovery_codes() to authenticated;

create or replace function public.consume_admin_recovery_code(recovery_code text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := auth.uid();
  v_session_id text := auth.jwt() ->> 'session_id';
  v_code text := upper(regexp_replace(trim(coalesce(recovery_code, '')), '[^A-F0-9]', '', 'g'));
  v_id uuid;
begin
  if v_user_id is null or v_session_id is null or length(v_code) <> 10 then return false; end if;
  if not exists (select 1 from public.profiles p where p.id = v_user_id and p.status = 'active' and p.role in ('moderator', 'admin', 'super_admin')) then return false; end if;
  update public.admin_mfa_recovery_codes
    set used_at = now()
    where user_id = v_user_id and code_hash = extensions.digest(v_code, 'sha256') and used_at is null;
  if not found then return false; end if;
  insert into public.admin_sessions(session_id, user_id, mfa_source, expires_at)
    values (v_session_id, v_user_id, 'recovery', now() + interval '1 hour')
  on conflict (session_id) do update set last_seen_at = now()
    where public.admin_sessions.user_id = v_user_id
      and public.admin_sessions.revoked_at is null
      and public.admin_sessions.expires_at > now()
  returning id into v_id;
  if v_id is null then raise exception 'Could not create the recovery session'; end if;
  insert into public.security_events(actor_id, event_type, metadata)
    values (v_user_id, 'recovery_code_used', '{}'::jsonb);
  return true;
end;
$$;
revoke all on function public.consume_admin_recovery_code(text) from public;
grant execute on function public.consume_admin_recovery_code(text) to authenticated;

create or replace function public.revoke_admin_session(target_session_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('security.manage') then raise exception 'Permission denied'; end if;
  update public.admin_sessions set revoked_at = now()
    where id = target_session_id and revoked_at is null;
  if found then
    insert into public.admin_audit_events(actor_id, action, target_type, target_id, metadata)
      values (auth.uid(), 'session.revoke', 'admin_session', target_session_id::text, '{}'::jsonb);
  end if;
end;
$$;
revoke all on function public.revoke_admin_session(uuid) from public;
grant execute on function public.revoke_admin_session(uuid) to authenticated;

create or replace function public.admin_set_profile_access(target_user_id uuid, new_role text, new_status text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  current_role text;
  active_super_admins integer;
begin
  if new_role not in ('user', 'moderator', 'admin', 'super_admin') or new_status not in ('active', 'suspended', 'banned') then
    raise exception 'Invalid role or status';
  end if;
  if not public.has_admin_permission('users.manage') then raise exception 'Permission denied'; end if;
  select role into current_role from public.profiles where id = target_user_id for update;
  if current_role is null then raise exception 'User not found'; end if;
  if new_role is distinct from current_role or current_role in ('moderator','admin','super_admin') then
    if not public.has_admin_permission('admins.manage') then raise exception 'Administrator role management permission required'; end if;
    if target_user_id = auth.uid() then raise exception 'Administrators cannot change their own role'; end if;
  end if;
  if current_role = 'super_admin' and (new_role <> 'super_admin' or new_status <> 'active') then
    perform pg_advisory_xact_lock(61013, 77101);
    select count(*) into active_super_admins from public.profiles where role = 'super_admin' and status = 'active';
    if active_super_admins <= 1 then raise exception 'The last active Super Admin cannot be removed or disabled'; end if;
  end if;
  if new_role = 'super_admin' and not public.has_admin_permission('admins.manage') then raise exception 'Super Admin permission required'; end if;
  update public.profiles set role = new_role, status = new_status where id = target_user_id;
end;
$$;
revoke all on function public.admin_set_profile_access(uuid, text, text) from public;
grant execute on function public.admin_set_profile_access(uuid, text, text) to authenticated;

create or replace function public.check_login_rate_limit(identifier text, client_ip text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_identifier_hash text;
  v_ip_hash text;
  v_attempts integer;
  v_blocked timestamptz;
  v_limit integer := 10;
  v_lock_minutes integer := 15;
begin
  if length(trim(coalesce(identifier, ''))) < 3 or length(trim(coalesce(client_ip, ''))) < 3 then return false; end if;
  v_identifier_hash := encode(extensions.digest(lower(trim(identifier)), 'sha256'), 'hex');
  v_ip_hash := encode(extensions.digest(trim(client_ip), 'sha256'), 'hex');
  perform pg_advisory_xact_lock(hashtextextended(v_identifier_hash || ':' || v_ip_hash, 0));
  select coalesce((value #>> '{}')::integer, 10) into v_limit from public.system_settings where key = 'login_attempt_limit';
  select coalesce((value #>> '{}')::integer, 15) into v_lock_minutes from public.system_settings where key = 'login_lock_minutes';
  insert into public.auth_rate_limits(identifier_hash, ip_hash, window_started_at, attempt_count, blocked_until)
    values (v_identifier_hash, v_ip_hash, now(), 1, null)
  on conflict (identifier_hash, ip_hash) do update set
    window_started_at = case when public.auth_rate_limits.window_started_at < now() - interval '15 minutes' then now() else public.auth_rate_limits.window_started_at end,
    attempt_count = case when public.auth_rate_limits.window_started_at < now() - interval '15 minutes' then 1 else public.auth_rate_limits.attempt_count + 1 end,
    blocked_until = case
      when public.auth_rate_limits.blocked_until > now() then public.auth_rate_limits.blocked_until
      when (case when public.auth_rate_limits.window_started_at < now() - interval '15 minutes' then 1 else public.auth_rate_limits.attempt_count + 1 end) > v_limit
        then now() + make_interval(mins => greatest(1, least(v_lock_minutes, 120)))
      else null end
  returning attempt_count, blocked_until into v_attempts, v_blocked;
  if v_blocked is not null and v_blocked > now() then
    insert into public.security_events(event_type, identifier_hash, ip_hash, metadata)
      values ('rate_limited', v_identifier_hash, v_ip_hash, jsonb_build_object('attempts', v_attempts));
    return false;
  end if;
  return true;
end;
$$;
revoke all on function public.check_login_rate_limit(text, text) from public;
grant execute on function public.check_login_rate_limit(text, text) to anon, authenticated;

create or replace function public.record_auth_security_event(event_name text, identifier text default null, client_ip text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_event text := lower(trim(coalesce(event_name, '')));
  v_identifier_hash text;
  v_ip_hash text;
begin
  if v_event not in ('login_success', 'login_failed', 'rate_limited', 'mfa_failed', 'recovery_code_used', 'unauthorized_access', 'session_revoked') then return; end if;
  if identifier is not null then v_identifier_hash := encode(extensions.digest(lower(trim(identifier)), 'sha256'), 'hex'); end if;
  if client_ip is not null then v_ip_hash := encode(extensions.digest(trim(client_ip), 'sha256'), 'hex'); end if;
  insert into public.security_events(actor_id, event_type, identifier_hash, ip_hash)
    values (auth.uid(), v_event, v_identifier_hash, v_ip_hash);
end;
$$;
revoke all on function public.record_auth_security_event(text, text, text) from public;
grant execute on function public.record_auth_security_event(text, text, text) to anon, authenticated;

create or replace function public.admin_update_system_setting(setting_key text, setting_value jsonb)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('settings.manage') then raise exception 'Permission denied'; end if;
  if setting_key not in ('site_name', 'maintenance_mode', 'registration_enabled', 'license_personal_enabled', 'license_universal_enabled', 'admin_session_hours', 'login_attempt_limit', 'login_lock_minutes') then
    raise exception 'Unsupported system setting';
  end if;
  if setting_key in ('maintenance_mode','registration_enabled','license_personal_enabled','license_universal_enabled') and jsonb_typeof(setting_value)<>'boolean' then raise exception 'Boolean setting required'; end if;
  if setting_key='site_name' and (jsonb_typeof(setting_value)<>'string' or length(trim(setting_value#>>'{}')) not between 1 and 80) then raise exception 'Invalid site name'; end if;
  if setting_key in ('admin_session_hours','login_attempt_limit','login_lock_minutes') and jsonb_typeof(setting_value)<>'number' then raise exception 'Numeric setting required'; end if;
  if setting_key='admin_session_hours' and ((setting_value#>>'{}')::numeric<1 or (setting_value#>>'{}')::numeric>12 or trunc((setting_value#>>'{}')::numeric)<>(setting_value#>>'{}')::numeric) then raise exception 'Session hours must be between 1 and 12'; end if;
  if setting_key='login_attempt_limit' and ((setting_value#>>'{}')::numeric<3 or (setting_value#>>'{}')::numeric>100 or trunc((setting_value#>>'{}')::numeric)<>(setting_value#>>'{}')::numeric) then raise exception 'Login attempts must be between 3 and 100'; end if;
  if setting_key='login_lock_minutes' and ((setting_value#>>'{}')::numeric<1 or (setting_value#>>'{}')::numeric>120 or trunc((setting_value#>>'{}')::numeric)<>(setting_value#>>'{}')::numeric) then raise exception 'Lock duration must be between 1 and 120 minutes'; end if;
  insert into public.system_settings(key, value, updated_by, updated_at)
    values (setting_key, setting_value, auth.uid(), now())
  on conflict (key) do update set value = excluded.value, updated_by = excluded.updated_by, updated_at = now();
  insert into public.admin_audit_events(actor_id, action, target_type, target_id, metadata)
    values (auth.uid(), 'settings.update', 'system_setting', setting_key, '{}'::jsonb);
end;
$$;
revoke all on function public.admin_update_system_setting(text, jsonb) from public;
grant execute on function public.admin_update_system_setting(text, jsonb) to authenticated;

create or replace function public.log_admin_row_change()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  row_data jsonb;
  old_data jsonb;
  new_data jsonb;
  target text;
  safe_metadata jsonb := jsonb_build_object('source', 'database');
begin
  if auth.uid() is null then
    if tg_op = 'DELETE' then return old; else return new; end if;
  end if;
  row_data := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
  old_data := case when tg_op = 'INSERT' then '{}'::jsonb else to_jsonb(old) end;
  new_data := case when tg_op = 'DELETE' then '{}'::jsonb else to_jsonb(new) end;
  target := coalesce(row_data ->> 'id', row_data ->> 'user_id');
  if tg_table_name = 'profiles' then
    safe_metadata := safe_metadata || jsonb_build_object('old_role', old_data->>'role', 'new_role', new_data->>'role', 'old_status', old_data->>'status', 'new_status', new_data->>'status');
  elsif tg_table_name = 'games' then
    safe_metadata := safe_metadata || jsonb_build_object('title', coalesce(new_data->>'title', old_data->>'title'), 'old_status', old_data->>'status', 'new_status', new_data->>'status');
  elsif tg_table_name = 'licenses' then
    safe_metadata := safe_metadata || jsonb_build_object('license_type', coalesce(new_data->>'license_type', old_data->>'license_type'), 'old_status', old_data->>'status', 'new_status', new_data->>'status', 'game_id', coalesce(new_data->>'game_id', old_data->>'game_id'));
  elsif tg_table_name = 'announcements' then
    safe_metadata := safe_metadata || jsonb_build_object('category', coalesce(new_data->>'category', old_data->>'category'), 'old_status', old_data->>'status', 'new_status', new_data->>'status', 'audience', coalesce(new_data->>'audience', old_data->>'audience'));
  end if;
  insert into public.admin_audit_events(actor_id, action, target_type, target_id, metadata)
    values (auth.uid(), lower(tg_op), tg_table_name, target, safe_metadata);
  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;
revoke all on function public.log_admin_row_change() from public;

create or replace function public.guard_profile_access_fields()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  -- SQL editor/bootstrap operations have no end-user JWT. Authenticated API
  -- callers still need an active administrator session to change access.
  if auth.uid() is not null and (new.role is distinct from old.role or new.status is distinct from old.status) and not public.is_admin() then
    raise exception 'Only an administrator can change profile access';
  end if;
  return new;
end;
$$;
revoke all on function public.guard_profile_access_fields() from public;
create trigger profiles_admin_audit after update on public.profiles for each row execute function public.log_admin_row_change();
create trigger games_admin_audit after insert or update or delete on public.games for each row execute function public.log_admin_row_change();
create trigger licenses_admin_audit after insert or update or delete on public.licenses for each row execute function public.log_admin_row_change();

-- Read policies for moderators are narrower than the existing admin policies.
create policy "profile admin directory read" on public.profiles for select to authenticated
  using ((select public.has_admin_permission('users.view')) or (select public.has_admin_permission('dashboard.view')));
create policy "categories moderator read" on public.categories for select to authenticated
  using ((select public.has_admin_permission('content.view')));
create policy "videos moderator read" on public.videos for select to authenticated
  using ((select public.has_admin_permission('content.view')));
create policy "games moderator read" on public.games for select to authenticated
  using ((select public.has_admin_permission('content.view')));
create policy "comments moderator read" on public.video_comments for select to authenticated
  using ((select public.has_admin_permission('comments.view')));
create policy "comments moderator update" on public.video_comments for update to authenticated
  using ((select public.has_admin_permission('comments.manage')))
  with check ((select public.has_admin_permission('comments.manage')));
create policy "comments moderator delete" on public.video_comments for delete to authenticated
  using ((select public.has_admin_permission('comments.manage')));
create policy "reports moderator read" on public.reports for select to authenticated
  using ((select public.has_admin_permission('comments.view')));
create policy "reports moderator update" on public.reports for update to authenticated
  using ((select public.has_admin_permission('comments.manage')))
  with check ((select public.has_admin_permission('comments.manage')));
create policy "admin roles view" on public.admin_roles for select to authenticated
  using ((select public.has_admin_permission('admins.view')));
create policy "admin permissions view" on public.admin_permissions for select to authenticated
  using ((select public.has_admin_permission('admins.view')));
create policy "admin role permissions view" on public.admin_role_permissions for select to authenticated
  using ((select public.has_admin_permission('admins.view')));
create policy "admin audit read" on public.admin_audit_events for select to authenticated
  using ((select public.has_admin_permission('audit.view')));
create policy "security events read" on public.security_events for select to authenticated
  using ((select public.has_admin_permission('security.view')));
create policy "admin sessions read" on public.admin_sessions for select to authenticated
  using ((select public.has_admin_permission('security.view')));
create policy "settings read" on public.system_settings for select to authenticated
  using ((select public.has_admin_permission('settings.view')));

revoke all on public.admin_mfa_recovery_codes, public.auth_rate_limits,
  public.licenses, public.license_uses, public.license_owner_history from anon, authenticated;
grant select on public.admin_roles, public.admin_permissions, public.admin_role_permissions,
  public.admin_audit_events, public.security_events, public.admin_sessions, public.system_settings to authenticated;
revoke select on public.admin_sessions from authenticated;
grant select (id,user_id,mfa_source,created_at,last_seen_at,expires_at,revoked_at) on public.admin_sessions to authenticated;

create or replace function public.admin_overview_stats()
returns table(
  total_users bigint, active_users bigint, suspended_users bigint, banned_users bigint,
  total_videos bigint, total_games bigint, total_licenses bigint,
  active_licenses bigint, revoked_licenses bigint, personal_licenses bigint,
  universal_licenses bigint, administrator_count bigint, total_views bigint, total_likes bigint, total_comments bigint, total_downloads bigint
) language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('dashboard.view') then raise exception 'Permission denied'; end if;
  return query select
    (select count(*) from public.profiles where role = 'user'),
    (select count(*) from public.profiles where role = 'user' and status = 'active'),
    (select count(*) from public.profiles where role = 'user' and status = 'suspended'),
    (select count(*) from public.profiles where role = 'user' and status = 'banned'),
    (select count(*) from public.videos),
    (select count(*) from public.games where status='published' and (supports_personal_license or supports_universal_license)),
    (select count(*) from public.licenses),
    (select count(*) from public.licenses where status = 'active'),
    (select count(*) from public.licenses where status = 'revoked'),
    (select count(*) from public.licenses where license_type = 'personal'),
    (select count(*) from public.licenses where license_type = 'universal'),
    (select count(*) from public.profiles where role in ('moderator', 'admin', 'super_admin') and status = 'active'),
    (select count(*) from public.video_views), (select count(*) from public.video_likes), (select count(*) from public.video_comments), (select count(*) from public.downloads);
end;
$$;
revoke all on function public.admin_overview_stats() from public;
grant execute on function public.admin_overview_stats() to authenticated;

create or replace function public.admin_list_user_licenses(target_user_id uuid)
returns table(
  id uuid, license_type text, status text, key_prefix text, key_suffix text,
  game_title text, created_at timestamptz, revoked_at timestamptz, use_count bigint, last_used_at timestamptz
) language plpgsql stable security definer set search_path = '' as $$
begin
  if not (public.has_admin_permission('users.view') or public.has_admin_permission('licenses.view')) then raise exception 'Permission denied'; end if;
  return query select l.id, l.license_type, l.status, l.key_prefix, l.key_suffix,
    g.title, l.created_at, l.revoked_at, l.use_count, l.last_used_at
  from public.licenses l left join public.games g on g.id = l.game_id
  where l.user_id = target_user_id order by l.created_at desc limit 100;
end;
$$;
revoke all on function public.admin_list_user_licenses(uuid) from public;
grant execute on function public.admin_list_user_licenses(uuid) to authenticated;

create or replace function public.admin_list_user_activity(target_user_id uuid)
returns table(activity_type text, summary text, created_at timestamptz, target_id text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('users.view') then raise exception 'Permission denied'; end if;
  if not exists (select 1 from public.profiles where id = target_user_id) then return; end if;
  return query
    select 'comment'::text, left(c.body, 180), c.created_at, c.id::text
      from public.video_comments c where c.user_id = target_user_id
    union all
    select 'download'::text, coalesce(g.title, 'Game download'), d.created_at, d.game_id::text
      from public.downloads d left join public.games g on g.id = d.game_id where d.user_id = target_user_id
    union all
    select 'watch'::text, coalesce(v.title, 'Video watched'), h.watched_at, h.video_id::text
      from public.watch_history h left join public.videos v on v.id = h.video_id where h.user_id = target_user_id
    union all
    select 'license'::text, initcap(l.license_type) || ' license · ' || l.status, l.created_at, l.id::text
      from public.licenses l where l.user_id = target_user_id
    order by 3 desc limit 100;
end;
$$;
revoke all on function public.admin_list_user_activity(uuid) from public;
grant execute on function public.admin_list_user_activity(uuid) to authenticated;

-- License keys are generated and hashed in the database. Plaintext is returned
-- only once by admin_create_license and is never written to persistent tables.
create or replace function public.admin_create_license(license_kind text, target_game_id uuid default null, target_user_id uuid default null)
returns text language plpgsql security definer set search_path = '' as $$
declare
  v_key text;
  v_game_title text;
  v_license_id uuid;
begin
  if not public.has_admin_permission('licenses.manage') then raise exception 'Permission denied'; end if;
  if license_kind not in ('personal', 'universal') then raise exception 'Invalid license type'; end if;
  if license_kind = 'personal' and target_game_id is null then raise exception 'Personal keys require a game'; end if;
  if license_kind = 'universal' and target_game_id is not null then raise exception 'Universal keys cannot target one game'; end if;
  if target_user_id is not null and not exists(select 1 from public.profiles where id = target_user_id and status = 'active') then raise exception 'Active account required'; end if;
  if license_kind = 'personal' then
    select title into v_game_title from public.games where id = target_game_id and status = 'published' and supports_personal_license;
    if v_game_title is null then raise exception 'Game does not support personal licenses'; end if;
  end if;
  v_key := 'LGM-' || upper(encode(extensions.gen_random_bytes(16), 'hex'));
  insert into public.licenses(key_hash, key_prefix, key_suffix, license_type, user_id, game_id, created_by, bound_at)
    values (extensions.digest(regexp_replace(v_key, '[^A-Za-z0-9]', '', 'g'), 'sha256'), left(v_key, 8), right(v_key, 4), license_kind, target_user_id, target_game_id, auth.uid(), case when target_user_id is null then null else now() end) returning id into v_license_id;
  if target_user_id is not null then insert into public.license_owner_history(license_id,previous_user_id,new_user_id,actor_id) values(v_license_id,null,target_user_id,auth.uid()); end if;
  insert into public.admin_audit_events(actor_id, action, target_type, target_id, metadata)
    values (auth.uid(), 'license.create', 'license', v_license_id::text,
      jsonb_build_object('license_type', license_kind, 'game_id', target_game_id, 'assigned', target_user_id is not null));
  return v_key;
end;
$$;
revoke all on function public.admin_create_license(text, uuid, uuid) from public;
grant execute on function public.admin_create_license(text, uuid, uuid) to authenticated;

create or replace function public.admin_revoke_license(target_license_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('licenses.manage') then raise exception 'Permission denied'; end if;
  update public.licenses set status = 'revoked', revoked_at = now() where id = target_license_id and status = 'active';
  if not found then raise exception 'Active license not found'; end if;
end;
$$;
revoke all on function public.admin_revoke_license(uuid) from public;
grant execute on function public.admin_revoke_license(uuid) to authenticated;

create or replace function public.admin_reassign_license(target_license_id uuid, target_user_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_type text;
  v_game uuid;
  v_previous_user uuid;
begin
  if not public.has_admin_permission('licenses.manage') then raise exception 'Permission denied'; end if;
  if not exists(select 1 from public.profiles where id = target_user_id and status = 'active') then raise exception 'Active account required'; end if;
  select license_type, game_id, user_id into v_type, v_game, v_previous_user from public.licenses where id = target_license_id and status = 'active' for update;
  if v_type is null then raise exception 'Active license not found'; end if;
  if v_type = 'personal' and exists(select 1 from public.licenses where license_type = 'personal' and game_id = v_game and user_id = target_user_id and status = 'active' and id <> target_license_id) then raise exception 'Account already owns an active personal license for this game'; end if;
  update public.licenses set user_id = target_user_id, bound_at = now() where id = target_license_id;
  if v_previous_user is distinct from target_user_id then insert into public.license_owner_history(license_id,previous_user_id,new_user_id,actor_id) values(target_license_id,v_previous_user,target_user_id,auth.uid()); end if;
  insert into public.admin_audit_events(actor_id, action, target_type, target_id, metadata)
    values(auth.uid(), 'license.reassign', 'license', target_license_id::text, jsonb_build_object('target_user_id', target_user_id));
end;
$$;
revoke all on function public.admin_reassign_license(uuid, uuid) from public;
grant execute on function public.admin_reassign_license(uuid, uuid) to authenticated;

create or replace function public.redeem_license(license_key text, target_game_id uuid, p_request_id uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := auth.uid();
  v_key text := upper(regexp_replace(trim(coalesce(license_key, '')), '[^A-Za-z0-9]', '', 'g'));
  v_license public.licenses%rowtype;
  v_supported boolean;
  v_inserted uuid;
  v_enabled boolean;
begin
  if v_user_id is null or p_request_id is null then raise exception 'Sign in required'; end if;
  if length(v_key) <> 35 or left(v_key, 3) <> 'LGM' then raise exception 'Invalid license key'; end if;
  if not exists(select 1 from public.profiles where id = v_user_id and status = 'active') then raise exception 'Active account required'; end if;
  select * into v_license from public.licenses where key_hash = extensions.digest(v_key, 'sha256') for update;
  if not found or v_license.status <> 'active' then raise exception 'License is invalid or revoked'; end if;
  if v_license.user_id is not null and v_license.user_id <> v_user_id then raise exception 'License belongs to another account'; end if;
  select coalesce((value#>>'{}')::boolean,true) into v_enabled from public.system_settings where key=case when v_license.license_type='personal' then 'license_personal_enabled' else 'license_universal_enabled' end;
  if coalesce(v_enabled,true)=false then raise exception 'This license type is currently disabled'; end if;
  select case when v_license.license_type = 'personal' then supports_personal_license else supports_universal_license end
    into v_supported from public.games where id = target_game_id and status = 'published';
  if coalesce(v_supported, false) is false then raise exception 'Game does not support this license'; end if;
  if v_license.license_type = 'personal' and v_license.game_id <> target_game_id then raise exception 'Personal license is for a different game'; end if;
  if v_license.user_id is null then
    update public.licenses set user_id = v_user_id, bound_at = now() where id = v_license.id and user_id is null;
    if not found then raise exception 'License binding conflict'; end if;
    insert into public.license_owner_history(license_id,previous_user_id,new_user_id,actor_id) values(v_license.id,null,v_user_id,v_user_id);
  end if;
  insert into public.license_uses(license_id, user_id, game_id, request_id)
    values(v_license.id, v_user_id, target_game_id, p_request_id)
    on conflict(license_id, request_id) do nothing returning id into v_inserted;
  if v_inserted is null then
    if exists(select 1 from public.license_uses where license_id = v_license.id and request_id = p_request_id and user_id = v_user_id and game_id = target_game_id) then return true; end if;
    raise exception 'Request replay detected';
  end if;
  update public.licenses set use_count = use_count + 1, last_used_at = now() where id = v_license.id and status = 'active';
  return true;
end;
$$;
revoke all on function public.redeem_license(text, uuid, uuid) from public;
grant execute on function public.redeem_license(text, uuid, uuid) to authenticated;

create or replace function public.admin_list_licenses(p_type text default null, p_status text default null, p_search text default null)
returns table(id uuid, license_type text, status text, key_prefix text, key_suffix text, user_id uuid,
  username text, game_id uuid, game_title text, created_at timestamptz, revoked_at timestamptz,
  use_count bigint, last_used_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('licenses.view') then raise exception 'Permission denied'; end if;
  return query select l.id,l.license_type,l.status,l.key_prefix,l.key_suffix,l.user_id,p.username,l.game_id,g.title,l.created_at,l.revoked_at,l.use_count,l.last_used_at
    from public.licenses l left join public.profiles p on p.id=l.user_id left join public.games g on g.id=l.game_id
    where (p_type is null or l.license_type=p_type)
      and (p_status is null or l.status=p_status)
      and (p_search is null or l.key_prefix ilike '%'||p_search||'%' or p.username ilike '%'||p_search||'%' or g.title ilike '%'||p_search||'%')
    order by l.created_at desc limit 200;
end;
$$;
revoke all on function public.admin_list_licenses(text,text,text) from public;
grant execute on function public.admin_list_licenses(text,text,text) to authenticated;

create table public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(title) between 1 and 180),
  body text not null check (length(body) between 1 and 12000),
  image_url text,
  category text not null check (category in ('announcement','update','maintenance','important','event','link','personal_message')),
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  audience text not null default 'all' check (audience in ('all','targeted')),
  links jsonb not null default '[]'::jsonb check (jsonb_typeof(links)='array' and jsonb_array_length(links)<=8),
  status text not null default 'draft' check (status in ('draft','scheduled','published','archived')),
  publish_at timestamptz,
  expires_at timestamptz,
  created_by uuid references public.profiles(id) on delete set null,
  updated_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  archived_at timestamptz,
  check (image_url is null or public.is_http_url(image_url)),
  check (expires_at is null or publish_at is null or expires_at > publish_at),
  check (audience <> 'targeted' or category='personal_message')
);
create index announcements_published_idx on public.announcements(status,publish_at desc,created_at desc);
create index announcements_category_idx on public.announcements(category,status);
create table public.announcement_recipients (
  announcement_id uuid not null references public.announcements(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  added_at timestamptz not null default now(),
  primary key(announcement_id,user_id)
);
create index announcement_recipients_user_idx on public.announcement_recipients(user_id,announcement_id);
create table public.announcement_reads (
  announcement_id uuid not null references public.announcements(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  read_at timestamptz not null default now(),
  primary key(announcement_id,user_id)
);
create index announcement_reads_user_idx on public.announcement_reads(user_id,read_at desc);
create table public.announcement_clicks (
  id bigint generated always as identity primary key,
  announcement_id uuid not null references public.announcements(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  link_index smallint not null check(link_index between 0 and 7),
  created_at timestamptz not null default now()
);
create index announcement_clicks_announcement_idx on public.announcement_clicks(announcement_id,created_at desc);
alter table public.announcements enable row level security;
alter table public.announcement_recipients enable row level security;
alter table public.announcement_reads enable row level security;
alter table public.announcement_clicks enable row level security;
revoke all on public.announcements,public.announcement_recipients,public.announcement_reads,public.announcement_clicks from anon,authenticated;
create trigger announcements_admin_audit after insert or update or delete on public.announcements for each row execute function public.log_admin_row_change();

create or replace function public.admin_save_announcement(
  announcement_id uuid, announcement_title text, announcement_body text, announcement_image text,
  announcement_category text, announcement_priority text, announcement_audience text,
  announcement_links jsonb, announcement_status text, announcement_publish_at timestamptz,
  announcement_expires_at timestamptz, recipient_ids uuid[] default '{}'
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid := coalesce(announcement_id,gen_random_uuid());
  v_count integer;
  v_item jsonb;
begin
  if not public.has_admin_permission('notifications.manage') then raise exception 'Permission denied'; end if;
  if length(trim(coalesce(announcement_title,''))) not between 1 and 180 or length(coalesce(announcement_body,'')) not between 1 and 12000 then raise exception 'Invalid announcement title or body'; end if;
  if announcement_category not in ('announcement','update','maintenance','important','event','link','personal_message') then raise exception 'Invalid category'; end if;
  if announcement_priority not in ('low','normal','high','urgent') or announcement_audience not in ('all','targeted') then raise exception 'Invalid announcement settings'; end if;
  if announcement_status not in ('draft','scheduled','published','archived') then raise exception 'Invalid status'; end if;
  if announcement_image is not null and not public.is_http_url(announcement_image) then raise exception 'Image URL must use HTTP or HTTPS'; end if;
  if announcement_status='scheduled' and announcement_publish_at is null then raise exception 'Scheduled announcements need a publish time'; end if;
  if announcement_expires_at is not null and announcement_publish_at is not null and announcement_expires_at<=announcement_publish_at then raise exception 'Expiry must be after publication'; end if;
  if announcement_audience='targeted' and announcement_category<>'personal_message' then raise exception 'Only personal messages can be targeted'; end if;
  if jsonb_typeof(coalesce(announcement_links,'[]'::jsonb))<>'array' or jsonb_array_length(coalesce(announcement_links,'[]'::jsonb))>8 then raise exception 'Invalid announcement links'; end if;
  for v_item in select value from jsonb_array_elements(coalesce(announcement_links,'[]'::jsonb)) loop
    if length(trim(coalesce(v_item->>'label',''))) not between 1 and 80 or not public.is_http_url(coalesce(v_item->>'url','')) then raise exception 'Invalid announcement link'; end if;
  end loop;
  if announcement_audience='targeted' then
    select count(distinct x) into v_count from unnest(coalesce(recipient_ids,'{}')) x;
    if v_count<1 or v_count>5000 then raise exception 'Personal messages need 1 to 5000 recipients'; end if;
    if exists(select 1 from unnest(recipient_ids) x left join public.profiles p on p.id=x where p.id is null or p.status<>'active') then raise exception 'Recipient account not found or inactive'; end if;
  end if;
  insert into public.announcements(id,title,body,image_url,category,priority,audience,links,status,publish_at,expires_at,created_by,updated_by,updated_at,archived_at)
  values(v_id,trim(announcement_title),announcement_body,nullif(trim(coalesce(announcement_image,'')),''),announcement_category,announcement_priority,announcement_audience,coalesce(announcement_links,'[]'::jsonb),announcement_status,announcement_publish_at,announcement_expires_at,auth.uid(),auth.uid(),now(),case when announcement_status='archived' then now() else null end)
  on conflict(id) do update set title=excluded.title,body=excluded.body,image_url=excluded.image_url,category=excluded.category,priority=excluded.priority,audience=excluded.audience,links=excluded.links,status=excluded.status,publish_at=excluded.publish_at,expires_at=excluded.expires_at,updated_by=auth.uid(),updated_at=now(),archived_at=excluded.archived_at;
  delete from public.announcement_recipients where announcement_id=v_id;
  if announcement_audience='targeted' then insert into public.announcement_recipients(announcement_id,user_id) select v_id,x from (select distinct unnest(recipient_ids) x) q; end if;
  return v_id;
end;
$$;
revoke all on function public.admin_save_announcement(uuid,text,text,text,text,text,text,jsonb,text,timestamptz,timestamptz,uuid[]) from public;
grant execute on function public.admin_save_announcement(uuid,text,text,text,text,text,text,jsonb,text,timestamptz,timestamptz,uuid[]) to authenticated;

create or replace function public.admin_delete_announcement(target_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('notifications.manage') then raise exception 'Permission denied'; end if;
  delete from public.announcements where id=target_id;
  if not found then raise exception 'Announcement not found'; end if;
end;
$$;
revoke all on function public.admin_delete_announcement(uuid) from public;
grant execute on function public.admin_delete_announcement(uuid) to authenticated;

create or replace function public.admin_list_announcements(p_status text default null,p_category text default null)
returns table(id uuid,title text,body text,image_url text,category text,priority text,audience text,links jsonb,status text,publish_at timestamptz,expires_at timestamptz,created_at timestamptz,updated_at timestamptz,recipient_count bigint,reader_count bigint,click_count bigint)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('notifications.view') then raise exception 'Permission denied'; end if;
  return query select a.id,a.title,a.body,a.image_url,a.category,a.priority,a.audience,a.links,
    case when a.status='scheduled' and a.publish_at<=now() then 'published' else a.status end,
    a.publish_at,a.expires_at,a.created_at,a.updated_at,
    case when a.audience='all' then (select count(*) from public.profiles p where p.status='active') else (select count(*) from public.announcement_recipients r where r.announcement_id=a.id) end,
    (select count(*) from public.announcement_reads r where r.announcement_id=a.id),
    (select count(*) from public.announcement_clicks c where c.announcement_id=a.id)
  from public.announcements a where (p_status is null or a.status=p_status or (p_status='published' and a.status='scheduled' and a.publish_at<=now())) and (p_category is null or a.category=p_category)
  order by coalesce(a.publish_at,a.created_at) desc limit 200;
end;
$$;
revoke all on function public.admin_list_announcements(text,text) from public;
grant execute on function public.admin_list_announcements(text,text) to authenticated;

create or replace function public.get_user_announcements(p_category text default null,p_unread boolean default false,p_limit integer default 50,p_offset integer default 0)
returns table(id uuid,title text,body text,image_url text,category text,priority text,links jsonb,published_at timestamptz,expires_at timestamptz,read_at timestamptz,audience text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if not exists(select 1 from public.profiles where id=auth.uid() and status='active') then raise exception 'Active account required'; end if;
  return query select a.id,a.title,a.body,a.image_url,a.category,a.priority,a.links,coalesce(a.publish_at,a.created_at),a.expires_at,r.read_at,a.audience
    from public.announcements a left join public.announcement_reads r on r.announcement_id=a.id and r.user_id=auth.uid()
    where (a.status='published' or (a.status='scheduled' and a.publish_at<=now())) and (a.expires_at is null or a.expires_at>now())
      and (a.audience='all' or exists(select 1 from public.announcement_recipients ar where ar.announcement_id=a.id and ar.user_id=auth.uid()))
      and (p_category is null or a.category=p_category) and (not p_unread or r.read_at is null)
    order by case a.priority when 'urgent' then 4 when 'high' then 3 when 'normal' then 2 else 1 end desc,coalesce(a.publish_at,a.created_at) desc
    limit greatest(1,least(coalesce(p_limit,50),100)) offset greatest(0,coalesce(p_offset,0));
end;
$$;
revoke all on function public.get_user_announcements(text,boolean,integer,integer) from public;
grant execute on function public.get_user_announcements(text,boolean,integer,integer) to authenticated;

create or replace function public.mark_announcement_read(target_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if not exists(select 1 from public.profiles where id=auth.uid() and status='active') then raise exception 'Active account required'; end if;
  if not exists(select 1 from public.announcements a where a.id=target_id and (a.status='published' or (a.status='scheduled' and a.publish_at<=now())) and (a.expires_at is null or a.expires_at>now()) and (a.audience='all' or exists(select 1 from public.announcement_recipients ar where ar.announcement_id=a.id and ar.user_id=auth.uid()))) then raise exception 'Announcement not found'; end if;
  insert into public.announcement_reads(announcement_id,user_id) values(target_id,auth.uid()) on conflict(announcement_id,user_id) do nothing;
end;
$$;
revoke all on function public.mark_announcement_read(uuid) from public;
grant execute on function public.mark_announcement_read(uuid) to authenticated;

create or replace function public.mark_all_announcements_read()
returns integer language plpgsql security definer set search_path = '' as $$
declare v_count integer;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if not exists(select 1 from public.profiles where id=auth.uid() and status='active') then raise exception 'Active account required'; end if;
  insert into public.announcement_reads(announcement_id,user_id)
    select a.id,auth.uid() from public.announcements a where (a.status='published' or (a.status='scheduled' and a.publish_at<=now())) and (a.expires_at is null or a.expires_at>now()) and (a.audience='all' or exists(select 1 from public.announcement_recipients ar where ar.announcement_id=a.id and ar.user_id=auth.uid()))
    on conflict(announcement_id,user_id) do nothing;
  get diagnostics v_count=row_count; return v_count;
end;
$$;
revoke all on function public.mark_all_announcements_read() from public;
grant execute on function public.mark_all_announcements_read() to authenticated;

create or replace function public.record_announcement_click(target_id uuid, link_position integer)
returns text language plpgsql security definer set search_path = '' as $$
declare v_url text;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if not exists(select 1 from public.profiles where id=auth.uid() and status='active') then raise exception 'Active account required'; end if;
  select a.links->link_position->>'url' into v_url from public.announcements a where a.id=target_id and (a.status='published' or (a.status='scheduled' and a.publish_at<=now())) and (a.expires_at is null or a.expires_at>now()) and (a.audience='all' or exists(select 1 from public.announcement_recipients ar where ar.announcement_id=a.id and ar.user_id=auth.uid()));
  if v_url is null or not public.is_http_url(v_url) then raise exception 'Link not found'; end if;
  insert into public.announcement_clicks(announcement_id,user_id,link_index) values(target_id,auth.uid(),link_position);
  return v_url;
end;
$$;
revoke all on function public.record_announcement_click(uuid,integer) from public;
grant execute on function public.record_announcement_click(uuid,integer) to authenticated;

create or replace function public.admin_set_announcement_status(target_id uuid,new_status text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('notifications.manage') then raise exception 'Permission denied'; end if;
  if new_status not in ('draft','published','archived') then raise exception 'Invalid status'; end if;
  update public.announcements set status=new_status,publish_at=case when new_status='published' and publish_at is null then now() else publish_at end,archived_at=case when new_status='archived' then now() else null end,updated_by=auth.uid(),updated_at=now() where id=target_id;
  if not found then raise exception 'Announcement not found'; end if;
end;
$$;
revoke all on function public.admin_set_announcement_status(uuid,text) from public;
grant execute on function public.admin_set_announcement_status(uuid,text) to authenticated;

create or replace function public.admin_announcement_recipients(target_id uuid)
returns uuid[] language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('notifications.manage') then raise exception 'Permission denied'; end if;
  return coalesce((select array_agg(r.user_id order by r.added_at) from public.announcement_recipients r where r.announcement_id=target_id),'{}'::uuid[]);
end;
$$;
revoke all on function public.admin_announcement_recipients(uuid) from public;
grant execute on function public.admin_announcement_recipients(uuid) to authenticated;

create or replace function public.public_registration_enabled()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((select (value#>>'{}')::boolean from public.system_settings where key='registration_enabled'),true);
$$;
revoke all on function public.public_registration_enabled() from public;
grant execute on function public.public_registration_enabled() to anon,authenticated;

create or replace function public.public_maintenance_mode()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((select (value#>>'{}')::boolean from public.system_settings where key='maintenance_mode'),false);
$$;
revoke all on function public.public_maintenance_mode() from public;
grant execute on function public.public_maintenance_mode() to anon,authenticated;

create trigger comments_admin_audit after update or delete on public.video_comments for each row execute function public.log_admin_row_change();
create trigger reports_admin_audit after update or delete on public.reports for each row execute function public.log_admin_row_change();

create or replace function public.admin_set_role_permissions(target_role text,permission_codes text[])
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('admins.manage') then raise exception 'Permission denied'; end if;
  if target_role not in ('admin','moderator') then raise exception 'Built-in role cannot be changed'; end if;
  if exists(select 1 from unnest(coalesce(permission_codes,'{}')) as items(code) where not exists(select 1 from public.admin_permissions p where p.code=items.code)) then raise exception 'Unknown permission'; end if;
  perform pg_advisory_xact_lock(61013, 77102);
  delete from public.admin_role_permissions where role_code=target_role;
  insert into public.admin_role_permissions(role_code,permission_code)
    select target_role,code from (select distinct unnest(coalesce(permission_codes,'{}')) code) p;
  insert into public.admin_audit_events(actor_id,action,target_type,target_id,metadata)
    values(auth.uid(),'admin.permissions.update','admin_role',target_role,jsonb_build_object('permission_count',cardinality(coalesce(permission_codes,'{}'))));
end;
$$;
revoke all on function public.admin_set_role_permissions(text,text[]) from public;
grant execute on function public.admin_set_role_permissions(text,text[]) to authenticated;
create trigger admin_permissions_audit after insert or update or delete on public.admin_role_permissions for each row execute function public.log_admin_row_change();

create or replace function public.admin_list_role_permissions()
returns table(role_code text,role_name text,role_description text,permission_code text,permission_description text,is_granted boolean)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('admins.view') then raise exception 'Permission denied'; end if;
  return query select r.code,r.name,r.description,p.code,p.description,(rp.permission_code is not null) from public.admin_roles r cross join public.admin_permissions p
    left join public.admin_role_permissions rp on rp.role_code=r.code and rp.permission_code=p.code
    where r.code in ('admin','moderator') order by r.code,p.code;
end;
$$;
revoke all on function public.admin_list_role_permissions() from public;
grant execute on function public.admin_list_role_permissions() to authenticated;

create or replace function public.get_my_licenses()
returns table(id uuid,license_type text,status text,game_title text,created_at timestamptz,bound_at timestamptz,revoked_at timestamptz,use_count bigint,last_used_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or not exists(select 1 from public.profiles where id=auth.uid() and status='active') then raise exception 'Active account required'; end if;
  return query select l.id,l.license_type,l.status,g.title,l.created_at,l.bound_at,l.revoked_at,l.use_count,l.last_used_at from public.licenses l left join public.games g on g.id=l.game_id where l.user_id=auth.uid() order by l.created_at desc limit 200;
end;
$$;
revoke all on function public.get_my_licenses() from public;
grant execute on function public.get_my_licenses() to authenticated;

create or replace function public.log_license_use()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.admin_audit_events(actor_id,action,target_type,target_id,metadata)
    values(new.user_id,'license.redeem','license',new.license_id::text,jsonb_build_object('game_id',new.game_id));
  return new;
end;
$$;
revoke all on function public.log_license_use() from public;
create trigger license_use_admin_audit after insert on public.license_uses for each row execute function public.log_license_use();

create or replace function public.has_active_game_license(target_game_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select auth.uid() is not null and exists(select 1 from public.profiles where id=auth.uid() and status='active') and exists(
    select 1 from public.licenses l join public.games g on g.id=target_game_id
    where l.user_id=auth.uid() and l.status='active'
      and ((l.license_type='personal' and l.game_id=target_game_id and g.supports_personal_license)
        or (l.license_type='universal' and l.game_id is null and g.supports_universal_license))
  );
$$;
revoke all on function public.has_active_game_license(uuid) from public;
grant execute on function public.has_active_game_license(uuid) to authenticated;

create or replace function public.admin_list_user_license_history(target_user_id uuid)
returns table(license_id uuid,license_type text,game_title text,previous_username text,new_username text,actor_username text,changed_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not (public.has_admin_permission('users.view') or public.has_admin_permission('licenses.view')) then raise exception 'Permission denied'; end if;
  return query select h.license_id,l.license_type,g.title,oldp.username,newp.username,actor.username,h.changed_at
    from public.license_owner_history h join public.licenses l on l.id=h.license_id left join public.games g on g.id=l.game_id
    left join public.profiles oldp on oldp.id=h.previous_user_id left join public.profiles newp on newp.id=h.new_user_id
    left join public.profiles actor on actor.id=h.actor_id
    where h.previous_user_id=target_user_id or h.new_user_id=target_user_id order by h.changed_at desc limit 100;
end;
$$;
revoke all on function public.admin_list_user_license_history(uuid) from public;
grant execute on function public.admin_list_user_license_history(uuid) to authenticated;
