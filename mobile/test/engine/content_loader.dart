import 'dart:convert';
import 'dart:io';

import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/notes.dart';

/// Loads the exported content once for the engine tests.
void loadTestContent() {
  if (collections.isNotEmpty) return;
  loadContent(jsonDecode(File('assets/content/content.json').readAsStringSync()) as Map<String, dynamic>);
  loadNotes(jsonDecode(File('assets/content/notes.json').readAsStringSync()) as Map<String, dynamic>);
}
