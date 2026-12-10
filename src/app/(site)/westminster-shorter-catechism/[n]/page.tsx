import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { courseItems, courseParts, getCourse, getItem } from '@/heir/content';
import { BIBLE_NOTICE, proofTexts } from '@/site/bible';
import { groupsOf } from '@/heir/lesson';
import { ALL_NOTES } from '@/heir/notes-all';
import { relatedTo } from '@/site/wsc-topics';
import { FIRST_PUBLISHED, UPDATED } from '@/site/updated';
import { Crumbs, JsonLd, SITE, SiteFooter, SiteHeader, breadcrumbLd } from '../../shell';

// One page per question: the question as the heading, the answer first, then what it means (only once the owner has
// approved the notes), what classic writers said about it (published notes only: exact quotes and dictionary definitions,
// never our own words), the Scripture proofs with their text, a way to memorize it, and the questions that go with it.

export const dynamicParams = false;
const course = () => getCourse('westminster-shorter')!;
export const generateStaticParams = () => courseItems(course()).map((i) => ({ n: String(i.number) }));

const cut = (s: string, max: number) => (s.length <= max ? s : `${s.slice(0, max - 1).replace(/\s+\S*$/, '')}…`);
const titleFor = (n: number, q: string) => {
  const full = `WSC Q${n}: ${q} | Westminster Shorter Catechism`;
  return full.length <= 70 ? full : `WSC Q${n}: ${q}`;
};

export async function generateMetadata({ params }: { params: Promise<{ n: string }> }): Promise<Metadata> {
  const { n } = await params;
  const item = getItem(`wsc-${n}`);
  if (!item) return {};
  const url = `${SITE}/westminster-shorter-catechism/${item.number}`;
  const title = titleFor(item.number, item.prompt);
  const description = cut(`${item.text} Westminster Shorter Catechism question ${item.number}, with Scripture proofs and a way to memorize it.`, 158);
  return {
    title: { absolute: title }, description, alternates: { canonical: url },
    openGraph: { type: 'article', url, siteName: 'Katekize', title, description, images: [{ url: '/katekize-og.jpg', width: 1200, height: 630 }] },
    twitter: { card: 'summary_large_image', title, description, images: ['/katekize-og.jpg'] },
  };
}

export default async function QuestionPage({ params }: { params: Promise<{ n: string }> }) {
  const { n } = await params;
  const item = getItem(`wsc-${n}`);
  if (!item || item.collection !== 'westminster-shorter') notFound();
  const all = courseItems(course());
  const prev = all.find((i) => i.number === item.number - 1);
  const next = all.find((i) => i.number === item.number + 1);
  const parts = courseParts(course());
  const partIndex = parts.findIndex((p) => p.items.some((i) => i.id === item.id));
  const part = parts[partIndex];
  // The other questions Katekize teaches in the same unit of five.
  const unitMates = (groupsOf(all).find((g) => g.items.some((i) => i.id === item.id))?.items ?? []).filter((i) => i.id !== item.id);
  const { shown, refsOnly } = await proofTexts(item.connected);
  const url = `/westminster-shorter-catechism/${item.number}`;
  const trail = [{ name: 'Katekize', href: '/' }, { name: 'Westminster Shorter Catechism', href: '/westminster-shorter-catechism' }, { name: `Question ${item.number}`, href: url }];
  // The plain-language notes are drafts until the owner approves them; only approved notes go on public pages.
  const meaning = item.reviewed ? item.meaning : [];
  // Published notes only (owner-approved): exact quotes and definitions from named public-domain works.
  const notes = ALL_NOTES.filter((x) => x.itemId === item.id && x.status === 'published' && (x.kind === 'quote' || x.kind === 'definition') && x.text);
  const { topic, inTopic, also } = relatedTo(item.number);
  const byNumber = new Map(all.map((i) => [i.number, i]));
  const shownRelated = new Set<number>([...inTopic, ...also]);
  const moreInUnit = unitMates.filter((i) => !shownRelated.has(i.number));
  const qLink = (num: number) => { const q = byNumber.get(num); return q ? <li key={num}><Link href={`/westminster-shorter-catechism/${num}`}>Q{num}: {q.prompt}</Link></li> : null; };

  return (
    <>
      <JsonLd data={breadcrumbLd(trail)} />
      <JsonLd data={{
        '@context': 'https://schema.org', '@type': 'WebPage', name: titleFor(item.number, item.prompt), headline: item.prompt, url: `${SITE}${url}`,
        description: item.text, inLanguage: 'en', datePublished: FIRST_PUBLISHED, dateModified: UPDATED.wscQuestion,
        about: { '@type': 'Thing', name: `${topic.title} (Westminster Shorter Catechism)` },
        isPartOf: { '@type': 'CollectionPage', name: 'Westminster Shorter Catechism: All 107 Questions and Answers', url: `${SITE}/westminster-shorter-catechism` },
        publisher: { '@type': 'Organization', name: 'Katekize', url: SITE, logo: `${SITE}/icon-512.png` },
      }} />
      <div className="kz-wrap">
        <SiteHeader />
        <main className="kz-page">
          <Crumbs trail={trail} />
          <span className="kz-eyebrow">Westminster Shorter Catechism · Question {item.number} of {all.length}{part ? <> · <Link href={`/westminster-shorter-catechism#part-${partIndex}`}>{part.title}</Link></> : null} · <Link href={`/westminster-shorter-catechism#topic-${topic.id}`}>{topic.title}</Link></span>
          <h1>{item.prompt}</h1>
          <p className="kz-answer">{item.text}</p>
          <div className="kz-cta">
            <Link href="/heir/courses/westminster-shorter" className="kz-btn">Memorize this in Katekize</Link>
            <a href="#memorize" className="kz-btn quiet">How to memorize it</a>
          </div>

          {meaning.length > 0 && (
            <section aria-labelledby="mean-h">
              <h2 id="mean-h">What this means</h2>
              {meaning.map((m) => <p key={m.phrase}><b>{m.question}</b> {m.answer}. {m.explain}</p>)}
            </section>
          )}

          {notes.length > 0 && (
            <section aria-labelledby="said-h">
              <h2 id="said-h">What others have written</h2>
              <p className="kz-muted">Exact words from classic public-domain works, chosen to go with this answer.</p>
              <div className="kz-proofs">
                {notes.map((x) => (
                  <figure key={x.id}>
                    <blockquote>{x.kind === 'definition' && x.headword ? <><b>{x.headword}.</b> </> : null}{x.kind === 'quote' ? `“${x.text}”` : x.text}</blockquote>
                    <figcaption className="kz-cite">{x.source.author ? `${x.source.author}, ` : ''}<cite>{x.source.work}</cite>{x.source.place ? `, ${x.source.place}` : ''}</figcaption>
                  </figure>
                ))}
              </div>
            </section>
          )}

          <section aria-labelledby="proofs-h">
            <h2 id="proofs-h">Scripture proofs</h2>
            <p className="kz-muted">The passages the Westminster Assembly cited for this answer. {BIBLE_NOTICE}</p>
            <div className="kz-proofs">
              {shown.map((p) => (
                <figure key={p.ref}>
                  <figcaption>{p.ref}</figcaption>
                  <blockquote>
                    {p.verses.map((v) => <span key={v.n}>{p.verses.length > 1 || v.n !== p.verses[0].n ? <sup>{v.n}</sup> : null}{v.text} </span>)}
                  </blockquote>
                </figure>
              ))}
            </div>
            {refsOnly.length > 0 && <p className="kz-muted">Also cited: {refsOnly.join('; ')}.</p>}
          </section>

          <section id="memorize" aria-labelledby="mem-h">
            <h2 id="mem-h">How to memorize this answer</h2>
            <p>Learn it a phrase at a time, then say the whole answer from memory with the page closed. This is how Katekize splits it:</p>
            <ol className="kz-pieces">
              {item.chunks.adult.map((c) => <li key={c}>{c}</li>)}
            </ol>
            <p>For younger children, Katekize uses shorter pieces:</p>
            <ol className="kz-pieces">
              {item.chunks.child.map((c) => <li key={c}>{c}</li>)}
            </ol>
            <p>After a night’s sleep, try to say the answer before looking at it, and then again after a few days. <Link href="/guides/how-to-review-memorized-verses">How to review what you have memorized</Link>.</p>
          </section>

          <section aria-labelledby="unit-h">
            <h2 id="unit-h">Questions that go with this one</h2>
            <p className="kz-muted">More on <Link href={`/westminster-shorter-catechism#topic-${topic.id}`}>{topic.title.toLowerCase()}</Link>:</p>
            <ul className="kz-list">{inTopic.map(qLink)}</ul>
            {also.length > 0 && (<><p className="kz-muted">See also:</p><ul className="kz-list">{also.map(qLink)}</ul></>)}
            {moreInUnit.length > 0 && (<><p className="kz-muted">Learned together with it in Katekize:</p><ul className="kz-list">{moreInUnit.map((i) => qLink(i.number))}</ul></>)}
          </section>

          <nav className="kz-pn" aria-label="Neighboring questions">
            {prev ? <Link href={`/westminster-shorter-catechism/${prev.number}`}><small>Previous</small><span>Q{prev.number}: {prev.prompt}</span></Link> : <span />}
            {next ? <Link href={`/westminster-shorter-catechism/${next.number}`} className="r"><small>Next</small><span>Q{next.number}: {next.prompt}</span></Link> : <span />}
          </nav>
          <nav aria-labelledby="all-h" className="kz-jump">
            <h2 id="all-h"><Link href={`/westminster-shorter-catechism#q${item.number}`}>All {all.length} questions</Link></h2>
            <ol>
              {all.map((i) => <li key={i.id}>{i.number === item.number ? <span aria-current="page">{i.number}</span> : <Link href={`/westminster-shorter-catechism/${i.number}`} aria-label={`Question ${i.number}: ${i.prompt}`}>{i.number}</Link>}</li>)}
            </ol>
          </nav>
        </main>
        <SiteFooter notice="Westminster Shorter Catechism (1647), public domain. Proof texts follow the Westminster Assembly’s own citations." />
      </div>
    </>
  );
}
