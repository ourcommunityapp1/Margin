-- People who gave only a first name when they set up (the app's first-run screen asks for a first name only) never got a
-- profile, so nobody could find them in search (Dec 5, 2026: two of six accounts). A last name is now optional:
-- - the profile can be made with a first name alone; it shows as "Nick" instead of "Nick W.";
-- - the auto profile is made for them (same rules otherwise: adults only, new accounts only, never after a deletion);
-- - saving a profile needs a first name, not a last name;
-- - the accounts missed so far get their profile now, as they would have on their first day.

alter table public.heir_profiles drop constraint if exists heir_profiles_last_name_check;
alter table public.heir_profiles add constraint heir_profiles_last_name_check check (char_length(btrim(last_name)) <= 40);

create or replace function public.heir_display(p public.heir_profiles, show_full boolean) returns text
language sql immutable as $$
  select case
    when btrim(coalesce(p.last_name, '')) = '' then p.first_name
    when show_full then p.first_name || ' ' || p.last_name
    else p.first_name || ' ' || upper(left(p.last_name, 1)) || '.' end
$$;

-- The rules of the auto profile, for one account. Not callable by anyone: heir_profile_auto (the person themselves) and
-- the one-time catch-up below use it.
create or replace function public.heir_profile_make(me uuid) returns boolean
language plpgsql security definer set search_path = public, extensions, auth as $$
declare
  created timestamptz; mem record; clean text; first text; last text; base text; uname text; i integer := 0;
begin
  if me is null then return false; end if;
  if exists (select 1 from public.heir_profiles where user_id = me) then return false; end if;
  if exists (select 1 from public.heir_profile_declined where user_id = me) then return false; end if;
  select created_at into created from auth.users where id = me;
  if created is null or created < timestamptz '2026-11-25 04:00:00+00' then return false; end if;
  select m.id, m.name into mem from public.heir_members m join public.heir_households h on h.id = m.household_id
    where h.owner_id = me and m.track = 'adult' and m.deleted_at is null order by m.created_at limit 1;
  if mem.id is null then return false; end if;
  clean := btrim(regexp_replace(coalesce(mem.name, ''), '\s+', ' ', 'g'));
  first := left(split_part(clean, ' ', 1), 40);
  last := left(btrim(substr(clean, char_length(split_part(clean, ' ', 1)) + 1)), 40);
  if first = '' then return false; end if;
  -- A username from the name ("landonw", or "nick" with a first name only), then with digits until one is free.
  base := regexp_replace(lower(first), '[^a-z]', '', 'g') || left(regexp_replace(lower(last), '[^a-z]', '', 'g'), 1);
  if char_length(base) < 3 then base := base || 'kz'; end if;
  if base !~ '^[a-z]' then base := 'kz' || base; end if;
  base := left(base, 14);
  uname := base;
  loop
    if public.heir_username_ok(uname) is null and not exists (select 1 from public.heir_profiles where username = uname::extensions.citext) then
      begin
        insert into public.heir_profiles (user_id, member_id, username, first_name, last_name, discoverable, fof_visible, age_confirmed_at)
        values (me, mem.id, uname, first, last, true, true, now());
        return true;
      exception when unique_violation then
        if exists (select 1 from public.heir_profiles where user_id = me) then return false; end if;
      end;
    end if;
    i := i + 1;
    if i > 30 then return false; end if;
    uname := base || (1000 + floor(random() * 9000))::int;
  end loop;
end $$;
revoke all on function public.heir_profile_make(uuid) from public, anon, authenticated;

create or replace function public.heir_profile_auto() returns boolean
language plpgsql security definer set search_path = public, extensions, auth as $$
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  return public.heir_profile_make(auth.uid());
end $$;
revoke all on function public.heir_profile_auto() from public, anon;
grant execute on function public.heir_profile_auto() to authenticated;

-- Saving a profile: a first name is enough.
create or replace function public.heir_profile_save(p_first text, p_last text, p_username text, p_city text, p_region text, p_discoverable boolean, p_fof boolean, p_age_ok boolean)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'public', 'extensions'
as $function$
declare me uuid := auth.uid(); old public.heir_profiles; uname text := btrim(p_username); bad text; mem uuid; result public.heir_profiles;
begin
  if me is null then raise exception 'Sign in first.'; end if;
  select * into old from public.heir_profiles where user_id = me;
  if old.user_id is null and not coalesce(p_age_ok, false) then raise exception 'Confirm you are 13 or older to make a profile.'; end if;
  bad := public.heir_username_ok(uname);
  if bad is not null then raise exception '%', bad; end if;
  if char_length(btrim(coalesce(p_first, ''))) = 0 then raise exception 'Add your first name.'; end if;
  if old.user_id is not null and old.username <> uname::extensions.citext then
    if old.username_changed_at is not null and old.username_changed_at > now() - interval '30 days' then
      raise exception 'You can change your username once every 30 days.';
    end if;
  end if;
  if exists (select 1 from public.heir_profiles where username = uname::extensions.citext and user_id <> me) then raise exception 'That username is taken.'; end if;
  select m.id into mem from public.heir_members m join public.heir_households h on h.id = m.household_id
    where h.owner_id = me and m.track = 'adult' and m.deleted_at is null order by (m.id = old.member_id) desc nulls last, m.created_at limit 1;
  insert into public.heir_profiles (user_id, member_id, username, first_name, last_name, city, region, discoverable, fof_visible, age_confirmed_at, username_changed_at)
  values (me, mem, uname, btrim(p_first), btrim(coalesce(p_last, '')), nullif(btrim(coalesce(p_city, '')), ''), nullif(btrim(coalesce(p_region, '')), ''),
          coalesce(p_discoverable, true), coalesce(p_fof, true), now(), null)
  on conflict (user_id) do update set
    member_id = excluded.member_id, username = excluded.username, first_name = excluded.first_name, last_name = excluded.last_name,
    city = excluded.city, region = excluded.region, discoverable = excluded.discoverable, fof_visible = excluded.fof_visible, updated_at = now(),
    username_changed_at = case when public.heir_profiles.username <> excluded.username then now() else public.heir_profiles.username_changed_at end
  returning * into result;
  return jsonb_build_object('username', result.username, 'first_name', result.first_name, 'last_name', result.last_name, 'city', result.city,
    'region', result.region, 'discoverable', result.discoverable, 'fof_visible', result.fof_visible, 'friends_count', result.friends_count,
    'member_id', result.member_id, 'username_changed_at', result.username_changed_at);
exception when unique_violation then raise exception 'That username is taken.';
end $function$;

-- Catch up the accounts missed so far.
select public.heir_profile_make(u.id) from auth.users u where not exists (select 1 from public.heir_profiles p where p.user_id = u.id);
