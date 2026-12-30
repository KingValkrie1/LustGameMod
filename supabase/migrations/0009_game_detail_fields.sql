alter table public.games
  add column if not exists screenshots text[] not null default '{}',
  add column if not exists version text,
  add column if not exists file_size text,
  add column if not exists developer text,
  add column if not exists publisher text,
  add column if not exists release_date date;

alter table public.games
  add constraint games_screenshots_limit check (cardinality(screenshots) <= 4);
