import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khattati/brand.dart';
import 'package:khattati/main.dart';
import 'package:khattati/plans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalog catalog;
  setUpAll(() async => catalog = await Catalog.load());

  for (final dark in [false, true]) {
    testWidgets('home selection follows the active tab in ${dark ? "dark" : "light"} mode', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = PlanStore(DailySettings(catalog, {}), AnnualSettings(), false, dark: dark);
      for (final width in [320.0, 393.0, 1024.0]) {
        tester.view.physicalSize = Size(width, 840);
        await tester.pumpWidget(
          MaterialApp(
            theme: plannerTheme(dark),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: PlanHome(catalog: catalog, store: store),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final marker = find.byKey(const Key('selected-plan-marker'));
        for (final id in ['plan_daily', 'plan_annual', 'plan_daily']) {
          final tab = find.bySemanticsIdentifier(id);
          await tester.tap(tab);
          await tester.pumpAndSettle();
          expect(marker, findsOneWidget);
          expect(tester.getCenter(marker).dx, closeTo(tester.getCenter(tab).dx, .5));
          expect(tester.getSize(tab).height, greaterThanOrEqualTo(48));
          final tabs = tester.widgetList<PlanTab>(find.byType(PlanTab));
          expect(tabs.singleWhere((t) => t.selected).identifier, id);
          final label = find.descendant(of: tab, matching: find.byType(Text));
          expect(tester.widget<Text>(label).style!.color, Colors.white);
          expect(tester.takeException(), isNull);
        }
      }
    });
  }
}
