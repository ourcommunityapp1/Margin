// The one-time question before a spoken answer is first sent to ElevenLabs (Apple 5.1.2(i)). Returns true (allow),
// false (use the phone only) or null (closed without choosing: ask again next time).

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/theme.dart';
import '../../ui/widgets.dart';

Future<bool?> askVoiceConsent(BuildContext context) {
  final k = context.k;
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: k.card,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Check your answer with ElevenLabs?', style: serif(22, color: k.ink)),
            const SizedBox(height: 12),
            Text(
              'To check what you say, Katekize can send your recording to ElevenLabs, a speech-to-text service. It turns it into words, and Katekize doesn’t keep the recording.',
              style: sans(16, color: k.ink, height: 1.5),
            ),
            const SizedBox(height: 10),
            Text(
              'Or use your phone’s own speech recognition, which stays on your phone. You can change this any time in You.',
              style: sans(15, color: k.muted, height: 1.5),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => launchUrl(Uri.parse('https://katekize.com/privacy'), mode: LaunchMode.externalApplication),
                child: Text('Privacy', style: sans(15, weight: FontWeight.w600, color: k.ink).copyWith(decoration: TextDecoration.underline)),
              ),
            ),
            const SizedBox(height: 8),
            KButton('Allow', onPressed: () => Navigator.of(ctx).pop(true)),
            const SizedBox(height: 10),
            KButton('Use my phone only', outline: true, onPressed: () => Navigator.of(ctx).pop(false)),
          ],
        ),
      ),
    ),
  );
}
