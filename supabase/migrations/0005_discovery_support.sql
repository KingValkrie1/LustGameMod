alter table public.games add column if not exists genre text;
alter table public.games add column if not exists platform text;
alter table public.games add column if not exists platforms text[] not null default '{}';
create index if not exists games_genre_published_idx on public.games(genre, published_at desc) where status = 'published';
create index if not exists games_platforms_published_idx on public.games using gin(platforms) where status = 'published';
create table if not exists public.game_views (
 id uuid primary key default gen_random_uuid(), user_id uuid references public.profiles(id) on delete set null,
 game_id uuid not null references public.games(id) on delete cascade, viewed_at timestamptz not null default now()
);
create index if not exists game_views_game_viewed_idx on public.game_views(game_id, viewed_at desc);
create index if not exists game_views_user_viewed_idx on public.game_views(user_id, viewed_at desc);
alter table public.game_views enable row level security;
create policy "published game views insert" on public.game_views for insert to anon, authenticated with check ((user_id is null or user_id = (select auth.uid())) and exists (select 1 from public.games g where g.id = game_id and g.status = 'published'));
create policy "game views owner read" on public.game_views for select to authenticated using (user_id = (select auth.uid()) or (select public.is_admin()));
