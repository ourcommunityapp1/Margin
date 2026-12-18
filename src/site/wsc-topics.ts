// The Westminster Shorter Catechism by topic, for the public question pages and the hub: which questions belong together
// (the run of questions on one commandment, on Christ's offices, on prayer), so each page links to the ones that go with
// it. Hand-made from the questions themselves; the ranges follow the catechism's own order. Nothing here is shown as
// teaching: it only names and groups the questions.

export interface Topic { id: string; title: string; from: number; to: number }

export const WSC_TOPICS: Topic[] = [
  { id: 'chief-end', title: 'Our chief end and the Scriptures', from: 1, to: 3 },
  { id: 'god', title: 'Who God is', from: 4, to: 6 },
  { id: 'decrees', title: 'God’s decrees, creation and providence', from: 7, to: 12 },
  { id: 'fall', title: 'Sin and the fall', from: 13, to: 19 },
  { id: 'redeemer', title: 'Christ the Redeemer', from: 20, to: 28 },
  { id: 'applied', title: 'How redemption is applied', from: 29, to: 38 },
  { id: 'law', title: 'The moral law', from: 39, to: 44 },
  { id: 'c1', title: 'The first commandment', from: 45, to: 48 },
  { id: 'c2', title: 'The second commandment', from: 49, to: 52 },
  { id: 'c3', title: 'The third commandment', from: 53, to: 56 },
  { id: 'c4', title: 'The fourth commandment', from: 57, to: 62 },
  { id: 'c5', title: 'The fifth commandment', from: 63, to: 66 },
  { id: 'c6', title: 'The sixth commandment', from: 67, to: 69 },
  { id: 'c7', title: 'The seventh commandment', from: 70, to: 72 },
  { id: 'c8', title: 'The eighth commandment', from: 73, to: 75 },
  { id: 'c9', title: 'The ninth commandment', from: 76, to: 78 },
  { id: 'c10', title: 'The tenth commandment', from: 79, to: 81 },
  { id: 'sin-desert', title: 'Sin and what it deserves', from: 82, to: 84 },
  { id: 'faith-repentance', title: 'Faith and repentance', from: 85, to: 87 },
  { id: 'word', title: 'The Word', from: 88, to: 90 },
  { id: 'sacraments', title: 'The sacraments', from: 91, to: 97 },
  { id: 'prayer', title: 'Prayer and the Lord’s Prayer', from: 98, to: 107 },
];

/** The question that states each commandment ("Which is the first commandment?"). */
export const COMMANDMENT_QUESTIONS = [45, 49, 53, 57, 63, 67, 70, 73, 76, 79];

/** A few links across topics, where one question names what another defines. */
const ACROSS: Record<number, number[]> = {
  1: [4, 98], 2: [3, 89, 90], 3: [39],
  14: [82, 84], 20: [21, 33], 21: [22, 86],
  31: [30, 86], 33: [86, 36], 34: [36], 35: [87, 36],
  39: [40, 41], 41: [42, 45], 42: [41, 39],
  82: [14, 83], 85: [86, 87, 88], 86: [33, 31], 87: [35, 85],
  88: [89, 92, 98], 89: [2, 90], 92: [93, 94, 96],
  98: [99, 100], 99: [100, 107],
};

export const topicOf = (n: number) => WSC_TOPICS.find((t) => n >= t.from && n <= t.to)!;

/** The other questions worth reading next to question n: its topic first, then cross-links and, for a commandment, the other commandments. */
export function relatedTo(n: number): { topic: Topic; inTopic: number[]; also: number[] } {
  const topic = topicOf(n);
  const inTopic: number[] = [];
  for (let i = topic.from; i <= topic.to; i++) if (i !== n) inTopic.push(i);
  const also = new Set<number>(ACROSS[n] ?? []);
  if (n >= 45 && n <= 81) for (const c of COMMANDMENT_QUESTIONS) if (c < topic.from || c > topic.to) also.add(c);
  for (const i of inTopic) also.delete(i);
  also.delete(n);
  return { topic, inTopic, also: [...also] };
}
