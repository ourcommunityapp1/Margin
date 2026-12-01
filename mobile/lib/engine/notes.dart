// Meaning notes (src/heir/notes.ts, ADR-007): the app shows no text written by us or by an AI. A note is one of three
// things, each exactly as someone else wrote it: a Bible passage (shown from the NASB, fetched live, never stored), a direct
// quote from a named work, or a direct definition from a named reputable source. Only published notes reach the app
// (assets/content/notes.json, written by scripts/export-content.ts).

enum NoteKind { scripture, quote, definition }

class NoteSource {
  const NoteSource({this.author, required this.work, required this.place});
  final String? author;
  final String work, place;
}

class Note {
  const Note({required this.id, required this.itemId, required this.kind, required this.source, this.ref, this.role, this.text, this.headword, this.first = false});

  /// Stable, never reused: 'wsc-12.scr.1'.
  final String id;
  final String itemId;
  final NoteKind kind;

  /// scripture: the passage ("Romans 3:24"). The words come from the verse service, not from here.
  final String? ref;

  /// scripture: 'connected' (a proof text, or a verse that says the same) or 'setting' (the verses around the item's own).
  final String? role;

  /// quote and definition: the exact words of the source.
  final String? text;

  /// definition: the word defined, as the source prints it.
  final String? headword;
  final NoteSource source;

  /// Eligible to be shown when the item is first learned (at most two per item).
  final bool first;

  factory Note.fromJson(Map<String, dynamic> j) {
    final s = (j['source'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Note(
      id: j['id'] as String,
      itemId: j['itemId'] as String,
      kind: NoteKind.values.byName(j['kind'] as String),
      ref: j['ref'] as String?,
      role: j['role'] as String?,
      text: j['text'] as String?,
      headword: j['headword'] as String?,
      source: NoteSource(author: s['author'] as String?, work: (s['work'] as String?) ?? '', place: (s['place'] as String?) ?? ''),
      first: j['first'] == true,
    );
  }
}

List<Note> allNotes = const [];

/// Load notes.json (already decoded). Only published notes are in it.
void loadNotes(Map<String, dynamic> j) {
  allNotes = [for (final n in (j['notes'] as List? ?? const [])) Note.fromJson((n as Map).cast<String, dynamic>())];
}

/// The notes for one verse or answer.
List<Note> shown(List<Note> all, String itemId) => all.where((n) => n.itemId == itemId).toList();

// ---- Which note to show, when (ADR-007 sections 5 and 12). Pure; the seen ledger lives on the device.

class Seen {
  const Seen(this.n, this.last);

  /// Times shown, and when last (ms since the epoch).
  final int n;
  final int last;
}

typedef Ledger = Map<String, Seen>;

const _day = 86400000;

/// A note comes back no sooner than this.
const repeatDays = 14;

/// A Bible passage's second showing waits this long after the first.
const secondLookDays = 3;

/// Notes for first learning: the ones marked for it, else the first quote and first definition; at most two, never the same kind twice.
List<Note> firstNotes(List<Note> all, String itemId) {
  final mine = shown(all, itemId);
  final marked = mine.where((n) => n.first).take(2).toList();
  if (marked.isNotEmpty) return marked;
  return [
    for (final kind in const [NoteKind.quote, NoteKind.definition])
      if (mine.where((x) => x.kind == kind).firstOrNull case final n?) n,
  ].take(2).toList();
}

/// The one note to show beside a review answer: not seen in the last 14 days (a Bible passage's second look: not in the last
/// 3), the least seen first, a different kind from the last one shown if possible.
Note? nextPeriodic(List<Note> all, String itemId, Ledger ledger, int now, [NoteKind? lastKind]) {
  final ready = shown(all, itemId).where((n) {
    final s = ledger[n.id];
    if (s == null) return true;
    final wait = n.kind == NoteKind.scripture && s.n == 1 ? secondLookDays : repeatDays;
    return now - s.last >= wait * _day;
  }).toList();
  if (ready.isEmpty) return null;
  int rank(Note n) => (ledger[n.id]?.n ?? 0) * 10 + (n.kind == lastKind ? 5 : 0);
  ready.sort((a, b) {
    final r = rank(a) - rank(b);
    return r != 0 ? r : a.id.compareTo(b.id);
  });
  return ready.first;
}

/// A Bible passage's first showing is the verse itself; later ones show the reference and let the person bring it to mind first.
bool showVerseFirst(Ledger ledger, String id) => !ledger.containsKey(id);
