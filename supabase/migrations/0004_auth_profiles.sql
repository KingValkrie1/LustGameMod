-- Provision a profile when an auth user is created, before email confirmation.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_username text;
  base_username text;
begin
  requested_username := lower(coalesce(new.raw_user_meta_data ->> 'username', ''));
  if requested_username !~ '^[a-z0-9_]{3,24}$' then
    base_username := lower(regexp_replace(split_part(coalesce(new.email, 'member'), '@', 1), '[^a-z0-9_]', '', 'g'));
    requested_username := left(base_username, 15) || '_' || left(replace(new.id::text, '-', ''), 8);
  end if;

  begin
    insert into public.profiles (id, username, display_name, role, status)
    values (new.id, requested_username, nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), 'user', 'active')
    on conflict (id) do nothing;
  exception when unique_violation then
    insert into public.profiles (id, username, display_name, role, status)
    values (new.id, left(requested_username, 15) || '_' || left(replace(new.id::text, '-', ''), 8), nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), 'user', 'active')
    on conflict (id) do nothing;
  end;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Public callers get only fields intended for a public profile page.
create or replace function public.get_public_profile(profile_username text)
returns table (id uuid, username text, avatar_url text, bio text, created_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.username, p.avatar_url, p.bio, p.created_at
  from public.profiles p
  where lower(p.username) = lower(profile_username) and p.status = 'active'
  limit 1
$$;
revoke all on function public.get_public_profile(text) from public;
grant execute on function public.get_public_profile(text) to anon, authenticated;
