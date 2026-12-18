// A verse looked up by reference (any passage in the Bible, up to eight verses): an item of its own, learned line by line,
// kept with the plan so it can be learned offline, and planned in Today with a course.
import 'package:flutter_test/flutter_test.dart';
import 'package:katekize/data/household.dart';
import 'package:katekize/engine/content.dart';
import 'package:katekize/engine/dayplan.dart';
import 'package:katekize/engine/lesson.dart';
import 'package:katekize/engine/types.dart';

import 'content_loader.dart';

// The KJV (public domain), standing in for the NASB the app gets from katekize.com.
const _text = 'And we know that all things work together for good to them that love God, to them who are the called according to his purpose.';

void main() {
  setUpAll(loadTestContent);

  test('its lines end where a reader would breathe, and nothing in the text changes', () {
    final lines = chunkVerse(_text);
    expect(lines, ['And we know that all things work together', 'for good to them that love God,', 'to them who are the called according to his purpose.']);
    expect(lines.join(' '), _text);
    expect(chunkVerse('Jesus wept.'), ['Jesus wept.']);
    expect(chunkVerse('Pray without ceasing; in everything give thanks.'), ['Pray without ceasing; in everything give thanks.'], reason: 'a line needs four words before it ends');
  });

  test('it is a verse of its own, learned in parts like any other', () {
    final item = ownItem('nasb.ROM.8.28', 'Romans 8:28', _text);
    expect(getItem('nasb.ROM.8.28'), same(item));
    expect(isVerse(item), isTrue);
    expect(isOwnId(item.id), isTrue);
    expect(homeCourse(item.id), isNull, reason: 'it belongs to no course and lights no window');
    expect(unitsFor(item, Track.adult), isNotEmpty);
    expect(allItems().any((i) => i.id == item.id), isTrue);
  });

  test('added to the plan, its text is kept with the plan and known again when the plan is read', () {
    ownItem('nasb.JHN.11.35', 'John 11:35', 'Jesus wept.');
    final h = addVerse(addMember(emptyHousehold(), 'Ann', Track.adult, 'ann', DateTime(2026, 12, 1)), 'nasb.JHN.11.35', 'first-verses');
    final json = householdToJson(h);
    expect(json, contains('"own":{"nasb.JHN.11.35":{"ref":"John 11:35","text":"Jesus wept."}}'));
    // Taken out of the plan, the text stays (its progress does too).
    expect(householdToJson(removeVerse(h, 'nasb.JHN.11.35')), contains('nasb.JHN.11.35'));
    final back = parseHousehold(json);
    expect(back.plan!.verses, ['nasb.JHN.11.35']);
    expect(getItem('nasb.JHN.11.35')!.text, 'Jesus wept.');
  });

  test('with no course of its own, it is planned with the daily course', () {
    expect(verseHome('nasb.ROM.8.28', 'westminster-shorter', const []), 'westminster-shorter');
    expect(verseHome('nasb.ROM.8.28', null, [courses.last]), courses.last.id);
    expect(verseHome('fv-3', 'westminster-shorter', const []), homeCourse('fv-3')!.id, reason: 'a course verse keeps its own course');
    expect(versesHomedAt('westminster-shorter', ['nasb.ROM.8.28', 'fv-3'], 'westminster-shorter', const []), ['nasb.ROM.8.28']);
  });
}
