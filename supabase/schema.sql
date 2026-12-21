create table if not exists public.rooms (
  id text primary key,
  code text not null,
  host_pseudo text,
  created_at timestamptz default now()
);

alter table public.rooms enable row level security;

create policy "rooms_anon_all" on public.rooms
for all to anon using (true) with check (true);
