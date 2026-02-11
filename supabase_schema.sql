-- ============================================
-- RPG Task Tracker — Supabase Schema
-- Вставьте этот SQL в Supabase SQL Editor и выполните
-- ============================================

-- 1. Таблица профилей героев
create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  level int not null default 1,
  xp int not null default 0,
  hp int not null default 100,
  gold int not null default 0,
  created_at timestamptz not null default now()
);

-- 2. Таблица задач
create table if not exists public.tasks (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references auth.users on delete cascade not null,
  title text not null,
  difficulty text not null default 'easy' check (difficulty in ('easy', 'medium', 'hard')),
  is_completed bool not null default false,
  created_at timestamptz not null default now()
);

-- 3. Trigger: автоматически создаёт профиль при регистрации пользователя
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id)
  values (new.id);
  return new;
end;
$$ language plpgsql security definer;

-- Удаляем триггер если существует, чтобы избежать дубликатов
drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- 4. Row Level Security (RLS)

-- Включаем RLS
alter table public.profiles enable row level security;
alter table public.tasks enable row level security;

-- Политики для profiles
create policy "Users can view own profile"
  on public.profiles for select
  using (auth.uid() = id);

create policy "Users can update own profile"
  on public.profiles for update
  using (auth.uid() = id);

-- Политики для tasks
create policy "Users can view own tasks"
  on public.tasks for select
  using (auth.uid() = user_id);

create policy "Users can insert own tasks"
  on public.tasks for insert
  with check (auth.uid() = user_id);

create policy "Users can update own tasks"
  on public.tasks for update
  using (auth.uid() = user_id);

create policy "Users can delete own tasks"
  on public.tasks for delete
  using (auth.uid() = user_id);
