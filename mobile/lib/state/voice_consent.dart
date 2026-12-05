// Whether a signed-in adult has agreed to have spoken answers checked by ElevenLabs (a third-party speech-to-text service).
// Apple 5.1.2(i): ask before any personal data goes to a third-party AI. Unasked (null) and "no" both keep the voice on the
// phone's own recognizer. Kept on this phone only; changed in You → "Check spoken answers with ElevenLabs".

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'household.dart';

const voiceConsentKey = 'hr-voice-cloud';

class VoiceConsent extends Notifier<bool?> {
  @override
  bool? build() => switch (ref.read(storeProvider).read(voiceConsentKey)) {
    'yes' => true,
    'no' => false,
    _ => null,
  };

  void set(bool yes) {
    ref.read(storeProvider).write(voiceConsentKey, yes ? 'yes' : 'no');
    state = yes;
  }
}

final voiceConsentProvider = NotifierProvider<VoiceConsent, bool?>(VoiceConsent.new);
