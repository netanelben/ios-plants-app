-- Planet v1 schema: per-user profiles, plants, and private plant photos.
-- Applied with: scripts/apply-migrations.sh (reads gitignored .env)

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Profiles (1:1 with auth.users)
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  language text not null default 'en' check (language in ('en', 'he')),
  has_house_cat boolean not null default false,
  updated_at timestamptz not null default now()
);

create table public.plants (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade default auth.uid(),
  nickname text not null default '',
  common_name text not null default '',
  scientific_name text not null default '',
  watering_interval_days integer not null default 7 check (watering_interval_days >= 1),
  last_watered_at timestamptz,
  next_watering_at timestamptz not null,
  light text not null default '',
  humidity text not null default '',
  temperature_range_c text not null default '',
  fertilizer text not null default '',
  toxic_to_pets boolean not null default true,
  care_tips text[] not null default '{}',
  common_problems text[] not null default '{}',
  created_at timestamptz not null default now(),
  confidence double precision not null default 0,
  is_houseplant boolean not null default true,
  light_level text,
  humidity_level text,
  photo_path text
);

create index plants_user_id_created_at_idx
  on public.plants (user_id, created_at desc);

create index plants_user_id_next_watering_idx
  on public.plants (user_id, next_watering_at);

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id)
  values (new.id)
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute procedure public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.plants enable row level security;

create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using (auth.uid() = id);

create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check (auth.uid() = id);

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

create policy "plants_select_own"
  on public.plants for select
  to authenticated
  using (auth.uid() = user_id);

create policy "plants_insert_own"
  on public.plants for insert
  to authenticated
  with check (auth.uid() = user_id);

create policy "plants_update_own"
  on public.plants for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "plants_delete_own"
  on public.plants for delete
  to authenticated
  using (auth.uid() = user_id);

grant usage on schema public to anon, authenticated, service_role;
grant select, insert, update on table public.profiles to authenticated;
grant all on table public.profiles to service_role;
grant select, insert, update, delete on table public.plants to authenticated;
grant all on table public.plants to service_role;

-- ---------------------------------------------------------------------------
-- Storage: private plant photos at {user_id}/{plant_id}.jpg
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'plant-photos',
  'plant-photos',
  false,
  5242880,
  array['image/jpeg', 'image/jpg']
)
on conflict (id) do nothing;

create policy "plant_photos_select_own"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'plant-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "plant_photos_insert_own"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'plant-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "plant_photos_update_own"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'plant-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'plant-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "plant_photos_delete_own"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'plant-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
