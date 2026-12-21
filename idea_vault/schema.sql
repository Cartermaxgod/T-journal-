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

grant select, insert, update, delete on public.journal_entries to authenticated;

drop policy if exists "Users can read their own journal entries" on public.journal_entries;
create policy "Users can read their own journal entries"
on public.journal_entries for select to authenticated
using (auth.uid() = user_id);

drop policy if exists "Users can create their own journal entries" on public.journal_entries;
create policy "Users can create their own journal entries"
on public.journal_entries for insert to authenticated
with check (auth.uid() = user_id);

drop policy if exists "Users can update their own journal entries" on public.journal_entries;
create policy "Users can update their own journal entries"
on public.journal_entries for update to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users can delete their own journal entries" on public.journal_entries;
create policy "Users can delete their own journal entries"
on public.journal_entries for delete to authenticated
using (auth.uid() = user_id);

create index if not exists journal_entries_user_created_idx
on public.journal_entries(user_id, created_at desc);


-- Private screenshot/proof attachments for journal entries.
create table if not exists public.journal_attachments (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.journal_entries(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  storage_path text not null unique,
  file_name text not null,
  mime_type text not null,
  size_bytes bigint not null check (size_bytes > 0 and size_bytes <= 10485760),
  created_at timestamptz not null default now()
);

create index if not exists journal_attachments_entry_created_idx
on public.journal_attachments(entry_id, created_at asc);

alter table public.journal_attachments enable row level security;

grant select, insert, delete on public.journal_attachments to authenticated;

drop policy if exists "Users can read their own journal attachments" on public.journal_attachments;
create policy "Users can read their own journal attachments"
on public.journal_attachments for select to authenticated
using (
  auth.uid() = user_id
  and exists (
    select 1 from public.journal_entries e
    where e.id = entry_id and e.user_id = auth.uid()
  )
);

drop policy if exists "Users can add attachments to their own journal entries" on public.journal_attachments;
create policy "Users can add attachments to their own journal entries"
on public.journal_attachments for insert to authenticated
with check (
  auth.uid() = user_id
  and exists (
    select 1 from public.journal_entries e
    where e.id = entry_id and e.user_id = auth.uid()
  )
);

drop policy if exists "Users can delete their own journal attachments" on public.journal_attachments;
create policy "Users can delete their own journal attachments"
on public.journal_attachments for delete to authenticated
using (
  auth.uid() = user_id
  and exists (
    select 1 from public.journal_entries e
    where e.id = entry_id and e.user_id = auth.uid()
  )
);

-- Create a private bucket. Screenshot files are never publicly readable.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'journal-proofs',
  'journal-proofs',
  false,
  10485760,
  array['image/png','image/jpeg','image/webp','image/gif']
)
on conflict (id) do update
set public = false,
    file_size_limit = 10485760,
    allowed_mime_types = array['image/png','image/jpeg','image/webp','image/gif'];

-- The storage object path format is: <user UUID>/<entry UUID>/<filename>.
-- Every operation checks ownership of the referenced journal entry.
drop policy if exists "Users can view proof files for their own entries" on storage.objects;
create policy "Users can view proof files for their own entries"
on storage.objects for select to authenticated
using (
  bucket_id = 'journal-proofs'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.journal_entries e
    where e.id::text = (storage.foldername(name))[2]
      and e.user_id = auth.uid()
  )
);

drop policy if exists "Users can upload proof files to their own entries" on storage.objects;
create policy "Users can upload proof files to their own entries"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'journal-proofs'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.journal_entries e
    where e.id::text = (storage.foldername(name))[2]
      and e.user_id = auth.uid()
  )
);

drop policy if exists "Users can delete proof files from their own entries" on storage.objects;
create policy "Users can delete proof files from their own entries"
on storage.objects for delete to authenticated
using (
  bucket_id = 'journal-proofs'
  and (storage.foldername(name))[1] = auth.uid()::text
  and exists (
    select 1 from public.journal_entries e
    where e.id::text = (storage.foldername(name))[2]
      and e.user_id = auth.uid()
  )
);


-- Enable live updates across signed-in devices.
-- Supabase Realtime only publishes changes from tables added to this publication.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'journal_entries'
  ) then
    alter publication supabase_realtime add table public.journal_entries;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'journal_attachments'
  ) then
    alter publication supabase_realtime add table public.journal_attachments;
  end if;
end $$;
