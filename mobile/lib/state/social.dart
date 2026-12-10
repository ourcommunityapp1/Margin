// The people side of the account (profile, linked accounts), for screens to use. Tests override [socialApiProvider].

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/social.dart';
import 'auth.dart';

/// The social database, or null without accounts.
final socialApiProvider = Provider<SocialApi?>((ref) {
  if (!ref.watch(authProvider).accounts) return null;
  return SupabaseSocialApi(Supabase.instance.client);
});

/// The signed-in person's profile: null when they have not made one yet. Refreshed each time a screen asks afresh
/// (invalidate it after saving or deleting). Profiles are made on "You're set" (/ready) only (ADR-0011).
final myProfileProvider = FutureProvider.autoDispose<MyProfile?>((ref) async {
  final api = ref.watch(socialApiProvider);
  if (api == null) return null;
  return api.getProfile();
});

/// Whether the signed-in account still has to make its profile (heir_profile_needed): the router then opens "You're set".
/// Asked again on every sign-in; false while signed out, unknown, or after the profile is saved.
final profileNeededProvider = NotifierProvider<ProfileNeeded, bool>(ProfileNeeded.new);

class ProfileNeeded extends Notifier<bool> {
  @override
  bool build() {
    final email = ref.watch(emailProvider).value;
    final api = ref.watch(socialApiProvider);
    if (email == null || api == null) return false;
    Future.microtask(() async {
      try {
        final needed = await api.profileNeeded();
        if (ref.mounted) state = needed;
      } catch (_) {
        // Offline: ask again on the next sign-in or app start. Never block the app on it.
      }
    });
    return false;
  }

  /// The profile was saved.
  void done() => state = false;
}
