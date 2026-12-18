-- Win-back emails (ADR-0013, Dec 13, 2026): a short series for people who stopped practicing.
-- - heir_email_sends: one row per email sent (which step, for which lapse), so nobody gets the same step twice.
-- - heir_email_optout: people who unsubscribed. Nothing more is sent to them, ever, unless they turn it back on.
-- - heir_winback_due(): who is due which step right now. Only the server (service key) can call it.
-- Both tables have RLS on and no policies: only the service key reads or writes them.

create table if not exists public.heir_email_sends (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  campaign text not null default 'winback',
  step smallint not null,
  lapse_from timestamptz not null,
  message_id text,
  sent_at timestamptz not null default now(),
  unique (user_id, campaign, lapse_from, step)
);
create index if not exists heir_email_sends_user on public.heir_email_sends (user_id, sent_at desc);
alter table public.heir_email_sends enable row level security;

create table if not exists public.heir_email_optout (
  user_id uuid primary key references auth.users(id) on delete cascade,
  at timestamptz not null default now(),
  via text not null default 'link'
);
alter table public.heir_email_optout enable row level security;

revoke all on public.heir_email_sends, public.heir_email_optout from anon, authenticated;

-- Steps: 1 at 3+ days since the household last practiced (or since sign-up, if it never did), 2 at 10+, 3 at 24+.
-- Only the latest step that is due is sent (someone 12 days away gets step 2, not 1 then 2), never a step already sent for
-- this lapse or an earlier one than was sent, never within 5 days of the last email, and nothing after 60 days.
-- Practicing again starts a new lapse, so the series can run again later.
create or replace function public.heir_winback_due(p_now timestamptz default now())
returns table (user_id uuid, email text, first_name text, lapse_from timestamptz, lapse_days integer, step smallint,
               item_id text, member_name text, members integer, practiced boolean, internal boolean)
language sql stable security definer set search_path = public, auth as $$
  with acct as (
    select u.id, u.email, u.created_at, h.id as household_id
    from auth.users u
    join public.heir_households h on h.owner_id = u.id
    where u.email is not null and u.email_confirmed_at is not null and u.deleted_at is null
      and not exists (select 1 from public.heir_email_optout o where o.user_id = u.id)
  ),
  last_ans as (
    select distinct on (m.household_id) m.household_id, a.session_at, a.item_id, m.name
    from public.heir_answers a join public.heir_members m on m.id = a.member_id
    where m.deleted_at is null
    order by m.household_id, a.session_at desc
  ),
  base as (
    select a.id as user_id, a.email,
      coalesce(nullif(p.first_name, ''), nullif(split_part(btrim(fm.name), ' ', 1), '')) as first_name,
      coalesce(l.session_at, a.created_at) as lapse_from,
      l.item_id, l.name as member_name, l.session_at is not null as practiced,
      (select count(*)::int from public.heir_members m where m.household_id = a.household_id and m.deleted_at is null) as members,
      exists (select 1 from analytics.internal_users i where i.user_id = a.id) as internal
    from acct a
    left join last_ans l on l.household_id = a.household_id
    left join public.heir_profiles p on p.user_id = a.id
    left join lateral (select m.name from public.heir_members m where m.household_id = a.household_id and m.track = 'adult'
                       and m.deleted_at is null order by m.created_at limit 1) fm on true
  ),
  due as (
    select b.*, floor(extract(epoch from p_now - b.lapse_from) / 86400)::int as lapse_days
    from base b
  ),
  stepped as (
    select d.*, (case when d.lapse_days >= 24 then 3 when d.lapse_days >= 10 then 2 when d.lapse_days >= 3 then 1 else 0 end)::smallint as step
    from due d where d.lapse_days <= 60
  )
  select s.user_id, s.email, s.first_name, s.lapse_from, s.lapse_days, s.step, s.item_id, s.member_name, s.members, s.practiced, s.internal
  from stepped s
  where s.step > 0
    and not exists (select 1 from public.heir_email_sends e where e.user_id = s.user_id and e.campaign = 'winback'
                    and e.lapse_from = s.lapse_from and e.step >= s.step)
    and not exists (select 1 from public.heir_email_sends e where e.user_id = s.user_id and e.sent_at > p_now - interval '5 days')
  order by s.lapse_days;
$$;
revoke all on function public.heir_winback_due(timestamptz) from public, anon, authenticated;
