-- "Avidya" - Database Schema Setup
-- Run this in the Supabase SQL Editor to configure your backend database.

-- 1. PROFILES TABLE
-- Store user profile metadata synced with Supabase auth users.
create table public.profiles (
  id uuid references auth.users on delete cascade primary key,
  updated_at timestamp with time zone default now() not null,
  display_name text
);

-- Enable Row Level Security (RLS)
alter table public.profiles enable row level security;

create policy "Users can view their own profile" 
  on public.profiles for select 
  using (auth.uid() = id);

create policy "Users can update their own profile" 
  on public.profiles for update 
  using (auth.uid() = id);

-- 2. NEW USER TRIGGER
-- Automatically create a profile when a new user signs up via Google or Email.
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id, 
    coalesce(
      new.raw_user_meta_data->>'name', 
      new.raw_user_meta_data->>'full_name', 
      split_part(new.email, '@', 1)
    )
  );
  return new;
end;
$$ language plpgsql security definer;

create or replace trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- 3. TOPICS TABLE
-- Stores curated learning topics per user.
create table public.topics (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete cascade not null,
  name text not null,
  created_at timestamp with time zone default now() not null,
  unique (user_id, name)
);

-- Enable RLS for topics
alter table public.topics enable row level security;

create policy "Users can select their own topics" 
  on public.topics for select 
  using (auth.uid() = user_id);

create policy "Users can insert their own topics" 
  on public.topics for insert 
  with check (auth.uid() = user_id);

create policy "Users can delete their own topics" 
  on public.topics for delete 
  using (auth.uid() = user_id);

-- 4. CONSUMED TILES TABLE
-- Tracks which card tiles have been read by which users to exclude them from future feeds.
create table public.consumed_tiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete cascade not null,
  topic_id uuid references public.topics(id) on delete cascade not null,
  tile_id text not null,
  consumed_at timestamp with time zone default now() not null,
  unique (user_id, tile_id)
);

-- Enable RLS for consumed_tiles
alter table public.consumed_tiles enable row level security;

create policy "Users can select their own consumed tiles" 
  on public.consumed_tiles for select 
  using (auth.uid() = user_id);

create policy "Users can insert their own consumed tiles" 
  on public.consumed_tiles for insert 
  with check (auth.uid() = user_id);

create policy "Users can delete their own consumed tiles" 
  on public.consumed_tiles for delete 
  using (auth.uid() = user_id);
