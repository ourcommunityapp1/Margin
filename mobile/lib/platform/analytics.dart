// Product analytics: how people move through the app (opens, setup, sign-in, lessons left halfway), sent to Mixpanel.
// The plan is docs/app/ANALYTICS.md and the "Katekize app v1" tracking plan in the Katekize Mixpanel project.
//
// Every event goes through this file, so the privacy rules live in one place:
// - Nothing is sent without a token (pass it at build time: --dart-define=MIXPANEL_TOKEN=...). Tests and local builds
//   without it send nothing.
// - Nothing is sent when the person turns off "Share usage" in You, or while a child is the active family member.
// - Only the event names and property names below are sent; anything else is dropped. Never names, email, usernames,
//   typed or spoken words, search words or verse text (they have no property name here to travel in).
// - IP-based location is off. The person is identified by their random Supabase user id, never their email.
//
// Learning data (every answer, the predicted chance of recall) is NOT sent here: it is already in Supabase.

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:mixpanel_flutter/mixpanel_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../data/cloud.dart';
import '../data/config.dart';
import '../data/store.dart';

abstract final class Analytics {
  static const _token = String.fromEnvironment('MIXPANEL_TOKEN');
  static const _sharingKey = 'hr-share-usage';

  static Mixpanel? _mp;
  static Store? _store;

  /// True while a child is the active family member: nothing is sent. Kept current by the app shell.
  static bool childActive = false;

  /// The events in the tracking plan, each with the property names it may carry.
  static const Map<String, Set<String>> _plan = {
    'app_opened': {'from', 'days_since_last_open'},
    'setup_step_viewed': {'step', 'step_index'},
    'setup_completed': {'daily_minutes', 'course_count', 'has_children'},
    'signin_started': {'from'},
    'signin_completed': {'new_account'},
    'signin_failed': {'reason'},
    'today_viewed': {'cards_total', 'cards_done'},
    'today_completed': {'cards_total', 'minutes'},
    'lesson_started': {'kind', 'course_id', 'step_count', 'from'},
    'lesson_completed': {'kind', 'course_id', 'seconds', 'steps_wrong'},
    'lesson_abandoned': {'kind', 'course_id', 'step_index', 'step_count', 'step_kind', 'wrong_so_far', 'seconds'},
    'speech_fell_back': {'reason'},
    'voice_choice_made': {'choice', 'from'},
    'level_reached': {'level', 'course_id'},
    'window_completed': {'course_id'},
    'progress_viewed': {},
    'plan_changed': {'change', 'course_id', 'daily_minutes'},
    'reminder_set': {'on', 'hour'},
    'profile_saved': {'created', 'discoverable'},
    'friend_request_sent': {'from'},
    'friend_request_answered': {'accepted'},
    'invite_shared': {'kind'},
    'invite_accepted': {'kind'},
    'family_member_added': {'track'},
    'usage_sharing_changed': {'on'},
    'account_deleted': {'days_since_signup'},
    'account_prompt_shown': {'where'},
    'account_prompt_dismissed': {'where'},
  };

  static const Set<String> _people = {
    'daily_minutes', 'course_count', 'family_size', 'has_children', 'friends_count', 'reminders_on', 'voice_cloud', 'signup_day',
  };

  static String get platform => kIsWeb ? 'web' : (defaultTargetPlatform == TargetPlatform.android ? 'android' : 'ios');

  /// Whether the person shares usage ("Share usage" in You). On unless they turned it off.
  static bool get sharing => _store?.read(_sharingKey) != 'off';

  /// Starts analytics once, before the first screen. Safe to call without a token (does nothing).
  static Future<void> init(Store store) async {
    _store = store;
    if (_token.isEmpty || _mp != null) return;
    try {
      final mp = await Mixpanel.init(_token, trackAutomaticEvents: false, optOutTrackingDefault: !sharing);
      mp.setUseIpAddressForGeolocation(false);
      mp.registerSuperProperties({'platform': platform, 'app_version': Config.appVersion});
      _mp = mp;
      // Follow sign-in and sign-out: identify by the Supabase user id (never the email), forget on sign-out.
      final db = cloud();
      final user = db?.auth.currentUser;
      if (user != null) mp.identify(user.id);
      db?.auth.onAuthStateChange.listen((e) {
        if (e.event == sb.AuthChangeEvent.signedIn && e.session != null) {
          mp.identify(e.session!.user.id);
        } else if (e.event == sb.AuthChangeEvent.signedOut) {
          mp.reset();
        }
      });
    } catch (_) {
      _mp = null; // Analytics never stops the app.
    }
  }

  /// Sends one event from the plan. Unknown events and properties are dropped.
  static void track(String event, [Map<String, Object?> props = const {}]) {
    final mp = _mp;
    final allowed = _plan[event];
    if (mp == null || allowed == null || childActive || !sharing) return;
    final clean = <String, dynamic>{
      for (final e in props.entries)
        if (allowed.contains(e.key) && e.value != null && (e.value is num || e.value is bool || e.value is String)) e.key: e.value,
      'signed_in': cloud()?.auth.currentUser != null,
    };
    try {
      mp.track(event, properties: clean);
    } catch (_) {}
  }

  /// Days since this account was made (for account_deleted), or null signed out.
  static int? daysSinceSignup() {
    if (_mp == null) return null;
    try {
      final made = DateTime.tryParse(cloud()?.auth.currentUser?.createdAt ?? '');
      return made == null ? null : DateTime.now().toUtc().difference(made.toUtc()).inDays;
    } catch (_) {
      return null; // Analytics never stops the app.
    }
  }

  /// Sets user properties from the plan (never names or email).
  static void setPeople(Map<String, Object?> props) {
    final mp = _mp;
    if (mp == null || childActive || !sharing) return;
    try {
      final people = mp.getPeople();
      for (final e in props.entries) {
        if (_people.contains(e.key) && e.value != null) people.set(e.key, e.value);
      }
    } catch (_) {}
  }

  /// "Share usage" in You. Turning it off sends one last event saying so, then nothing more.
  static Future<void> setSharing(bool on) async {
    if (!on) track('usage_sharing_changed', {'on': false});
    await _store?.write(_sharingKey, on ? 'on' : 'off');
    final mp = _mp;
    if (mp == null) return;
    try {
      if (on) {
        mp.optInTracking();
        track('usage_sharing_changed', {'on': true});
      } else {
        mp.flush();
        mp.optOutTracking();
      }
    } catch (_) {}
  }
}
