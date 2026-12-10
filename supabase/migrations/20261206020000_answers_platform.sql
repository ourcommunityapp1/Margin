-- Which app an answer or a Today event came from, so the iPhone app and the website can be compared (Dec 5, 2026).
-- Both columns are optional: builds already on phones send rows without them, and those rows stay valid.
alter table public.heir_answers add column if not exists platform text check (platform in ('ios', 'android', 'web'));
alter table public.heir_answers add column if not exists app_version text check (char_length(app_version) <= 32);
alter table public.heir_events add column if not exists platform text check (platform in ('ios', 'android', 'web'));
alter table public.heir_events add column if not exists app_version text check (char_length(app_version) <= 32);

-- The analytics views carry them too.
create or replace view analytics.answers as
select a.id, a.member_id, mb.user_id, mb.track, mb.internal, a.item_id, split_part(a.item_id, '-', 1) as item_prefix,
       a.kind as step_kind, a.review, a.part, a.correct, a.misses, a.words, a.hints, a.ms, a.p_recall, a.model_version,
       a.session_at, a.local_day, (a.local_day - mb.joined_day) as day_n,
       (not a.correct and a.ms < 3000) as rushed, a.platform, a.app_version
from public.heir_answers a
join analytics.members mb on mb.member_id = a.member_id;
revoke all on all tables in schema analytics from public, anon, authenticated;
