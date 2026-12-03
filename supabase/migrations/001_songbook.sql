begin;

create schema if not exists mychord_private;

create table mychord_private.members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('editor', 'admin'))
);
alter table mychord_private.members enable row level security;
create unique index members_single_admin on mychord_private.members (role)
  where role = 'admin';
revoke all on schema mychord_private from public, anon, authenticated;
revoke all on mychord_private.members from public, anon, authenticated;

create table public.songs (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) between 1 and 160),
  artist text not null check (length(trim(artist)) between 1 and 160),
  original_key text not null check (original_key ~ '^[A-G][#b]?m?$'),
  chart text not null check (length(trim(chart)) between 1 and 50000),
  revision integer not null default 1
);

-- A linked Google account must also be using an OAuth session. Enable
-- Google as the sole OAuth provider in the project's Auth settings.
create function public.songbook_role() returns text
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select m.role from mychord_private.members m
    where m.user_id = (select auth.uid())
      and exists (select 1 from auth.identities i
                  where i.user_id = m.user_id and i.provider = 'google')
      and exists (select 1 from jsonb_array_elements(
        coalesce(auth.jwt()->'amr', '[]'::jsonb)
      ) entry where entry->>'method' = 'oauth')
  ), 'viewer');
$$;
revoke all on function public.songbook_role() from public, anon;
grant execute on function public.songbook_role() to authenticated;

alter table public.songs enable row level security;
revoke all on public.songs from public, anon, authenticated;
grant select on public.songs to anon, authenticated;
grant insert (id, title, artist, original_key, chart),
      update (title, artist, original_key, chart) on public.songs to authenticated;

create policy read_songs on public.songs for select to anon, authenticated
  using (true);
create policy add_songs on public.songs for insert to authenticated
  with check ((select public.songbook_role()) in ('editor', 'admin'));
create policy edit_songs on public.songs for update to authenticated
  using ((select public.songbook_role()) in ('editor', 'admin'))
  with check ((select public.songbook_role()) in ('editor', 'admin'));

create function mychord_private.bump_revision() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.revision := old.revision + 1;
  return new;
end;
$$;
create trigger revise_song before update on public.songs
  for each row execute function mychord_private.bump_revision();

create function public.set_songbook_editor(member_email text, enabled boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare
  target_id uuid;
begin
  if public.songbook_role() <> 'admin' then
    raise exception 'Admin access required' using errcode = '42501';
  end if;
  select u.id into strict target_id from auth.users u
    where lower(u.email) = lower(trim(member_email))
    and exists (select 1 from auth.identities i
      where i.user_id = u.id and i.provider = 'google');
  if target_id = auth.uid() then
    raise exception 'Admin role is protected';
  end if;
  if enabled then
    insert into mychord_private.members (user_id, role) values (target_id, 'editor')
      on conflict (user_id) do nothing;
  else
    delete from mychord_private.members where user_id = target_id and role = 'editor';
  end if;
exception when no_data_found then
  raise exception 'Google user not found' using errcode = 'P0002';
end;
$$;
revoke all on function public.set_songbook_editor(text, boolean) from public, anon;
grant execute on function public.set_songbook_editor(text, boolean) to authenticated;
commit;
