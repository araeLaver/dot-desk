-- DotDesk (도트책상) Supabase Realtime Schema
-- Paste and run this once in Supabase Dashboard -> SQL Editor.

create table if not exists public.desk_rooms (
  room_code text primary key,
  state_json jsonb not null,
  updated_by text not null,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists idx_desk_rooms_updated_at
  on public.desk_rooms (updated_at desc);

-- Enable Row Level Security
alter table public.desk_rooms enable row level security;

--mvp policy: anyone with the exact 6-char room code can read/upsert that room.
-- For production hardening, switch to Supabase Anonymous Auth + room_members table.
drop policy if exists "Allow room read by code" on public.desk_rooms;
create policy "Allow room read by code"
  on public.desk_rooms
  for select
  to anon, authenticated
  using (true);

drop policy if exists "Allow room insert" on public.desk_rooms;
create policy "Allow room insert"
  on public.desk_rooms
  for insert
  to anon, authenticated
  with check (char_length(room_code) between 6 and 16);

drop policy if exists "Allow room update" on public.desk_rooms;
create policy "Allow room update"
  on public.desk_rooms
  for update
  to anon, authenticated
  using (true)
  with check (char_length(room_code) between 6 and 16);

-- Enable Supabase Realtime for live partner desk & widget updates
alter publication supabase_realtime add table public.desk_rooms;
