import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khattati/main.dart';
import 'package:khattati/plans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalog catalog;
  setUpAll(() async => catalog = await Catalog.load());

  testWidgets('linked workspace receives the active grade, context and schedule', (tester) async {
    final store = PlanStore(
      DailySettings(catalog, {'id': '6.1.3', 'teacher': 'معلم'}),
      AnnualSettings({'grade': 5, 'start': '2026-09-27', 'end': '2027-06-30'}),
      false,
    );
    final requests = <Map<String, dynamic>>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(PlanStore.channel, (call) async {
      if (call.method == 'planner') requests.add(jsonDecode(call.arguments as String));
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(PlanStore.channel, null));
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PlanHome(catalog: catalog, store: store),
        ),
      ),
    );
    final linked = find.byKey(const Key('linked-plan'));
    await tester.tap(linked);
    await tester.pumpAndSettle();
    expect(requests.single['lesson'], '6.1.3');
    expect(requests.single['grade'], 6);
    expect(requests.single['teacher'], 'معلم');
    await tester.tap(find.bySemanticsIdentifier('plan_annual'));
    await tester.pumpAndSettle();
    await tester.tap(linked);
    await tester.pumpAndSettle();
    expect(requests.last['page'], 'annual');
    expect(requests.last['grade'], 5);
    expect(requests.last.containsKey('lesson'), false);
    expect(requests.last['annual']['start'], '2026-09-27');
    await tester.tap(find.byKey(const Key('iraqi-calendar')));
    await tester.pumpAndSettle();
    expect(requests.last['page'], 'calendar');
    expect(tester.takeException(), isNull);
  });
}
