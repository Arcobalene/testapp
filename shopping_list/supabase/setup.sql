-- Shopping List schema and policies for Supabase
-- Run in Supabase SQL editor

create extension if not exists pgcrypto;

create table if not exists public.shopping_items (
	id uuid primary key default gen_random_uuid(),
	title text not null,
	is_checked boolean not null default false,
	user_id uuid not null references auth.users(id) on delete cascade,
	created_at timestamptz not null default now()
);

alter table public.shopping_items enable row level security;

-- Enable realtime replication for this table
alter publication supabase_realtime add table public.shopping_items;

-- Allow owners to do everything with their rows
create policy if not exists "Enable read for owners"
	on public.shopping_items
	for select
	using (auth.uid() = user_id);

create policy if not exists "Enable insert for owners"
	on public.shopping_items
	for insert
	with check (auth.uid() = user_id);

create policy if not exists "Enable update for owners"
	on public.shopping_items
	for update
	using (auth.uid() = user_id);

create policy if not exists "Enable delete for owners"
	on public.shopping_items
	for delete
	using (auth.uid() = user_id);