-- The analytics foundation (Dec 5, 2026): one place to answer "where do people get stuck, how do they use the app,
-- and do they really remember". Read-only views over the tables the apps already write (heir_answers, heir_events,
-- members, households). Nothing here changes what the apps store.
--
-- Private: the analytics schema is not exposed through the API (only public is), and anon and signed-in users get
-- no rights on it. It is read from the Supabase dashboard (SQL editor) or by the owner's tools.
--
-- Test and team accounts are listed in analytics.internal_users so every view can leave them out.

create schema if not exists analytics;
revoke all on schema analytics from public, anon, authenticated;

create table if not exists analytics.internal_users (
  user_id uuid primary key references auth.users (id) on delete cascade,
  why     text not null,
  added   timestamptz not null default now()
);
revoke all on analytics.internal_users from public, anon, authenticated;

-- The owner's own account, the owner's test account and the App Review account.
insert into analytics.internal_users (user_id, why)
select user_id, case username::text when 'appr' then 'App Review account' when 'landoreview' then 'owner test account' else 'owner' end
from public.heir_profiles where username::text in ('lando', 'landoreview', 'appr')
on conflict (user_id) do nothing;

-- Every family member, with who owns it, when the account joined and whether it is internal.
create or replace view analytics.members as
select m.id as member_id, m.household_id, h.owner_id as user_id, m.track, m.created_at as member_added,
       u.created_at as joined, (u.created_at at time zone coalesce(h.tz, 'America/Chicago'))::date as joined_day,
       exists (select 1 from analytics.internal_users i where i.user_id = h.owner_id) as internal,
       m.deleted_at is not null as removed
from public.heir_members m
join public.heir_households h on h.id = m.household_id
join auth.users u on u.id = h.owner_id;

-- Every checked answer, with the member's context and two derived flags:
--   rushed: wrong in under 3 seconds (tapped through rather than tried);
--   day_n:  days since the account joined (0 = first day).
create or replace view analytics.answers as
select a.id, a.member_id, mb.user_id, mb.track, mb.internal, a.item_id, split_part(a.item_id, '-', 1) as item_prefix,
       a.kind as step_kind, a.review, a.part, a.correct, a.misses, a.words, a.hints, a.ms, a.p_recall, a.model_version,
       a.session_at, a.local_day, (a.local_day - mb.joined_day) as day_n,
       (not a.correct and a.ms < 3000) as rushed
from public.heir_answers a
join analytics.members mb on mb.member_id = a.member_id;

-- Friction by step: how often each kind of step is right, how many words are missed, hints, time, and how often it is
-- rushed. Read with internal = false for real users.
create or replace view analytics.step_friction as
select step_kind, review, internal, count(*) as answers, count(distinct member_id) as people,
       round(100.0 * avg(correct::int), 0) as pct_right,
       round(avg(misses)::numeric, 2) as avg_missed_words,
       round(avg(hints)::numeric, 2) as avg_hints,
       round((percentile_cont(0.5) within group (order by ms) / 1000.0)::numeric, 1) as median_secs,
       round(100.0 * avg(rushed::int), 0) as pct_rushed
from analytics.answers
group by step_kind, review, internal;

-- Each person's first day: what they did, how it went, and whether they came back.
create or replace view analytics.first_day as
with firsts as (
  select member_id, min(local_day) as first_day from analytics.answers group by member_id
)
select mb.member_id, mb.user_id, mb.track, mb.internal, mb.joined_day, f.first_day,
       count(a.*) filter (where a.local_day = f.first_day) as answers,
       count(distinct a.item_id) filter (where a.local_day = f.first_day) as items,
       round(100.0 * avg(a.correct::int) filter (where a.local_day = f.first_day), 0) as pct_right,
       round(100.0 * avg(a.rushed::int) filter (where a.local_day = f.first_day), 0) as pct_rushed,
       round((percentile_cont(0.5) within group (order by a.ms) filter (where a.local_day = f.first_day) / 1000.0)::numeric, 1) as median_secs,
       count(distinct a.local_day) as active_days,
       bool_or(a.local_day between f.first_day + 1 and f.first_day + 7) as back_within_7_days,
       max(a.local_day) as last_day
from analytics.members mb
join firsts f on f.member_id = mb.member_id
join analytics.answers a on a.member_id = mb.member_id
group by mb.member_id, mb.user_id, mb.track, mb.internal, mb.joined_day, f.first_day;

-- Accounts that joined but never answered anything (they never got through their first lesson).
create or replace view analytics.never_started as
select mb.user_id, mb.joined_day, mb.internal, count(*) as members
from analytics.members mb
where not mb.removed
group by mb.user_id, mb.joined_day, mb.internal
having not exists (select 1 from public.heir_answers a join public.heir_members m on m.id = a.member_id join public.heir_households h on h.id = m.household_id where h.owner_id = mb.user_id);

-- Retention by the week people joined: how many came back on a later day, within 7 and within 30 days.
create or replace view analytics.retention_weekly as
select date_trunc('week', joined_day)::date as joined_week, internal, count(*) as people,
       count(*) filter (where back_within_7_days) as back_within_7_days,
       count(*) filter (where active_days >= 3) as active_3_plus_days,
       count(*) filter (where last_day >= current_date - 7) as active_last_7_days
from analytics.first_day
where track = 'adult'
group by 1, 2;

-- Memory: when the app predicted a chance of recall before a review, how often the person was really right.
-- A well-tuned model sits on the diagonal (predicted 80% means right about 80% of the time).
create or replace view analytics.recall_calibration as
select internal, step_kind, width_bucket(p_recall, 0, 1, 10) as bucket,
       round(avg(p_recall)::numeric * 100, 0) as predicted_pct,
       round(100.0 * avg(correct::int), 0) as actual_pct,
       count(*) as answers
from analytics.answers
where review and p_recall is not null
group by 1, 2, 3;

-- Today's cards: how many shown cards were started and finished, by kind of card.
create or replace view analytics.today_funnel as
with c as (
  select e.member_id, e.card_id, e.kind, e.course, e.day,
         bool_or(e.event = 'shown') as shown, bool_or(e.event = 'started') as started, bool_or(e.event = 'finished') as finished,
         max(e.secs) filter (where e.event = 'finished') as secs
  from public.heir_events e group by 1, 2, 3, 4, 5
)
select c.kind, mb.internal, count(*) filter (where shown) as shown, count(*) filter (where started) as started,
       count(*) filter (where finished) as finished, round(avg(secs)) as avg_secs_to_finish
from c join analytics.members mb on mb.member_id = c.member_id
group by 1, 2;

-- Day by day: active people, answers, cards finished.
create or replace view analytics.daily as
select a.local_day as day, a.internal, count(distinct a.member_id) as active_people, count(*) as answers,
       round(100.0 * avg(a.correct::int), 0) as pct_right
from analytics.answers a
group by 1, 2;

-- Which verses and questions are hardest (enough answers to say).
create or replace view analytics.item_difficulty as
select item_id, internal, count(*) as answers, count(distinct member_id) as people,
       round(100.0 * avg(correct::int), 0) as pct_right, round(avg(misses)::numeric, 2) as avg_missed_words
from analytics.answers
where step_kind in ('type', 'letters', 'blanks', 'say')
group by 1, 2
having count(*) >= 5;

revoke all on all tables in schema analytics from public, anon, authenticated;

-- The forgetting curve: for recall steps (type, letters, say), how often a person is right by how many days have
-- passed since they last practiced that verse. Learning science says this should stay high as the gaps grow; if it
-- falls off at 7+ days, reviews come too late.
create or replace view analytics.recall_by_gap as
with r as (
  select a.*, a.local_day - lag(a.local_day) over (partition by a.member_id, a.item_id order by a.session_at, a.id) as gap_days
  from analytics.answers a
  where a.step_kind in ('type', 'letters', 'say')
)
select internal, case when gap_days is null then 'first time' when gap_days = 0 then 'same day' when gap_days <= 2 then '1-2 days'
       when gap_days <= 6 then '3-6 days' when gap_days <= 20 then '7-20 days' else '21+ days' end as since_last,
       min(gap_days) as sort_key, count(*) as answers, count(distinct member_id) as people,
       round(100.0 * avg(correct::int), 0) as pct_right, round(100.0 * avg((correct and coalesce(hints, 0) = 0)::int), 0) as pct_right_no_hints
from r group by 1, 2;

-- The north star: verses kept, per person: verses whose latest recall after 7+ days away was right with no hints.
create or replace view analytics.verses_kept as
with r as (
  select a.*, a.local_day - lag(a.local_day) over (partition by a.member_id, a.item_id order by a.session_at, a.id) as gap_days
  from analytics.answers a
  where a.step_kind in ('type', 'letters', 'say')
), last_long as (
  select distinct on (member_id, item_id) member_id, user_id, internal, item_id, correct, hints, local_day
  from r where gap_days >= 7 order by member_id, item_id, session_at desc, id desc
)
select member_id, user_id, internal, count(*) filter (where correct and coalesce(hints, 0) = 0) as verses_kept,
       count(*) as verses_tested_after_a_week
from last_long group by 1, 2, 3;

revoke all on all tables in schema analytics from public, anon, authenticated;
