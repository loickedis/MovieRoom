create table if not exists public.rooms (
  id text primary key,
  code text not null,
  host_pseudo text,
  created_at timestamptz default now()
);

alter table public.rooms enable row level security;

create policy "rooms_anon_all" on public.rooms
for all to anon using (true) with check (true);

insert into storage.buckets (id, name, public)
values ('videos', 'videos', true)
on conflict (id) do nothing;

create policy "videos_anon_insert" on storage.objects
for insert to anon with check (bucket_id = 'videos');

create policy "videos_anon_select" on storage.objects
for select to anon using (bucket_id = 'videos');
