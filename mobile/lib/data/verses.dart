// The NASB text of a verse (the website's /api/heir/verse). The NASB is licensed by the Lockman Foundation through the
// YouVersion Platform: it is fetched one verse at a time from katekize.com (the app key stays on the server), shown after the
// lesson starts, and never stored in the app. When it can't be fetched the verse shows in the KJV that ships with the app.
// Behind an interface so tests use a fake.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'social.dart' show siteOrigin;

class NasbVerse {
  const NasbVerse(this.text, this.version);
  final String text, version;
}

abstract interface class VerseApi {
  /// The NASB text for this item's verse, or null when it can't be had (offline, no key, no verse for it).
  Future<NasbVerse?> nasb(String itemId);

  /// The NASB text of a passage a meaning note points to ("Romans 3:24"), or null when it can't be had.
  Future<NasbVerse?> passage(String ref);

  /// Any passage looked up by reference ("Romans 8:28", "romans 8:28-30"; one chapter, at most eight verses): its
  /// reference as written in the Bible and its NASB text. [LookupFailure] says why it couldn't be had.
  Future<({String ref, String usfm, String text})> lookup(String query);
}

class LookupFailure implements Exception {
  const LookupFailure(this.message);
  final String message;
}

class SiteVerseApi implements VerseApi {
  const SiteVerseApi();

  @override
  Future<NasbVerse?> nasb(String itemId) => _get('id=${Uri.encodeQueryComponent(itemId)}');

  @override
  Future<NasbVerse?> passage(String ref) => _get('ref=${Uri.encodeQueryComponent(ref)}');

  @override
  Future<({String ref, String usfm, String text})> lookup(String query) async {
    http.Response res;
    try {
      // The Supabase function verse-lookup (supabase/functions/verse-lookup), which holds the YouVersion key.
      res = await http.get(Uri.parse('${Config.supabaseUrl}/functions/v1/verse-lookup?q=${Uri.encodeQueryComponent(query)}')).timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const LookupFailure('Couldn’t reach the verse. Check your connection.');
    }
    Map j;
    try {
      j = jsonDecode(res.body) as Map;
    } catch (_) {
      throw const LookupFailure('Couldn’t look that up. Try again later.');
    }
    final ref = j['ref'], usfm = j['usfm'], text = j['text'];
    if (res.statusCode == 200 && ref is String && usfm is String && text is String && text.isNotEmpty) return (ref: ref, usfm: usfm, text: text);
    throw LookupFailure(j['error'] is String && res.statusCode < 500 ? j['error'] as String : 'Couldn’t look that up. Try again later.');
  }

  Future<NasbVerse?> _get(String query) async {
    try {
      final res = await http.get(Uri.parse('$siteOrigin/api/heir/verse?$query')).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map;
      final text = j['text'] as String?, version = j['version'] as String?;
      return text == null || text.isEmpty || version == null ? null : NasbVerse(text, version);
    } catch (_) {
      return null;
    }
  }
}

final verseApiProvider = Provider<VerseApi>((ref) => const SiteVerseApi());
