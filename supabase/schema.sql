-- Botic: baza de date pentru sincronizarea familiei.
-- Rulează tot fișierul o singură dată în Supabase → SQL Editor → New query → Run.

create extension if not exists pgcrypto;

create table if not exists public.pets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  species text default 'Câine',
  breed text default '',
  sex text default 'M',
  birth date,
  weight text default '',
  chip text default '',
  photo text default '',
  created_by uuid not null default auth.uid(),
  created_at timestamptz not null default now()
);

create table if not exists public.members (
  pet_id uuid not null references public.pets(id) on delete cascade,
  user_id uuid not null,
  name text not null,
  role text not null default 'familie',
  joined_at timestamptz not null default now(),
  primary key (pet_id, user_id)
);

create table if not exists public.tracks (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  type text not null check (type in ('vaccin','intern','extern','trat')),
  product text not null,
  days int not null check (days > 0)
);

create table if not exists public.records (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  track uuid references public.tracks(id) on delete set null,
  type text not null check (type in ('vaccin','intern','extern','trat')),
  product text not null,
  date date not null,
  lot text default '',
  vet text default '',
  note text default '',
  src text default 'manual',
  by uuid not null default auth.uid(),
  by_name text default '',
  at text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.invites (
  code text primary key,
  pet_id uuid not null references public.pets(id) on delete cascade,
  role text not null default 'familie',
  created_by uuid not null default auth.uid(),
  expires_at timestamptz not null default now() + interval '7 days'
);

create index if not exists records_pet_idx on public.records(pet_id, date desc);
create index if not exists tracks_pet_idx on public.tracks(pet_id);

-- Cine e în familia unui animal (folosită de regulile de acces).
create or replace function public.is_member(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from members where pet_id = p and user_id = auth.uid());
$$;

-- Creează animalul și te pune administrator.
create or replace function public.create_pet(p jsonb, my_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into pets(name, species, breed, sex, birth, weight, chip, photo, created_by)
  values (p->>'name', coalesce(p->>'species','Câine'), coalesce(p->>'breed',''), coalesce(p->>'sex','M'),
          nullif(p->>'birth','')::date, coalesce(p->>'weight',''), coalesce(p->>'chip',''), coalesce(p->>'photo',''), auth.uid())
  returning id into new_id;
  insert into members(pet_id, user_id, name, role) values (new_id, auth.uid(), my_name, 'administrator');
  return new_id;
end $$;

-- Intră în familie cu un cod de invitație.
create or replace function public.join_pet(invite_code text, my_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare inv invites;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select * into inv from invites where code = upper(trim(invite_code)) and expires_at > now();
  if inv is null then raise exception 'cod invalid sau expirat'; end if;
  insert into members(pet_id, user_id, name, role) values (inv.pet_id, auth.uid(), my_name, inv.role)
  on conflict (pet_id, user_id) do update set name = excluded.name;
  return inv.pet_id;
end $$;

alter table public.pets enable row level security;
alter table public.members enable row level security;
alter table public.tracks enable row level security;
alter table public.records enable row level security;
alter table public.invites enable row level security;

drop policy if exists pets_rw on public.pets;
create policy pets_rw on public.pets for select using (public.is_member(id));
drop policy if exists pets_up on public.pets;
create policy pets_up on public.pets for update using (public.is_member(id));

drop policy if exists members_r on public.members;
create policy members_r on public.members for select using (public.is_member(pet_id));
drop policy if exists members_self on public.members;
create policy members_self on public.members for update using (user_id = auth.uid());

drop policy if exists tracks_all on public.tracks;
create policy tracks_all on public.tracks for all using (public.is_member(pet_id)) with check (public.is_member(pet_id));

drop policy if exists records_all on public.records;
create policy records_all on public.records for all using (public.is_member(pet_id)) with check (public.is_member(pet_id));

drop policy if exists invites_ins on public.invites;
create policy invites_ins on public.invites for insert with check (public.is_member(pet_id) and created_by = auth.uid());
drop policy if exists invites_r on public.invites;
create policy invites_r on public.invites for select using (public.is_member(pet_id));

grant execute on function public.create_pet(jsonb, text) to authenticated;
grant execute on function public.join_pet(text, text) to authenticated;

-- Actualizări live între telefoane.
do $$ begin
  begin alter publication supabase_realtime add table public.records; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.tracks; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.pets; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.members; exception when duplicate_object then null; end;
end $$;
