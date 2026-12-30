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
  event_type text not null check (event_type in ('login_success', 'login_failed', 'rate_limited', 'mfa_failed', 'unauthorized_access', 'session_revoked')),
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
    values (v_user_id, 'mfa_failed', jsonb_build_object('method', 'recovery_code_used'));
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
  if new_role is distinct from current_role then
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
  if v_event not in ('login_success', 'login_failed', 'rate_limited', 'mfa_failed', 'unauthorized_access', 'session_revoked') then return; end if;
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
  if jsonb_typeof(setting_value) not in ('string', 'number', 'boolean') then raise exception 'Invalid setting value'; end if;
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
  target text;
begin
  if auth.uid() is null then
    if tg_op = 'DELETE' then return old; else return new; end if;
  end if;
  row_data := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
  target := coalesce(row_data ->> 'id', row_data ->> 'user_id');
  insert into public.admin_audit_events(actor_id, action, target_type, target_id, metadata)
    values (auth.uid(), lower(tg_op), tg_table_name, target, jsonb_build_object('source', 'database'));
  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;
revoke all on function public.log_admin_row_change() from public;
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
  public.licenses, public.license_uses from anon, authenticated;
grant select on public.admin_roles, public.admin_permissions, public.admin_role_permissions,
  public.admin_audit_events, public.security_events, public.admin_sessions, public.system_settings to authenticated;

create or replace function public.admin_overview_stats()
returns table(
  total_users bigint, active_users bigint, suspended_users bigint, banned_users bigint,
  total_videos bigint, total_games bigint, total_licenses bigint,
  active_licenses bigint, revoked_licenses bigint, personal_licenses bigint,
  universal_licenses bigint, administrator_count bigint
) language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.has_admin_permission('dashboard.view') then raise exception 'Permission denied'; end if;
  return query select
    (select count(*) from public.profiles where role = 'user'),
    (select count(*) from public.profiles where role = 'user' and status = 'active'),
    (select count(*) from public.profiles where role = 'user' and status = 'suspended'),
    (select count(*) from public.profiles where role = 'user' and status = 'banned'),
    (select count(*) from public.videos),
    (select count(*) from public.games),
    (select count(*) from public.licenses),
    (select count(*) from public.licenses where status = 'active'),
    (select count(*) from public.licenses where status = 'revoked'),
    (select count(*) from public.licenses where license_type = 'personal'),
    (select count(*) from public.licenses where license_type = 'universal'),
    (select count(*) from public.profiles where role in ('moderator', 'admin', 'super_admin') and status = 'active');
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
