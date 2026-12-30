-- Admin uses a clearer Hidden label for non-public content. Preserve existing archives.
alter table public.videos drop constraint if exists videos_status_check;
alter table public.games drop constraint if exists games_status_check;
update public.videos set status='hidden' where status='archived';
update public.games set status='hidden' where status='archived';
alter table public.videos add constraint videos_status_check check (status in ('draft','published','hidden'));
alter table public.games add constraint games_status_check check (status in ('draft','published','hidden'));
