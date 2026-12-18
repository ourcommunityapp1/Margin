// "You're set" (ADR-0011, docs/app/PLAN-2026-12-06-onboarding.md §4): right after the first sign-in, the profile is made
// here, and only here. First and last name (both needed, so friends find the right person), a suggested username, and
// "Let people find me" (on). There is no skip: the switch is the private option. The router sends anyone signed in who
// still needs a profile to this screen.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/social.dart';
import '../../engine/types.dart';
import '../../platform/analytics.dart';
import '../../state/household.dart';
import '../../state/social.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// A last name typed before sign-in (the invite screen), kept for "You're set".
const pendingLastKey = 'hr-pending-last';

/// The username first tried for a name: the first name and the last initial, lower case, letters only ("landonw").
String suggestedUsername(String first, String last) {
  final f = first.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
  final l = last.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
  var base = f + (l.isEmpty ? '' : l[0]);
  if (base.length < 3) base = '${base}kz';
  return base.length > 14 ? base.substring(0, 14) : base;
}

class ReadyScreen extends ConsumerStatefulWidget {
  const ReadyScreen({super.key, this.next});

  /// Where to go once the profile is saved.
  final String? next;

  @override
  ConsumerState<ReadyScreen> createState() => _ReadyScreenState();
}

enum _Avail { idle, checking, free, taken, bad }

class _ReadyScreenState extends ConsumerState<ReadyScreen> {
  final _first = TextEditingController(), _last = TextEditingController(), _username = TextEditingController();
  bool _find = true, _busy = false, _userTouched = false;
  _Avail _avail = _Avail.idle;
  String _note = '', _error = '';
  Timer? _timer;
  int _check = 0;

  @override
  void initState() {
    super.initState();
    final adult = ref.read(householdProvider).members.where((m) => m.track == Track.adult).firstOrNull;
    final parts = (adult?.name ?? '').trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    _first.text = parts.isEmpty ? '' : parts.first;
    final pending = ref.read(storeProvider).read(pendingLastKey) ?? '';
    _last.text = pending.isNotEmpty ? pending : (parts.length > 1 ? parts.sublist(1).join(' ') : '');
    Future.microtask(_suggest);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_first, _last, _username]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills in a free username from the names, unless the person has typed their own.
  Future<void> _suggest() async {
    if (_userTouched || _first.text.trim().isEmpty) return;
    final api = ref.read(socialApiProvider);
    final base = suggestedUsername(_first.text, _last.text);
    var name = base;
    final mark = ++_check;
    setState(() {
      _username.text = name;
      _avail = _Avail.checking;
    });
    if (api == null) return;
    final rnd = math.Random();
    for (var i = 0; i < 6; i++) {
      try {
        if (usernameProblem(name) == null && await api.usernameFree(name)) {
          if (!mounted || mark != _check || _userTouched) return;
          setState(() {
            _username.text = name;
            _avail = _Avail.free;
            _note = 'Available';
          });
          return;
        }
      } catch (_) {
        break;
      }
      name = '$base${1000 + rnd.nextInt(9000)}';
    }
    if (mounted && mark == _check) setState(() => _avail = _Avail.idle);
  }

  void _namesChanged(String _) {
    setState(() {});
    if (!_userTouched) {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 400), _suggest);
    }
  }

  void _usernameChanged(String raw) {
    _userTouched = true;
    final name = raw.trim();
    _timer?.cancel();
    final bad = name.isEmpty ? null : usernameProblem(name);
    if (name.isEmpty || bad != null) {
      setState(() {
        _avail = name.isEmpty ? _Avail.idle : _Avail.bad;
        _note = bad ?? '';
      });
      return;
    }
    setState(() => _avail = _Avail.checking);
    final mark = ++_check;
    _timer = Timer(const Duration(milliseconds: 400), () async {
      try {
        final free = await ref.read(socialApiProvider)!.usernameFree(name);
        if (!mounted || mark != _check) return;
        setState(() {
          _avail = free ? _Avail.free : _Avail.taken;
          _note = free ? 'Available' : '@$name is taken. Try @${name}_2';
        });
      } catch (_) {
        if (mounted && mark == _check) setState(() => _avail = _Avail.idle);
      }
    });
  }

  bool get _ready => _first.text.trim().isNotEmpty && _last.text.trim().isNotEmpty && usernameProblem(_username.text.trim()) == null && _avail == _Avail.free && !_busy;

  Future<void> _done() async {
    final api = ref.read(socialApiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await api.saveProfile(ProfileEdit(
        first: _first.text.trim(),
        last: _last.text.trim(),
        username: _username.text.trim(),
        discoverable: _find,
        fof: true,
        // The sign-in screen states 13 or older.
        ageOk: true,
      ));
      Analytics.track('profile_saved', {'created': true, 'discoverable': _find});
      ref.read(storeProvider).write(pendingLastKey, '');
      ref.invalidate(myProfileProvider);
      ref.read(profileNeededProvider.notifier).done();
      if (!mounted) return;
      final next = widget.next;
      context.go(next != null && next.startsWith('/') && !next.startsWith('/ready') ? next : '/today');
    } on SocialFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t save. Check your connection and try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(String label, TextEditingController c, {List<String>? hints, int? max, TextCapitalization cap = TextCapitalization.words, required ValueChanged<String> onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KLabel(label),
        const SizedBox(height: 6),
        KTextField(controller: c, label: label, autofillHints: hints, maxLength: max, textCapitalization: cap, onChanged: onChanged),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final first = _first.text.trim().isEmpty ? 'you' : _first.text.trim();
    return KPage(
      bare: true,
      pushDown: true,
      children: [
        KCard.column(
          gap: 14,
          children: [
            Semantics(header: true, child: Text('You’re set.', style: serif(28, weight: FontWeight.w600, color: k.ink, height: 1.18))),
            Text('Your progress is saved to your account. This is how friends will find you.', style: sans(15, color: k.muted, height: 1.45)),
            _field('First name', _first, hints: const ['givenName'], max: 40, onChanged: _namesChanged),
            _field('Last name', _last, hints: const ['familyName'], max: 40, onChanged: _namesChanged),
            Text('Needed so friends find the right $first.', style: sans(13, color: k.muted)),
            _field('Username', _username, max: 20, cap: TextCapitalization.none, onChanged: _usernameChanged),
            Text(
              _avail == _Avail.checking ? 'Checking…' : (_note.isNotEmpty ? _note : '3 to 20 letters, numbers or underscores.'),
              style: sans(13, color: _avail == _Avail.free ? k.good : (_avail == _Avail.taken || _avail == _Avail.bad) ? k.miss : k.muted),
            ),
            Semantics(
              toggled: _find,
              label: 'Let people find me',
              child: InkWell(
                onTap: () => setState(() => _find = !_find),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Let people find me', style: sans(16, weight: FontWeight.w700, color: k.ink)),
                          Text('In search, by name or username', style: sans(13, color: k.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(value: _find, onChanged: (v) => setState(() => _find = v), activeThumbColor: k.card, activeTrackColor: k.good),
                  ],
                ),
              ),
            ),
            if (_error.isNotEmpty) Text(_error, style: sans(15, color: k.miss)),
            KButton('Done', busy: _busy, busyLabel: 'Saving…', onPressed: _ready ? _done : null),
            Text('Change any of this later in You, Your profile.', textAlign: TextAlign.center, style: sans(13, color: k.muted)),
          ],
        ),
      ],
    );
  }
}
