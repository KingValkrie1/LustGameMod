-- Content is supplied by the site owner and published through admin workflows only.
drop policy if exists "video owner/admin create" on public.videos;
drop policy if exists "video owner/admin update" on public.videos;
drop policy if exists "video owner/admin delete" on public.videos;
drop policy if exists "published videos read" on public.videos;
create policy "published videos or admin read" on public.videos for select to anon,authenticated using (status='published' or (select public.is_admin()));
create policy "admin video insert" on public.videos for insert to authenticated with check ((select public.is_admin()));
create policy "admin video update" on public.videos for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "admin video delete" on public.videos for delete to authenticated using ((select public.is_admin()));
drop policy if exists "game owner/admin create" on public.games;
drop policy if exists "game owner/admin update" on public.games;
drop policy if exists "game owner/admin delete" on public.games;
drop policy if exists "published games read" on public.games;
create policy "published games or admin read" on public.games for select to anon,authenticated using (status='published' or (select public.is_admin()));
create policy "admin game insert" on public.games for insert to authenticated with check ((select public.is_admin()));
create policy "admin game update" on public.games for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "admin game delete" on public.games for delete to authenticated using ((select public.is_admin()));
-- Disable the unused follow feature and public creator helper.
drop policy if exists "follows read" on public.follows;
drop policy if exists "follow active profiles" on public.follows;
drop policy if exists "unfollow own" on public.follows;
revoke all on public.follows from anon,authenticated;
drop function if exists public.get_public_creators(uuid[]);
