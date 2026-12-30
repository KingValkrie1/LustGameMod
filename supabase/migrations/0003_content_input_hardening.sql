-- HTTP(S) URL validation is enforced by the database for all write paths.
create function public.is_http_url(value text) returns boolean
language sql immutable strict set search_path = '' as $$
  select value ~* '^https?://[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]{1,5})?([/?#][^[:space:]]*)?$'
$$;

alter table public.profiles add constraint profiles_avatar_url_http_check
  check (avatar_url is null or public.is_http_url(avatar_url)) not valid;
alter table public.videos add constraint videos_video_url_http_check
  check (public.is_http_url(video_url)) not valid;
alter table public.videos add constraint videos_thumbnail_url_http_check
  check (thumbnail_url is null or public.is_http_url(thumbnail_url)) not valid;
alter table public.games add constraint games_game_url_http_check
  check (public.is_http_url(game_url)) not valid;
alter table public.games add constraint games_download_url_http_check
  check (download_url is null or public.is_http_url(download_url)) not valid;
alter table public.games add constraint games_thumbnail_url_http_check
  check (thumbnail_url is null or public.is_http_url(thumbnail_url)) not valid;

-- Only body edits are allowed to owners; ownership and parent relationships remain fixed.
create function public.guard_comment_relationships() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() and new.user_id is distinct from old.user_id then
    raise exception 'Comment ownership cannot be changed';
  end if;
  if not public.is_admin() and TG_TABLE_NAME = 'video_comments' and new.video_id is distinct from old.video_id then
    raise exception 'A comment cannot be moved to another video';
  end if;
  if not public.is_admin() and TG_TABLE_NAME = 'comment_replies' and new.comment_id is distinct from old.comment_id then
    raise exception 'A reply cannot be moved to another comment';
  end if;
  return new;
end; $$;
create trigger video_comments_guard_relationships before update on public.video_comments for each row execute function public.guard_comment_relationships();
create trigger comment_replies_guard_relationships before update on public.comment_replies for each row execute function public.guard_comment_relationships();

drop policy "comment owner/admin update" on public.video_comments;
create policy "comment owner/admin update" on public.video_comments for update to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()))
  with check ((user_id = (select auth.uid()) and exists (select 1 from public.videos v where v.id = video_id and v.status = 'published')) or (select public.is_admin()));

drop policy "reply owner/admin update" on public.comment_replies;
create policy "reply owner/admin update" on public.comment_replies for update to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()))
  with check ((user_id = (select auth.uid()) and exists (select 1 from public.video_comments c join public.videos v on v.id = c.video_id where c.id = comment_id and v.status = 'published')) or (select public.is_admin()));
