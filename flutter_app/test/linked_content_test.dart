import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khattati/daily_sheet.dart';
import 'package:khattati/plans.dart';

// Share the actual teaching content with the HTML view instead of
// maintaining another implementation of the teaching models in JavaScript.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('linked planner uses the original titles, text and figures for every teaching model', () async {
    final catalog = await Catalog.load();
    final strings = <String, int>{};
    int intern(String value) => strings.putIfAbsent(value, () => strings.length);
    List<int> encode(Entry item) => [
      intern(entryTitle(item)),
      intern(item.text),
      if (item.figure != null) intern(item.figure!.asset.split('/').last.split('.').first),
    ];

    final lessons = <String, Object>{};
    for (final lesson in catalog.lessons) {
      final daily = DailySettings(catalog, {'id': lesson.id});
      final selected = DailySheet.build(daily, catalog).first;
      lessons[lesson.id] = {
        'default': selected.style.name,
        for (final sheet in DailySheet.build(daily, catalog, samples: true))
          sheet.style.name: [
            for (final item in [...sheet.foundations, ...sheet.warmUp, ...sheet.teaching, ...sheet.practice])
              encode(item),
          ],
      };
    }
    final data = jsonEncode({
      'models': {for (final style in DailyStyle.values) style.name: style.label},
      'strings': strings.keys.toList(),
      'lessons': lessons,
    });
    final output = File('assets/linked/lessons.json');
    if (Platform.environment['KHATTATI_REFRESH_LINKED'] == '1') {
      await output.writeAsString(data);
    }
    expect(
      await output.readAsString() == data,
      isTrue,
      reason: 'Regenerate using KHATTATI_REFRESH_LINKED=1 flutter test test/linked_content_test.dart',
    );
  });
}
