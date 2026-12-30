create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles p where p.id = (select auth.uid()) and p.role = 'admin' and p.status = 'active')
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

DO $$ declare t text; begin
  foreach t in array array['profiles','categories','videos','games','video_likes','video_comments','comment_likes','comment_replies','bookmarks','watch_history','downloads','video_views','notifications','reports','follows'] loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

create policy "profile self/admin read" on public.profiles for select to authenticated using (id = (select auth.uid()) or (select public.is_admin()));
create policy "profile self insert" on public.profiles for insert to authenticated with check (id = (select auth.uid()) and role = 'user' and status = 'active');
create policy "profile self/admin update" on public.profiles for update to authenticated using (id = (select auth.uid()) or (select public.is_admin())) with check ((id = (select auth.uid()) and role = 'user' and status = 'active') or (select public.is_admin()));
create policy "categories active read" on public.categories for select to anon, authenticated using (is_active or (select public.is_admin()));
create policy "categories admin manage" on public.categories for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));

create policy "published videos read" on public.videos for select to anon, authenticated using (status = 'published' or author_id = (select auth.uid()) or (select public.is_admin()));
create policy "video owner/admin create" on public.videos for insert to authenticated with check ((author_id = (select auth.uid()) and status = 'draft') or (select public.is_admin()));
create policy "video owner/admin update" on public.videos for update to authenticated using (author_id = (select auth.uid()) or (select public.is_admin())) with check ((author_id = (select auth.uid()) and status = 'draft') or (select public.is_admin()));
create policy "video owner/admin delete" on public.videos for delete to authenticated using (author_id = (select auth.uid()) or (select public.is_admin()));
create policy "published games read" on public.games for select to anon, authenticated using (status = 'published' or author_id = (select auth.uid()) or (select public.is_admin()));
create policy "game owner/admin create" on public.games for insert to authenticated with check ((author_id = (select auth.uid()) and status = 'draft') or (select public.is_admin()));
create policy "game owner/admin update" on public.games for update to authenticated using (author_id = (select auth.uid()) or (select public.is_admin())) with check ((author_id = (select auth.uid()) and status = 'draft') or (select public.is_admin()));
create policy "game owner/admin delete" on public.games for delete to authenticated using (author_id = (select auth.uid()) or (select public.is_admin()));

create function public.guard_content_publication() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.status is distinct from old.status and not public.is_admin() then
    raise exception 'Only an administrator can change publication status';
  end if;
  return new;
end; $$;
create trigger videos_guard_publication before update on public.videos for each row execute function public.guard_content_publication();
create trigger games_guard_publication before update on public.games for each row execute function public.guard_content_publication();

create policy "video likes visible" on public.video_likes for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "like published video" on public.video_likes for insert to authenticated with check (user_id = (select auth.uid()) and exists (select 1 from public.videos v where v.id = video_id and v.status = 'published'));
create policy "unlike own" on public.video_likes for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "comments published read" on public.video_comments for select to anon, authenticated using (exists (select 1 from public.videos v where v.id = video_id and v.status = 'published') or user_id = (select auth.uid()) or (select public.is_admin()));
create policy "comment on published video" on public.video_comments for insert to authenticated with check (user_id = (select auth.uid()) and exists (select 1 from public.videos v where v.id = video_id and v.status = 'published'));
create policy "comment owner/admin update" on public.video_comments for update to authenticated using (user_id = (select auth.uid()) or (select public.is_admin())) with check (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "comment owner/admin delete" on public.video_comments for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "comment likes visible" on public.comment_likes for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "like visible comment" on public.comment_likes for insert to authenticated with check (user_id = (select auth.uid()) and exists (select 1 from public.video_comments c join public.videos v on v.id = c.video_id where c.id = comment_id and v.status = 'published'));
create policy "comment unlike own" on public.comment_likes for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "replies published read" on public.comment_replies for select to anon, authenticated using (exists (select 1 from public.video_comments c join public.videos v on v.id = c.video_id where c.id = comment_id and v.status = 'published') or user_id = (select auth.uid()) or (select public.is_admin()));
create policy "reply to published comment" on public.comment_replies for insert to authenticated with check (user_id = (select auth.uid()) and exists (select 1 from public.video_comments c join public.videos v on v.id = c.video_id where c.id = comment_id and v.status = 'published'));
create policy "reply owner/admin update" on public.comment_replies for update to authenticated using (user_id = (select auth.uid()) or (select public.is_admin())) with check (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "reply owner/admin delete" on public.comment_replies for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));

create policy "bookmark own read" on public.bookmarks for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "bookmark published video" on public.bookmarks for insert to authenticated with check (user_id = (select auth.uid()) and exists (select 1 from public.videos v where v.id = video_id and v.status = 'published'));
create policy "bookmark own delete" on public.bookmarks for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "history own access" on public.watch_history for all to authenticated using (user_id = (select auth.uid()) or (select public.is_admin())) with check ((user_id = (select auth.uid()) and exists (select 1 from public.videos v where v.id = video_id and v.status = 'published')) or (select public.is_admin()));
create policy "downloads own read" on public.downloads for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "downloads own insert" on public.downloads for insert to authenticated with check (user_id = (select auth.uid()) and exists (select 1 from public.games g where g.id = game_id and g.status = 'published'));
create policy "downloads own delete" on public.downloads for delete to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "views published insert" on public.video_views for insert to anon, authenticated with check ((user_id is null or user_id = (select auth.uid())) and exists (select 1 from public.videos v where v.id = video_id and v.status = 'published'));
create policy "views admin read" on public.video_views for select to authenticated using ((select public.is_admin()));
create policy "notifications owner read" on public.notifications for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "notifications owner update" on public.notifications for update to authenticated using (user_id = (select auth.uid()) or (select public.is_admin())) with check (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "reports owner create" on public.reports for insert to authenticated with check (reporter_id = (select auth.uid()) and status = 'open');
create policy "reports owner/admin read" on public.reports for select to authenticated using (reporter_id = (select auth.uid()) or (select public.is_admin()));
create policy "reports admin manage" on public.reports for update to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "reports admin delete" on public.reports for delete to authenticated using ((select public.is_admin()));
create policy "follows read" on public.follows for select to authenticated using (follower_id = (select auth.uid()) or followed_id = (select auth.uid()) or (select public.is_admin()));
create policy "follow active profiles" on public.follows for insert to authenticated with check (follower_id = (select auth.uid()) and exists (select 1 from public.profiles p where p.id = followed_id and p.status = 'active'));
create policy "unfollow own" on public.follows for delete to authenticated using (follower_id = (select auth.uid()) or (select public.is_admin()));

create function public.guard_profile_access_fields() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if (new.role is distinct from old.role or new.status is distinct from old.status) and not public.is_admin() then
    raise exception 'Only an administrator can change profile access';
  end if;
  return new;
end; $$;
create trigger profiles_guard_access before update on public.profiles for each row execute function public.guard_profile_access_fields();

create function public.admin_set_profile_access(target_user_id uuid, new_role text, new_status text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'Administrator access required'; end if;
  if new_role not in ('user','admin') or new_status not in ('active','suspended') then raise exception 'Invalid role or status'; end if;
  update public.profiles set role = new_role, status = new_status where id = target_user_id;
end; $$;
revoke all on function public.admin_set_profile_access(uuid,text,text) from public;
grant execute on function public.admin_set_profile_access(uuid,text,text) to authenticated;
