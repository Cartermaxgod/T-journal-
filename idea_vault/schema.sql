-- Run this in Supabase SQL Editor.
create table if not exists public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  category text not null default 'General idea',
  body text not null,
  priority text not null default 'Just a thought',
  tags text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.journal_entries enable row level security;

create policy "Users can read their own journal entries"
on public.journal_entries for select to authenticated
using (auth.uid() = user_id);

create policy "Users can create their own journal entries"
on public.journal_entries for insert to authenticated
with check (auth.uid() = user_id);

create policy "Users can update their own journal entries"
on public.journal_entries for update to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "Users can delete their own journal entries"
on public.journal_entries for delete to authenticated
using (auth.uid() = user_id);

create index if not exists journal_entries_user_created_idx
on public.journal_entries(user_id, created_at desc);
