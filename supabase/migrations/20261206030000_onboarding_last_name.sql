-- Onboarding with one account moment (ADR-0011, Dec 6, 2026), the server part:
-- - a new profile needs a last name again (search needs it to find "the right Jessica"); profiles that already have
--   none keep working and can still be saved;
-- - the auto profile is made only when both names are known;
-- - heir_profile_needed(): whether the app should show "You're set" to this signed-in person;
-- - heir_friend_invite_peek_public(): the inviter's first name and course for a friend's invite opened signed out.

-- Auto profile: both names needed again (as before Dec 5). Same rules otherwise.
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
  if first = '' or last = '' then return false; end if;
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

-- Saving a profile: a new one needs a first and a last name. An existing profile with no last name can still be saved.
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
  if char_length(btrim(coalesce(p_last, ''))) = 0
     and (old.user_id is null or char_length(btrim(coalesce(old.last_name, ''))) > 0) then
    raise exception 'Add your last name.';
  end if;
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

-- Whether this signed-in person should see "You're set": an adult is in the family, there is no profile, and they never
-- deleted one on purpose. Any account age (older accounts without a profile get it once too).
create or replace function public.heir_profile_needed() returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null
    and not exists (select 1 from public.heir_profiles where user_id = auth.uid())
    and not exists (select 1 from public.heir_profile_declined where user_id = auth.uid())
    and exists (select 1 from public.heir_members m join public.heir_households h on h.id = m.household_id
                where h.owner_id = auth.uid() and m.track = 'adult' and m.deleted_at is null);
$$;
revoke all on function public.heir_profile_needed() from public, anon;
grant execute on function public.heir_profile_needed() to authenticated;

-- A friend's invite opened by someone not signed in yet: only whether it can be used, the inviter's first name and the
-- course they're on (an id; the app shows its title). No last name, username or anything else. Codes are 128-bit
-- random, so this cannot be used to look people up.
create or replace function public.heir_friend_invite_peek_public(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare inv public.heir_invites; p public.heir_profiles; course text;
begin
  if p_code is null or char_length(p_code) < 20 then return jsonb_build_object('status', 'invalid'); end if;
  select * into inv from public.heir_invites where code = p_code and kind = 'friend';
  if inv.code is null then return jsonb_build_object('status', 'invalid'); end if;
  select * into p from public.heir_profiles where user_id = inv.created_by;
  if p.user_id is null then return jsonb_build_object('status', 'invalid'); end if;
  if inv.used_by is not null or inv.expires_at < now() then return jsonb_build_object('status', 'used'); end if;
  select h.plan ->> 'course' into course from public.heir_households h where h.owner_id = inv.created_by limit 1;
  return jsonb_build_object('status', 'ok', 'first_name', p.first_name, 'course_id', course);
end $$;
revoke all on function public.heir_friend_invite_peek_public(text) from public;
grant execute on function public.heir_friend_invite_peek_public(text) to anon, authenticated;
