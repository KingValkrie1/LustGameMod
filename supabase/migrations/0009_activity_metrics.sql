create function public.get_video_activity_metrics(target_video_id uuid)
returns table(likes bigint)
language sql stable security definer set search_path = '' as $$
  select count(*) from public.video_likes l
  join public.videos v on v.id = l.video_id
  where l.video_id = target_video_id and v.status = 'published';
$$;
revoke all on function public.get_video_activity_metrics(uuid) from public;
grant execute on function public.get_video_activity_metrics(uuid) to anon, authenticated;

create function public.get_comment_like_metrics(target_comment_ids uuid[])
returns table(comment_id uuid, likes bigint, liked_by_viewer boolean)
language sql stable security definer set search_path = '' as $$
  select c.id, count(l.id), coalesce(bool_or(l.user_id = (select auth.uid())), false)
  from public.video_comments c
  join public.videos v on v.id = c.video_id and v.status = 'published'
  left join public.comment_likes l on l.comment_id = c.id
  where c.id = any(target_comment_ids)
  group by c.id;
$$;
revoke all on function public.get_comment_like_metrics(uuid[]) from public;
grant execute on function public.get_comment_like_metrics(uuid[]) to anon, authenticated;
