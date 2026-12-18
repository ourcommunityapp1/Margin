// The app's connection settings: the same Supabase project as katekize.com.
//
// Only the project's address and its publishable key live in the app (AI_GUIDE rule 5). Both are public by
// design (the website ships them to every browser); row-level security on the server decides what anyone can
// read or write. Never put a service key or any other secret here.
//
// For a build against another project:
//   flutter run --dart-define=SUPABASE_URL=https://... --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...

abstract final class Config {
  static const supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://hfhurrvijmuxedsqdplc.supabase.co');
  static const supabaseKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: 'sb_publishable_dyTP4v5FfpStHOzA_J_dCw_IZkp2wmI');

  /// Whether the app may WRITE to the account's database (uploading the family, saving progress, sending answers).
  /// On by default, as on the website (decided with the owner after a real test, Nov 25, 2026). To run a build that only
  /// READS the account, e.g. when testing against someone's real data:
  ///   flutter run --dart-define=SYNC_WRITES=false
  ///
  /// A build started at a pretend time (`--dart-define=NOW=...`, for checking screens at another hour) never writes: its
  /// "today" would be saved to the account with a future date (this happened once on Nov 26 and made Today blink on the website).
  static const syncWrites = bool.fromEnvironment('SYNC_WRITES', defaultValue: true) && String.fromEnvironment('NOW') == '';

  /// Accounts are on when both are set (as `heirCloudConfigured` on the website). With them off, the household
  /// stays on the phone and no sign-in is asked for.
  static bool get accounts => supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// The one account Apple's and Google's reviewers sign in with (they can't receive an emailed code). Only this address is
  /// offered a password, and the password itself lives only in the store review notes and in Supabase, never in the app.
  static const reviewerEmail = 'appreview@katekize.com';

  /// This build's version, sent with every answer and Today event so builds can be compared (analytics.answers).
  /// Keep it equal to `version:` in pubspec.yaml, or pass it at build time: --dart-define=APP_VERSION=1.0.0+7
  static const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0+6');
}
