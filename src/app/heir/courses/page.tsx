'use client';

// Learn: Up next (the next verse or question of each course in the plan), In your plan, then every other course on its
// shelf. Every shelf is a row of big cards that snaps one card at a time, and has at least two cards (owner, 2026-12-01).

import { DEFAULT_GOAL } from '@/heir/planner';
import Link from 'next/link';
import { useHeir } from '../ui/provider';
import { Tabs } from '../ui/tabs';
import { courseSummary } from '../ui/course-list';
import { MiniWindow } from '../ui/glass/mini';
import { courseFor, courseItems, courses, getCollection, getItem, itemLabel, SHELVES, type Course } from '@/heir/content';
import { unitsFor } from '@/heir/lesson';
import type { Item } from '@/heir/types';
import { startedCourses } from '@/heir/dayplan';
import { activeMember, dailyCourse } from '@/heir/household';
import { memberProgress } from '@/heir/progress';

// One big card on a Learn shelf: the course's own window in the middle, dim, with the app's soft moving light crossing it,
// the window's colours blurred behind, then the title and a line under it. Rows of these snap one card at a time.
function ShelfCard({ href, w, label, kicker, title, sub, action, share }: {
  href: string; w: { base: string; lit: number[]; dusty?: boolean[] }; label: string;
  kicker?: string; title: string; sub?: string; action?: string; share?: number;
}) {
  return (
    <Link href={href} className="hr-sc">
      <span className="hr-sc-wash" style={{ backgroundImage: `url(${w.base}/glass.webp)` }} aria-hidden="true" />
      <span className="hr-sc-win"><MiniWindow base={w.base} lit={w.lit} dusty={w.dusty} size={150} glow label={label} /></span>
      {kicker && <span className="hr-sc-kick">{kicker}</span>}
      <span className="serif hr-sc-title">{title}</span>
      {sub && <span className="hr-sc-sub">{sub}</span>}
      {share !== undefined && <span className="hr-sc-bar" aria-hidden="true"><i style={{ width: `${Math.round(share * 100)}%` }} /></span>}
      {action && <span className="hr-sc-go">{action}</span>}
    </Link>
  );
}

const search = <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="M20 20l-4-4" /></svg>;

export default function Courses() {
  const { ready, household, progress, now, labs } = useHeir();
  if (!ready) return <main className="hr-page" aria-busy="true" />;
  const me = activeMember(household);
  const mine = memberProgress(progress, me?.id);
  const track = me?.track ?? 'adult';
  const minutes = household.plan?.minutes ?? DEFAULT_GOAL;
  const summary = (c: Course) => courseSummary(c, track, mine, minutes, now);
  const current = courseFor(dailyCourse(household.plan));
  const mineCourses = startedCourses(mine, track, current?.id ?? null, household.plan?.removed, household.plan?.verses);
  const mineIds = new Set(mineCourses.map((c) => c.id));
  const learnedUnits = new Set(mine.units);
  const isLearned = (i: Item) => unitsFor(i, track).every((u) => learnedUnits.has(u.key));
  const courseOf = (i: Item) => courses.find((c) => courseItems(c).some((x) => x.id === i.id));
  const myVerses = (household.plan?.verses ?? []).flatMap((id) => { const it = getItem(id); return it ? [it] : []; });

  // Up next: the next verse or question of each course in the plan, then each single verse added to the plan that isn't
  // learned yet. Never a shelf of one: if only one card would show, the daily course's next two are shown.
  const nextOf = (c: Course, n = 1) => courseItems(c).filter((i) => !isLearned(i)).slice(0, n);
  let upNext: { item: Item; course?: Course }[] = [
    ...mineCourses.flatMap((c) => nextOf(c).map((item) => ({ item, course: c }))),
    ...myVerses.filter((i) => !isLearned(i)).map((item) => ({ item, course: courseOf(item) })),
  ].filter((x, k, all) => all.findIndex((y) => y.item.id === x.item.id) === k);
  if (upNext.length === 1 && upNext[0].course) upNext = nextOf(upNext[0].course, 2).map((item) => ({ item, course: upNext[0].course }));

  // Course shelves without the courses in the plan. A shelf left with one card is folded into "More courses" at the end,
  // so every shelf has at least two (with one plan course, it joins the first shelf rather than stand alone).
  const statusOf = (s: ReturnType<typeof summary>) => (s.learned >= s.total ? 'Finished' : s.started ? `${s.learned} of ${s.total} learned` : '');
  const shelves = SHELVES.map((sh) => ({ id: sh.id as string, title: sh.title, list: courses.filter((c) => c.shelf === sh.id && !mineIds.has(c.id)) })).filter((sh) => sh.list.length);
  let rows = shelves.filter((sh) => sh.list.length >= 2);
  const loose = shelves.filter((sh) => sh.list.length < 2).flatMap((sh) => sh.list);
  if (loose.length >= 2 || !rows.length) rows.push({ id: 'more', title: 'More courses', list: loose });
  else if (loose.length) rows[rows.length - 1] = { ...rows[rows.length - 1], list: [...rows[rows.length - 1].list, ...loose] };
  const planRow = mineCourses.length >= 2 ? mineCourses : [];
  if (mineCourses.length === 1) rows = rows.length ? [{ ...rows[0], list: [mineCourses[0], ...rows[0].list] }, ...rows.slice(1)] : [{ id: 'mine', title: 'In your plan', list: mineCourses }];
  rows = rows.filter((r) => r.list.length);

  const courseCard = (c: Course) => {
    const s = summary(c);
    return <ShelfCard key={c.id} href={`/heir/courses/${c.id}`} w={s.window} label={`${c.title} window`} title={c.title} sub={statusOf(s) || c.short} share={s.started ? s.learned / s.total : undefined} />;
  };

  return (
    <>
      <main className="hr-page">
        <h1 className="serif" style={{ margin: '20px 4px 0', fontSize: 34, fontWeight: 500 }}>Learn</h1>
        <Link href="/heir/discover" className="hr-search" aria-label="Search verses, topics and courses">{search}<span>Search verses, topics, courses</span></Link>

        {upNext.length > 0 && (
          <section className="hr-shelf hr-sc-shelf" aria-labelledby="shelf-next">
            <h2 id="shelf-next" className="serif hr-sc-h">Up next</h2>
            <div className="hr-sc-row" data-keep-x="learn-next">
              {upNext.map(({ item, course }) => {
                const c = course ?? current ?? courses[0];
                const question = getCollection(item.collection)?.unit === 'Question';
                return <ShelfCard key={item.id} href={`/heir/item/${item.id}`} w={summary(c).window} label={`${c.title} window`}
                  kicker={c.title} title={question ? `Question ${item.number}` : itemLabel(item)} sub={question ? item.prompt : item.text} action="Learn · 2 min" />;
              })}
            </div>
          </section>
        )}
        {planRow.length > 0 && (
          <section className="hr-shelf hr-sc-shelf" aria-labelledby="shelf-mine">
            <h2 id="shelf-mine" className="serif hr-sc-h">In your plan</h2>
            <div className="hr-sc-row" data-keep-x="learn-mine">{planRow.map(courseCard)}</div>
          </section>
        )}
        {rows.map((r) => (
          <section key={r.id} className="hr-shelf hr-sc-shelf" aria-labelledby={`shelf-${r.id}`}>
            <h2 id={`shelf-${r.id}`} className="serif hr-sc-h">{r.title}</h2>
            <div className="hr-sc-row" data-keep-x={`learn-${r.id}`}>{r.list.map(courseCard)}</div>
          </section>
        ))}
        {labs && <Link href="/heir/review" style={{ alignSelf: 'center', fontSize: 14, color: 'var(--ink)', padding: 12 }}>Review all the content (for the owner)</Link>}
      </main>
      <Tabs />
    </>
  );
}
