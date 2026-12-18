'use client';

// Where you have been in the app, so a Back arrow goes back to where you were (the tab you came from), not to a fixed
// parent page. Lessons are skipped: you never go "back" into a lesson you finished or closed.
//
// It also keeps scroll positions: when you go back (the Back arrow, or the browser's or phone's back), the page opens where
// you left it, and so do its sideways rows (elements marked `data-keep-x="<id>"`). Going forward to a page starts at the
// top, as before. Positions are taken the moment you leave a page (a tap on a link, or back), not while it scrolls, so a
// new page's jump to the top can never overwrite them. Pages fill in after loading, so the restore waits (up to 2.5 s)
// until the page is tall enough, and stops the moment you touch, scroll or type.

import { usePathname } from 'next/navigation';
import { useEffect } from 'react';

let stack: string[] = [];

const isLesson = (p: string) => p.startsWith('/heir/lesson') || p.startsWith('/heir/night');

/** The page before this one, skipping lessons, and drop everything after it; null when there isn't one. */
export function takeBack(current: string): string | null {
  for (let i = stack.length - 1; i >= 0; i--) {
    const p = stack[i];
    if (p !== current && !isLesson(p)) { stack = stack.slice(0, i); restoreNext = true; return p; }
  }
  return null;
}

type Spot = { y: number; xs: Record<string, number> };
const spots = new Map<string, Spot>();
let current = '';
let restoreNext = false;

function snapshot() {
  if (!current || typeof window === 'undefined') return;
  const xs: Record<string, number> = {};
  document.querySelectorAll<HTMLElement>('[data-keep-x]').forEach((el) => { if (el.dataset.keepX) xs[el.dataset.keepX] = el.scrollLeft; });
  spots.set(current, { y: window.scrollY, xs });
}

function restore(spot: Spot) {
  const until = performance.now() + 2500;
  const left = new Set(Object.keys(spot.xs).filter((id) => spot.xs[id] > 0));
  let yDone = spot.y <= 0, stopped = false, raf = 0;
  const stop = () => { stopped = true; cancelAnimationFrame(raf); off(); };
  const events = ['wheel', 'touchstart', 'keydown', 'pointerdown'] as const;
  const off = () => events.forEach((e) => window.removeEventListener(e, stop, true));
  events.forEach((e) => window.addEventListener(e, stop, { capture: true, passive: true }));
  const step = () => {
    if (stopped) return;
    const doc = document.documentElement;
    if (!yDone && doc.scrollHeight - window.innerHeight >= spot.y - 1) { window.scrollTo(0, spot.y); yDone = Math.abs(window.scrollY - spot.y) < 2; }
    for (const id of [...left]) {
      const el = document.querySelector<HTMLElement>(`[data-keep-x="${CSS.escape(id)}"]`);
      if (el && el.scrollWidth - el.clientWidth >= spot.xs[id] - 1) { el.scrollLeft = spot.xs[id]; if (Math.abs(el.scrollLeft - spot.xs[id]) < 2) left.delete(id); }
    }
    if ((yDone && !left.size) || performance.now() > until) { stop(); return; }
    raf = requestAnimationFrame(step);
  };
  raf = requestAnimationFrame(step);
}

export function NavTracker() {
  const path = usePathname();

  // Take the page's positions the moment you leave it: a tap on a link to another page, or the back gesture or button.
  useEffect(() => {
    const onClick = (e: MouseEvent) => {
      const a = (e.target as Element | null)?.closest?.('a[href]') as HTMLAnchorElement | null;
      if (!a || a.target === '_blank') return;
      try { const u = new URL(a.href); if (u.origin === location.origin && u.pathname !== current) snapshot(); } catch { /* not a link we follow */ }
    };
    const onPop = () => { snapshot(); restoreNext = true; };
    document.addEventListener('click', onClick, true);
    window.addEventListener('popstate', onPop);
    return () => { document.removeEventListener('click', onClick, true); window.removeEventListener('popstate', onPop); };
  }, []);

  useEffect(() => {
    if (stack[stack.length - 1] !== path) {
      // Going back by the browser or phone: the page we land on is the one before the top.
      if (stack.length > 1 && stack[stack.length - 2] === path) stack = stack.slice(0, -1);
      else stack = [...stack, path].slice(-30);
    }
    current = path;
    const back = restoreNext;
    restoreNext = false;
    const spot = spots.get(path);
    if (back && spot) restore(spot);
  }, [path]);
  return null;
}
