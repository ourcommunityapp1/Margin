// A meaning note (src/app/heir/ui/note.tsx, ADR-007): exactly what someone else wrote, with its source. A Bible passage is
// fetched in the NASB, never stored. The labels ("Connected verse", "Definition") are interface text; the words under them
// are the source's.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/verses.dart';
import '../../engine/notes.dart';
import '../../ui/theme.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note, this.verse = false, this.onFeedback = false});
  final Note note;

  /// Show a Bible passage's words now (its first showing), or just its reference with a tap to show.
  final bool verse;

  /// Inside the answer's feedback: a slightly darker card.
  final bool onFeedback;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final label = sans(12, weight: FontWeight.w600, color: k.muted, spacing: 0.5);
    final src = sans(13, color: k.muted, height: 1.4);
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: onFeedback ? const Color(0x1F000000) : const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        child: note.kind == NoteKind.scripture
            ? _Verse(note: note, open: verse, label: label, src: src)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((note.kind == NoteKind.definition ? 'Definition · ${note.headword ?? ''}' : 'Worth reading').toUpperCase(), style: label),
                  const SizedBox(height: 8),
                  Text('“${note.text ?? ''}”', style: serif(17, color: k.ink, height: 1.5)),
                  const SizedBox(height: 8),
                  Text('${note.source.author != null ? '${note.source.author}, ' : ''}${note.source.work}, ${note.source.place}', style: src),
                ],
              ),
      ),
    );
  }
}

class _Verse extends ConsumerStatefulWidget {
  const _Verse({required this.note, required this.open, required this.label, required this.src});
  final Note note;
  final bool open;
  final TextStyle label, src;

  @override
  ConsumerState<_Verse> createState() => _VerseState();
}

class _VerseState extends ConsumerState<_Verse> {
  late bool _shown = widget.open;
  String? _text;
  bool _failed = false, _asked = false;

  void _load() {
    final ref0 = widget.note.ref;
    if (_asked || ref0 == null) return;
    _asked = true;
    ref.read(verseApiProvider).passage(ref0).then((v) {
      if (!mounted) return;
      setState(() => v == null ? _failed = true : _text = v.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    if (_shown) _load();
    final n = widget.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${n.role == 'setting' ? 'The setting' : 'Connected verse'} · ${n.ref ?? ''}'.toUpperCase(), style: widget.label),
        const SizedBox(height: 8),
        if (!_shown)
          OutlinedButton(
            onPressed: () => setState(() => _shown = true),
            style: OutlinedButton.styleFrom(
              shape: const StadiumBorder(),
              side: BorderSide(color: k.ink.withValues(alpha: 0.45), width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: const Size(0, 40),
            ),
            child: Text('Show verse', style: sans(14, weight: FontWeight.w600, color: k.ink)),
          )
        else if (_text != null) ...[
          Text('“$_text”', style: serif(17, color: k.ink, height: 1.5)),
          const SizedBox(height: 8),
          Text('${n.ref} (NASB)', style: widget.src),
        ] else
          Text(_failed ? 'The verse could not be loaded just now.' : 'Loading…', style: widget.src),
      ],
    );
  }
}
