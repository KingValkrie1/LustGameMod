create extension if not exists pgcrypto with schema extensions;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username ~ '^[a-zA-Z0-9_]{3,30}$'),
  display_name text,
  avatar_url text,
  bio text,
  role text not null default 'user' check (role in ('user','admin')),
  status text not null default 'active' check (status in ('active','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.categories (
  id uuid primary key default gen_random_uuid(), name text not null, slug text not null unique,
  kind text not null default 'both' check (kind in ('video','game','both')),
  is_active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.videos (
  id uuid primary key default gen_random_uuid(), author_id uuid not null references public.profiles(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null, title text not null, slug text not null unique,
  description text, video_url text not null, thumbnail_url text, duration_seconds integer check (duration_seconds is null or duration_seconds >= 0),
  status text not null default 'draft' check (status in ('draft','published','archived')), published_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.games (
  id uuid primary key default gen_random_uuid(), author_id uuid not null references public.profiles(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null, title text not null, slug text not null unique,
  description text, game_url text not null, download_url text, thumbnail_url text, status text not null default 'draft' check (status in ('draft','published','archived')),
  published_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.video_likes (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  video_id uuid not null references public.videos(id) on delete cascade, created_at timestamptz not null default now(), unique(user_id, video_id)
);
create table public.video_comments (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  video_id uuid not null references public.videos(id) on delete cascade, body text not null check (length(body) between 1 and 10000),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.comment_likes (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  comment_id uuid not null references public.video_comments(id) on delete cascade, created_at timestamptz not null default now(), unique(user_id, comment_id)
);
create table public.comment_replies (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  comment_id uuid not null references public.video_comments(id) on delete cascade, body text not null check (length(body) between 1 and 10000),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.bookmarks (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  video_id uuid not null references public.videos(id) on delete cascade, created_at timestamptz not null default now(), unique(user_id, video_id)
);
create table public.watch_history (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  video_id uuid not null references public.videos(id) on delete cascade, watched_at timestamptz not null default now(),
  progress_seconds integer not null default 0 check (progress_seconds >= 0), unique(user_id, video_id)
);
create table public.downloads (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  game_id uuid not null references public.games(id) on delete cascade, created_at timestamptz not null default now()
);
create table public.video_views (
  id uuid primary key default gen_random_uuid(), user_id uuid references public.profiles(id) on delete set null,
  video_id uuid not null references public.videos(id) on delete cascade, viewed_at timestamptz not null default now()
);
create table public.notifications (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null, kind text not null, entity_id uuid, read_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.reports (
  id uuid primary key default gen_random_uuid(), reporter_id uuid not null references public.profiles(id) on delete cascade,
  video_id uuid references public.videos(id) on delete cascade, comment_id uuid references public.video_comments(id) on delete cascade,
  reason text not null, details text, status text not null default 'open' check (status in ('open','reviewed','dismissed')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  check (video_id is not null or comment_id is not null)
);
create table public.follows (
  id uuid primary key default gen_random_uuid(), follower_id uuid not null references public.profiles(id) on delete cascade,
  followed_id uuid not null references public.profiles(id) on delete cascade, created_at timestamptz not null default now(),
  unique(follower_id, followed_id), check (follower_id <> followed_id)
);

create index videos_status_published_idx on public.videos(status, published_at desc);
create index videos_category_published_idx on public.videos(category_id, published_at desc);
create index videos_author_created_idx on public.videos(author_id, created_at desc);
create index games_status_published_idx on public.games(status, published_at desc);
create index games_category_published_idx on public.games(category_id, published_at desc);
create index games_author_created_idx on public.games(author_id, created_at desc);
create index video_likes_video_created_idx on public.video_likes(video_id, created_at desc);
create index video_comments_video_created_idx on public.video_comments(video_id, created_at desc);
create index video_comments_user_created_idx on public.video_comments(user_id, created_at desc);
create index comment_likes_comment_idx on public.comment_likes(comment_id);
create index comment_replies_comment_created_idx on public.comment_replies(comment_id, created_at);
create index bookmarks_user_created_idx on public.bookmarks(user_id, created_at desc);
create index watch_history_user_watched_idx on public.watch_history(user_id, watched_at desc);
create index downloads_user_created_idx on public.downloads(user_id, created_at desc);
create index video_views_video_viewed_idx on public.video_views(video_id, viewed_at desc);
create index notifications_user_created_idx on public.notifications(user_id, created_at desc);
create index reports_status_created_idx on public.reports(status, created_at desc);
create index follows_followed_created_idx on public.follows(followed_id, created_at desc);

create function public.touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end; $$;
create trigger profiles_touch before update on public.profiles for each row execute function public.touch_updated_at();
create trigger categories_touch before update on public.categories for each row execute function public.touch_updated_at();
create trigger videos_touch before update on public.videos for each row execute function public.touch_updated_at();
create trigger games_touch before update on public.games for each row execute function public.touch_updated_at();
create trigger video_comments_touch before update on public.video_comments for each row execute function public.touch_updated_at();
create trigger comment_replies_touch before update on public.comment_replies for each row execute function public.touch_updated_at();
create trigger reports_touch before update on public.reports for each row execute function public.touch_updated_at();
