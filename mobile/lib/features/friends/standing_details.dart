part of 'community_screen.dart';

class _Details extends ConsumerStatefulWidget {
  const _Details(this.row, this.board);
  final BoardRow row;
  final Board board;
  @override
  ConsumerState<_Details> createState() => _DetailsState();
}

class _DetailsState extends ConsumerState<_Details> {
  late final Future<Person?>? profile = widget.row.isMe ? null : ref.read(socialApiProvider)?.viewPerson(widget.row.username);
  bool sending = false, sent = false;
  String? error;
  Future<void> request() async {
    final api = ref.read(socialApiProvider);
    if (api == null || sending || sent) return;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await api.sendRequest(widget.row.username);
      if (mounted) setState(() => sent = true);
    } catch (_) {
      if (mounted) setState(() => error = 'Couldn’t send the request. Try again.');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.row;
    final k = context.k;
    final delta = movement(r);
    final reduce = MediaQuery.disableAnimationsOf(context);
    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(value, style: serif(27, color: k.ink)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: sans(12, color: k.muted),
          ),
        ],
      ),
    );
    Widget stats(List<Widget> items) => Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(color: const Color(0x440c191d), borderRadius: BorderRadius.circular(20)),
      child: Row(children: items),
    );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.topCenter,
              children: [
                Container(
                  height: 4,
                  width: 40,
                  decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(4)),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ),
              ],
            ),
            Center(
              child: TweenAnimationBuilder<double>(
                duration: reduce ? Duration.zero : const Duration(milliseconds: 460),
                curve: Curves.easeOutBack,
                tween: Tween(begin: .55, end: 1),
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: Monogram(r.isMe ? 'You' : r.name, size: 72, mine: r.isMe),
              ),
            ),
            const SizedBox(height: 12),
            if (r.isMe) ...[
              Text(
                'Your place',
                textAlign: TextAlign.center,
                style: serif(30, color: k.ink),
              ),
              Text(
                '${ordinal(r.place)} of ${widget.board.total} · ${widget.board.period == Period.all ? 'All time' : 'This month'}',
                textAlign: TextAlign.center,
                style: sans(14, color: boardGold),
              ),
              stats([
                stat(fmtWords(r.words), widget.board.period == Period.all ? 'Words in memory' : 'Words added'),
                stat(daysKept(ref.watch(myProgressProvider).days, localDay(ref.watch(clockProvider)())).toString(), 'Day streak'),
              ]),
              if (delta != 0) ...[
                Text(
                  '${ordinal(r.prevPlace!)}  →  ${ordinal(r.place)}',
                  textAlign: TextAlign.center,
                  style: serif(33, color: boardGold),
                ),
                Text(
                  '${delta > 0 ? 'Up' : 'Down'} ${delta.abs()} ${delta.abs() == 1 ? 'place' : 'places'} since your last visit',
                  textAlign: TextAlign.center,
                  style: sans(14, color: k.muted),
                ),
                const SizedBox(height: 20),
                if (!reduce) KButton('Replay movement', onPressed: () => Navigator.pop(context, true)),
              ],
              if (widget.board.rows.any((e) => !e.isMe && e.place == r.place))
                Text(
                  'Equal word counts share a place.',
                  textAlign: TextAlign.center,
                  style: sans(14, color: k.muted),
                ),
            ] else ...[
              FutureBuilder<Person?>(
                future: profile,
                builder: (context, snapshot) {
                  final p = snapshot.data;
                  if (p == null) {
                    return Text(
                      snapshot.connectionState == ConnectionState.waiting ? 'Loading…' : 'Couldn’t load this profile.',
                      textAlign: TextAlign.center,
                    );
                  }
                  final completed = p.courses.where((c) => c.total > 0 && c.learned >= c.total);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        p.name,
                        textAlign: TextAlign.center,
                        style: serif(30, color: k.ink),
                      ),
                      Text(
                        '@${p.username}',
                        textAlign: TextAlign.center,
                        style: sans(14, color: k.muted),
                      ),
                      Text(
                        rowSub(r),
                        textAlign: TextAlign.center,
                        style: sans(13, color: boardGold),
                      ),
                      if (p.relation == Relation.friend) ...[
                        stats([
                          stat(fmtWords(p.wordsInMemory), 'Words in memory'),
                          stat(p.streak.toString(), 'Day streak'),
                          stat(p.friendsCount.toString(), 'Friends'),
                        ]),
                        if (completed.isNotEmpty) Text('Completed courses', style: serif(21, color: k.ink)),
                        for (final c in completed)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: ClipOval(child: Image.asset('assets/glass/${windowBase(c.course, 0)}/glass-mini.webp', width: 50, height: 50)),
                            title: Text(getCourse(c.course)?.title ?? c.course, style: sans(15, color: k.ink)),
                          ),
                      ] else ...[
                        const SizedBox(height: 20),
                        Text(
                          'Once you’re friends, you’ll see each other’s streaks and courses. Your answers stay private.',
                          style: sans(15, color: k.muted),
                        ),
                        const SizedBox(height: 18),
                        if (sent || p.relation == Relation.requested)
                          Text(
                            'Request sent',
                            textAlign: TextAlign.center,
                            style: sans(16, color: k.good),
                          )
                        else if (p.relation == Relation.none)
                          KButton(sending ? 'Sending…' : 'Add friend', onPressed: request),
                        if (error != null) Text(error!),
                      ],
                    ],
                  );
                },
              ),
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('View full profile')),
            ],
          ],
        ),
      ),
    );
  }
}
