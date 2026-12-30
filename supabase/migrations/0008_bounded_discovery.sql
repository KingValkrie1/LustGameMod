-- Index text matching and maintain day buckets and lifetime totals so rankings aggregate metrics for bounded candidates.
create extension if not exists pg_trgm with schema extensions;
create index if not exists videos_title_trgm_idx on public.videos using gin(title extensions.gin_trgm_ops);
create index if not exists games_title_trgm_idx on public.games using gin(title extensions.gin_trgm_ops);
create index if not exists games_genre_trgm_idx on public.games using gin(genre extensions.gin_trgm_ops);
create index if not exists games_platform_trgm_idx on public.games using gin(platform extensions.gin_trgm_ops);
create index if not exists categories_name_trgm_idx on public.categories using gin(name extensions.gin_trgm_ops);
create table if not exists public.video_discovery_daily(day date not null,video_id uuid not null references public.videos(id) on delete cascade,views bigint not null default 0,likes bigint not null default 0,comments bigint not null default 0,primary key(day,video_id));
create index if not exists video_discovery_daily_video_day_idx on public.video_discovery_daily(video_id,day desc);
create table if not exists public.video_discovery_totals(video_id uuid primary key references public.videos(id) on delete cascade,views bigint not null default 0,likes bigint not null default 0,comments bigint not null default 0);
create index if not exists video_discovery_totals_views_idx on public.video_discovery_totals(views desc,video_id);
create index if not exists video_discovery_totals_likes_idx on public.video_discovery_totals(likes desc,video_id);
create table if not exists public.game_discovery_daily(day date not null,game_id uuid not null references public.games(id) on delete cascade,views bigint not null default 0,downloads bigint not null default 0,primary key(day,game_id));
create index if not exists game_discovery_daily_game_day_idx on public.game_discovery_daily(game_id,day desc);
create table if not exists public.game_discovery_totals(game_id uuid primary key references public.games(id) on delete cascade,views bigint not null default 0,downloads bigint not null default 0);
create index if not exists game_discovery_totals_views_idx on public.game_discovery_totals(views desc,game_id);
create index if not exists game_discovery_totals_downloads_idx on public.game_discovery_totals(downloads desc,game_id);

alter table public.video_discovery_daily enable row level security;
alter table public.video_discovery_totals enable row level security;
alter table public.game_discovery_daily enable row level security;
alter table public.game_discovery_totals enable row level security;
revoke all privileges on table public.video_discovery_daily,public.video_discovery_totals,public.game_discovery_daily,public.game_discovery_totals from public,anon,authenticated;

insert into public.video_discovery_daily(day,video_id,views) select viewed_at::date,video_id,count(*) from public.video_views group by viewed_at::date,video_id on conflict(day,video_id) do update set views=excluded.views;
insert into public.video_discovery_daily(day,video_id,likes) select created_at::date,video_id,count(*) from public.video_likes group by created_at::date,video_id on conflict(day,video_id) do update set likes=public.video_discovery_daily.likes+excluded.likes;
insert into public.video_discovery_daily(day,video_id,comments) select created_at::date,video_id,count(*) from public.video_comments group by created_at::date,video_id on conflict(day,video_id) do update set comments=public.video_discovery_daily.comments+excluded.comments;
insert into public.video_discovery_totals(video_id,views,likes,comments) select v.id,coalesce(vw.n,0),coalesce(l.n,0),coalesce(c.n,0) from public.videos v left join (select video_id,count(*) n from public.video_views group by video_id) vw on vw.video_id=v.id left join (select video_id,count(*) n from public.video_likes group by video_id) l on l.video_id=v.id left join (select video_id,count(*) n from public.video_comments group by video_id) c on c.video_id=v.id on conflict(video_id) do update set views=excluded.views,likes=excluded.likes,comments=excluded.comments;
insert into public.game_discovery_daily(day,game_id,views) select viewed_at::date,game_id,count(*) from public.game_views group by viewed_at::date,game_id on conflict(day,game_id) do update set views=excluded.views;
insert into public.game_discovery_daily(day,game_id,downloads) select created_at::date,game_id,count(*) from public.downloads group by created_at::date,game_id on conflict(day,game_id) do update set downloads=public.game_discovery_daily.downloads+excluded.downloads;
insert into public.game_discovery_totals(game_id,views,downloads) select g.id,coalesce(v.n,0),coalesce(d.n,0) from public.games g left join (select game_id,count(*) n from public.game_views group by game_id) v on v.game_id=g.id left join (select game_id,count(*) n from public.downloads group by game_id) d on d.game_id=g.id on conflict(game_id) do update set views=excluded.views,downloads=excluded.downloads;

create or replace function public.track_video_discovery_metric() returns trigger language plpgsql security definer set search_path='' as $$
declare item_id uuid; day_value date; delta bigint; metric text; event_data jsonb;
begin
 event_data:=case when tg_op='DELETE' then to_jsonb(old) else to_jsonb(new) end;
 item_id:=(event_data->>'video_id')::uuid;
 day_value:=coalesce((event_data->>'viewed_at')::timestamptz,(event_data->>'created_at')::timestamptz)::date;
 delta:=case when tg_op='DELETE' then -1 else 1 end;
 metric:=case when tg_table_name='video_views' then 'views' when tg_table_name='video_likes' then 'likes' else 'comments' end;
 insert into public.video_discovery_daily(day,video_id,views,likes,comments) values(day_value,item_id,case when metric='views' then delta else 0 end,case when metric='likes' then delta else 0 end,case when metric='comments' then delta else 0 end)
 on conflict(day,video_id) do update set views=greatest(0,public.video_discovery_daily.views+excluded.views),likes=greatest(0,public.video_discovery_daily.likes+excluded.likes),comments=greatest(0,public.video_discovery_daily.comments+excluded.comments);
 insert into public.video_discovery_totals(video_id,views,likes,comments) values(item_id,case when metric='views' then delta else 0 end,case when metric='likes' then delta else 0 end,case when metric='comments' then delta else 0 end)
 on conflict(video_id) do update set views=greatest(0,public.video_discovery_totals.views+excluded.views),likes=greatest(0,public.video_discovery_totals.likes+excluded.likes),comments=greatest(0,public.video_discovery_totals.comments+excluded.comments);
 if tg_op='DELETE' then return old; end if; return new;
end $$;
create or replace function public.track_game_discovery_metric() returns trigger language plpgsql security definer set search_path='' as $$
declare item_id uuid; day_value date; delta bigint; metric text; event_data jsonb;
begin
 event_data:=case when tg_op='DELETE' then to_jsonb(old) else to_jsonb(new) end;
 item_id:=(event_data->>'game_id')::uuid; day_value:=coalesce((event_data->>'viewed_at')::timestamptz,(event_data->>'created_at')::timestamptz)::date;
 metric:=case when tg_table_name='game_views' then 'views' else 'downloads' end; delta:=case when tg_op='DELETE' then -1 else 1 end;
 insert into public.game_discovery_daily(day,game_id,views,downloads) values(day_value,item_id,case when metric='views' then delta else 0 end,case when metric='downloads' then delta else 0 end)
 on conflict(day,game_id) do update set views=greatest(0,public.game_discovery_daily.views+excluded.views),downloads=greatest(0,public.game_discovery_daily.downloads+excluded.downloads);
 insert into public.game_discovery_totals(game_id,views,downloads) values(item_id,case when metric='views' then delta else 0 end,case when metric='downloads' then delta else 0 end)
 on conflict(game_id) do update set views=greatest(0,public.game_discovery_totals.views+excluded.views),downloads=greatest(0,public.game_discovery_totals.downloads+excluded.downloads);
 if tg_op='DELETE' then return old; end if; return new;
end $$;
revoke all on function public.track_video_discovery_metric() from public;
revoke all on function public.track_game_discovery_metric() from public;
create trigger video_views_metrics after insert or delete on public.video_views for each row execute function public.track_video_discovery_metric();
create trigger video_likes_metrics after insert or delete on public.video_likes for each row execute function public.track_video_discovery_metric();
create trigger video_comments_metrics after insert or delete on public.video_comments for each row execute function public.track_video_discovery_metric();
create trigger game_views_metrics after insert or delete on public.game_views for each row execute function public.track_game_discovery_metric();
create trigger game_downloads_metrics after insert or delete on public.downloads for each row execute function public.track_game_discovery_metric();

-- Replace the all-content scan with top lifetime candidates plus candidates with recent activity.
drop function public.get_discovery_ranking(text,text,text,integer);
create function public.get_discovery_ranking(content_kind text, ranking_metric text, ranking_period text, result_limit integer default 24)
returns table(kind text,id uuid,slug text,title text,published_at timestamptz,image_url text,category text,genre text,platform text,views bigint,likes bigint,comments bigint,downloads bigint,activity bigint,trending_score double precision)
language sql stable security definer set search_path='' as $$
with bounds as (select case ranking_period when 'today' then current_date when 'week' then current_date-7 when 'month' then current_date-30 when 'all' then '-infinity'::date else current_date-7 end since),
vc as (select video_id id from (select video_id from public.video_discovery_totals where ranking_metric<>'likes' order by views desc limit 250) by_views
 union select video_id id from (select video_id from public.video_discovery_totals where ranking_metric='likes' order by likes desc limit 250) by_likes
 union select id from (select video_id id,sum(views+likes+comments) n from public.video_discovery_daily,bounds where ranking_period<>'all' and day>=bounds.since group by video_id order by n desc limit 250) recent
 union select id from (select id from public.videos where status='published' order by published_at desc nulls last limit 100) latest),
gc as (select game_id id from (select game_id from public.game_discovery_totals where ranking_metric<>'downloads' order by views desc limit 250) by_views
 union select game_id id from (select game_id from public.game_discovery_totals where ranking_metric='downloads' order by downloads desc limit 250) by_downloads
 union select id from (select game_id id,sum(views+downloads) n from public.game_discovery_daily,bounds where ranking_period<>'all' and day>=bounds.since group by game_id order by n desc limit 250) recent
 union select id from (select id from public.games where status='published' order by published_at desc nulls last limit 100) latest),
vm as (select d.video_id id,sum(d.views)::bigint views,sum(d.likes)::bigint likes,sum(d.comments)::bigint comments,sum(case when d.day>=current_date then d.views+d.likes+d.comments else 0 end)::bigint activity from public.video_discovery_daily d,bounds where d.video_id in(select id from vc) and d.day>=case when ranking_period='all' then current_date else bounds.since end group by d.video_id),
gm as (select d.game_id id,sum(d.views)::bigint views,sum(d.downloads)::bigint downloads,sum(case when d.day>=current_date then d.views+d.downloads else 0 end)::bigint activity from public.game_discovery_daily d,bounds where d.game_id in(select id from gc) and d.day>=case when ranking_period='all' then current_date else bounds.since end group by d.game_id),
vr as(select 'video'::text kind,v.id,v.slug,v.title,v.published_at,v.thumbnail_url image_url,coalesce(c.name,'Video') category,null::text genre,null::text platform,case when ranking_period='all' then coalesce(t.views,0) else coalesce(m.views,0) end views,case when ranking_period='all' then coalesce(t.likes,0) else coalesce(m.likes,0) end likes,case when ranking_period='all' then coalesce(t.comments,0) else coalesce(m.comments,0) end comments,0::bigint downloads,coalesce(m.activity,0) activity,((ln(1+case when ranking_period='all' then coalesce(t.views,0) else coalesce(m.views,0) end)+2.5*ln(1+case when ranking_period='all' then coalesce(t.likes,0) else coalesce(m.likes,0) end)+3*ln(1+case when ranking_period='all' then coalesce(t.comments,0) else coalesce(m.comments,0) end)+1.5*ln(1+coalesce(m.activity,0)))*exp(-greatest(0,extract(epoch from(now()-coalesce(v.published_at,v.created_at)))/3600)/(24*9)))::double precision trending_score from vc join public.videos v on v.id=vc.id and v.status='published' left join vm m on m.id=v.id left join public.video_discovery_totals t on t.video_id=v.id left join public.categories c on c.id=v.category_id),
gr as(select 'game'::text kind,g.id,g.slug,g.title,g.published_at,g.thumbnail_url image_url,coalesce(c.name,g.genre,'Game') category,g.genre,coalesce(array_to_string(g.platforms,' '),g.platform) platform,case when ranking_period='all' then coalesce(t.views,0) else coalesce(m.views,0) end views,0::bigint likes,0::bigint comments,case when ranking_period='all' then coalesce(t.downloads,0) else coalesce(m.downloads,0) end downloads,coalesce(m.activity,0) activity,((ln(1+case when ranking_period='all' then coalesce(t.views,0) else coalesce(m.views,0) end)+ln(1+case when ranking_period='all' then coalesce(t.downloads,0) else coalesce(m.downloads,0) end))*exp(-greatest(0,extract(epoch from(now()-coalesce(g.published_at,g.created_at)))/3600)/(24*9)))::double precision trending_score from gc join public.games g on g.id=gc.id and g.status='published' left join gm m on m.id=g.id left join public.game_discovery_totals t on t.game_id=g.id left join public.categories c on c.id=g.category_id),
all_content as(select * from vr union all select * from gr)
select * from all_content a where content_kind='all' or a.kind=content_kind
order by case when ranking_metric='likes' then likes::double precision when ranking_metric='downloads' then downloads::double precision when ranking_metric='trending' then trending_score else views::double precision end desc,activity desc,title asc limit least(greatest(result_limit,1),48)
$$;
revoke all on function public.get_discovery_ranking(text,text,text,integer) from public;
grant execute on function public.get_discovery_ranking(text,text,text,integer) to anon,authenticated;

-- Search returns one extra row for pagination and avoids full result counts.
drop function public.search_discovery(text,integer,integer);
create function public.search_discovery(search_term text,result_limit integer default 24,result_offset integer default 0,content_kind text default 'all')
returns table(kind text,id uuid,slug text,title text,image_url text,category text,genre text,platform text,duration_seconds integer,published_at timestamptz,match_rank integer)
language sql stable security definer set search_path='' as $$
with q as(select left(trim(regexp_replace(replace(coalesce(search_term,''),chr(92),' '),'[<>%_]', ' ', 'g')),100) term),
v as(select 'video'::text kind,x.id,x.slug,x.title,x.thumbnail_url image_url,coalesce(c.name,'Video') category,null::text genre,null::text platform,x.duration_seconds,x.published_at,(case when lower(x.title)=lower(q.term) then 10 when x.title ilike q.term||'%' then 8 when x.title ilike '%'||q.term||'%' then 6 else 0 end+case when c.name ilike '%'||q.term||'%' then 4 else 0 end)::integer rank from public.videos x left join public.categories c on c.id=x.category_id,q where x.status='published' and q.term<>'' and (x.title ilike '%'||q.term||'%' or c.name ilike '%'||q.term||'%')),
g as(select 'game'::text kind,x.id,x.slug,x.title,x.thumbnail_url image_url,coalesce(c.name,x.genre,'Game') category,x.genre,coalesce(array_to_string(x.platforms,' '),x.platform) platform,null::integer duration_seconds,x.published_at,(case when lower(x.title)=lower(q.term) then 10 when x.title ilike q.term||'%' then 8 when x.title ilike '%'||q.term||'%' then 6 else 0 end+case when coalesce(c.name,x.genre) ilike '%'||q.term||'%' then 4 else 0 end+case when coalesce(array_to_string(x.platforms,' '),x.platform) ilike '%'||q.term||'%' then 2 else 0 end)::integer rank from public.games x left join public.categories c on c.id=x.category_id,q where x.status='published' and q.term<>'' and (x.title ilike '%'||q.term||'%' or c.name ilike '%'||q.term||'%' or x.genre ilike '%'||q.term||'%' or x.platform ilike '%'||q.term||'%' or array_to_string(x.platforms,' ') ilike '%'||q.term||'%'))
select * from(select * from v union all select * from g) r where content_kind='all' or (content_kind='video' and kind='video') or (content_kind='game' and kind='game') order by rank desc,title asc limit least(greatest(result_limit,1)+1,49) offset greatest(result_offset,0)
$$;
revoke all on function public.search_discovery(text,integer,integer,text) from public;
grant execute on function public.search_discovery(text,integer,integer,text) to anon,authenticated;

create or replace function public.search_categories(search_term text,result_limit integer default 24,result_offset integer default 0)
returns table(id uuid,name text,slug text) language sql stable security definer set search_path='' as $$
select c.id,c.name,c.slug from public.categories c where c.is_active and c.name ilike '%'||left(trim(replace(replace(replace(coalesce(search_term,''),chr(92),' '),'%',' '),'_',' ')),100)||'%' order by c.name limit least(greatest(result_limit,1)+1,49) offset greatest(result_offset,0)
$$;
revoke all on function public.search_categories(text,integer,integer) from public;
grant execute on function public.search_categories(text,integer,integer) to anon,authenticated;

create or replace function public.get_video_card_metrics(video_ids uuid[])
returns table(video_id uuid,views bigint) language sql stable security definer set search_path='' as $$
 select t.video_id,t.views from public.video_discovery_totals t join public.videos v on v.id=t.video_id and v.status='published' where cardinality(coalesce(video_ids,'{}'::uuid[])) between 1 and 48 and t.video_id=any(video_ids) limit 48
$$;
revoke all on function public.get_video_card_metrics(uuid[]) from public;
grant execute on function public.get_video_card_metrics(uuid[]) to anon,authenticated;
