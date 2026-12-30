create or replace function public.get_game_download_count(target_game_id uuid)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::bigint
  from public.downloads d
  join public.games g on g.id = d.game_id
  where d.game_id = target_game_id
    and g.status = 'published';
$$;

revoke all on function public.get_game_download_count(uuid) from public;
grant execute on function public.get_game_download_count(uuid) to anon, authenticated;
