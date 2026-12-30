-- Replace admin@example.com with the verified account email before running manually in Supabase.
-- This script never grants admin to any other email and requires verified Auth state.
do $$
declare target_id uuid;
begin
  select id into target_id
  from auth.users
  where lower(email) = 'admin@example.com'
    and email_confirmed_at is not null;

  if target_id is null then
    raise exception 'No confirmed Auth account exists for the configured admin email';
  end if;

  update public.profiles
  set role = 'super_admin', status = 'active'
  where id = target_id;

  if not found then
    raise exception 'Confirmed Auth account has no profile row';
  end if;
end $$;
