import type { MetadataRoute } from 'next';
import { courseItems, getCourse } from '@/heir/content';
import { allGuides } from '@/site/guides';
import { PASSAGES } from '@/site/passages';
import { UPDATED, at } from '@/site/updated';

// The public pages of katekize.com. Every new public page is listed here so search engines find it. The app itself
// (/heir) is marked noindex and is left out on purpose. `lastModified` is the day each page's content last really changed
// (site/updated.ts), never the build date: search engines ignore lastmod that doesn't move with real changes.
const BASE = 'https://katekize.com';

export default function sitemap(): MetadataRoute.Sitemap {
  const page = (path: string, day: string, priority: number, changeFrequency: 'monthly' | 'yearly' = 'monthly') =>
    ({ url: `${BASE}${path}`, lastModified: at(day), changeFrequency, priority });
  return [
    page('/', UPDATED.home, 1),
    page('/westminster-shorter-catechism', UPDATED.wscHub, 0.9),
    page('/guides', UPDATED.guidesIndex, 0.8),
    ...allGuides().map((g) => page(`/guides/${g.slug}`, UPDATED.guide, 0.8)),
    ...PASSAGES.map((p) => page(`/memorize/${p.slug}`, UPDATED.memorize, 0.8)),
    page('/about', UPDATED.about, 0.5),
    page('/support', UPDATED.support, 0.3),
    page('/privacy', UPDATED.privacy, 0.3),
    ...courseItems(getCourse('westminster-shorter')!).map((i) => page(`/westminster-shorter-catechism/${i.number}`, UPDATED.wscQuestion, 0.7, 'yearly')),
  ];
}
