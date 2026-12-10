// When each public page's content last really changed, for the sitemap's <lastmod> and the pages' dateModified. Search
// engines trust lastmod only when it moves with real changes, so: when you change what a page says, set its date here
// in the same commit. Never set these to the build date. (Dates up to Dec 2026 were read from git history.)

export const UPDATED = {
  home: '2026-12-10',
  wscHub: '2026-12-10',
  /** Every question page: the answer, proofs, quotes and links. */
  wscQuestion: '2026-12-10',
  guidesIndex: '2026-11-23',
  guide: '2026-11-28',
  memorize: '2026-11-23',
  about: '2026-12-05',
  support: '2026-12-01',
  privacy: '2026-12-05',
} as const;

/** When the public site was first published (datePublished). */
export const FIRST_PUBLISHED = '2026-11-23';

export const at = (day: string) => new Date(`${day}T12:00:00Z`);
