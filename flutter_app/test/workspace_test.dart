import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khattati/brand.dart';
import 'package:khattati/plans.dart';
import 'package:khattati/workspace_data.dart';
import 'package:khattati/workspace.dart';
import 'package:khattati/plan_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalog catalog;
  setUpAll(() async {
    catalog = await Catalog.load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final name in ['ReadexPro', 'Alexandria']) {
      final loader = FontLoader(name);
      for (final w in [400, if (name == 'ReadexPro') 500, 700]) {
        loader.addFont(rootBundle.load('assets/$name-$w.ttf'));
      }
      await loader.load();
    }
  });
  WorkspaceData fresh() {
    final m = WorkspaceData(catalog, {'ref': '2026-10-05'});
    final c = m.config;
    c['start'] = '2026-09-27';
    c['end'] = '2027-06-30';
    c['events'] = [
      ...holidays(readDate(c['start'])!, readDate(c['end'])!),
      <String, dynamic>{
        'id': 'e1',
        'type': 'midterm',
        'name': 'امتحانات نصف السنة',
        'start': '2027-01-24',
        'end': '2027-01-28',
      },
      <String, dynamic>{
        'id': 'e2',
        'type': 'recess',
        'name': 'عطلة نصف السنة',
        'start': '2027-01-31',
        'end': '2027-02-04',
      },
      <String, dynamic>{
        'id': 'e3',
        'type': 'final',
        'name': 'امتحانات نهاية السنة',
        'start': '2027-06-27',
        'end': '2027-06-30',
      },
    ];
    m.changeGrade(6);
    for (final r in m.schedule.rows.take(6)) {
      m.done[r.key] = dateKey(r.date!);
    }
    m.changeGrade(6);
    return m;
  }

  test('linked classes, taught dates, review weeks and edited Arabic rows round-trip in SQLite format', () {
    final m = fresh();
    expect(m.schedule.days.first, DateTime.utc(2026, 9, 27));
    expect(m.schedule.rows.length, 160);
    expect(m.schedule.reviews['midterm']!.length, 5);
    expect(m.schedule.reviews['final']!.length, 5);
    expect(m.schedule.conflicts, isEmpty);
    final shifted = clone(m.config)..['start'] = '2026-10-01';
    expect(Schedule(shifted, m.lessons, m.done).conflicts, isNotEmpty);
    final parts = m.parts(m.sheet(m.lesson));
    parts.removeAt(0);
    m.saveParts(parts);
    m.bookmarks.add(m.lesson.id);
    final saved = WorkspaceData(catalog, jsonDecode(jsonEncode(m.db)));
    expect(saved.parts(saved.sheet(saved.lesson)).first.id, 'idea');
    expect(saved.bookmarks, [saved.lesson.id]);
    expect(saved.done.length, 6);
    expect(matchesLesson(catalog.byId['6.1.3']!, '١٥'), isTrue);
    for (var grade = 1; grade <= 6; grade++) {
      saved.changeGrade(grade);
      expect(saved.schedule.rows.length, 2 * saved.lessons.length);
      expect(saved.schedule.rows.map((e) => e.key).toSet().length, 2 * saved.lessons.length);
    }
  });
  const key = Key('proof');
  final out = Platform.environment['KHATTATI_WORKSPACE_PROOFS'];
  Future<void> shot(WidgetTester tester, String name) async {
    if (out == null) return;
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(out).create(recursive: true);
      await File('$out/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> start(WidgetTester t, double width) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(width, 850);
    addTearDown(() {
      t.view.resetDevicePixelRatio();
      t.view.resetPhysicalSize();
    });
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: plannerTheme(false),
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar', 'IQ'),
          supportedLocales: const [Locale('ar', 'IQ')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Workspace(data: fresh()),
        ),
      ),
    );
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
  }

  Future<void> hit(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await t.pumpAndSettle();
    await t.tap(f.first);
    await t.pumpAndSettle();
  }

  for (final w in [320, 390, 430, 920]) {
    testWidgets('native tabs and plan-specific controls $w', (t) async {
      await start(t, w.toDouble());
      for (final p in [0, 1, 2]) {
        if (p > 0) await hit(t, find.byKey(Key('nav-$p')));
        await shot(t, '$w-$p');
        for (final id in [0, 1]) {
          expect(find.byKey(Key('save-$id')), id == p ? findsOneWidget : findsNothing);
          expect(find.byKey(Key('print-$id')), id == p ? findsOneWidget : findsNothing);
        }
        expect(t.takeException(), isNull);
      }
    });
  }
  testWidgets('both save and print ask for a scope, picker cancel before any rendering', (t) async {
    final calls = <String>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(PlanPdf.documents, (call) async {
      calls.add(call.method);
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(PlanPdf.documents, null));
    await start(t, 390);
    for (final p in [0, 1]) {
      if (p == 1) await hit(t, find.byKey(const Key('nav-1')));
      for (final op in ['save', 'print']) {
        await hit(t, find.byKey(Key('$op-$p')));
        expect(find.text('الورقة الحالية'), findsOneWidget);
        expect(find.text('الملف كاملًا'), findsOneWidget);
        await hit(t, find.byKey(const Key('entire-file')));
        await shot(t, '$op-$p');
        await hit(t, op == 'save' ? find.byKey(const Key('confirm-output')) : find.text('إلغاء'));
      }
    }
    expect(calls, ['choosePdf', 'choosePdf']);
  });
  testWidgets('native Iraqi date fields, searchable picker, preview zoom and designs', (t) async {
    await start(t, 390);
    await hit(t, find.text('بداية الدوام'));
    expect(find.text('تاريخ متابعة الإنجاز'), findsOneWidget);
    await hit(t, find.byKey(const Key('تاريخ متابعة الإنجاز')));
    await shot(t, 'date');
    expect(find.text('تشرين الأول'), findsWidgets);
    await hit(t, find.text('إلغاء').last);
    await hit(t, find.text('إلغاء'));
    await hit(t, find.text('تغيير الدرس'));
    await t.enterText(find.byKey(const Key('query')), '١٥');
    await t.pumpAndSettle();
    await hit(t, find.text('جمع الأعداد الصحيحة').last);
    await hit(t, find.text('معاينة الدرس'));
    expect(find.byKey(const Key('paper-preview')), findsOneWidget);
    await shot(t, 'preview');
    await hit(t, find.text('تكبير'));
    final title = t.widget<Text>(find.text('معاينة الورقة'));
    expect(title.style?.color, Colors.white);
    await shot(t, 'zoom');
    final viewer = t.widget<InteractiveViewer>(find.byType(InteractiveViewer).last);
    final matrix = viewer.transformationController!;
    await hit(t, find.byTooltip('تكبير'));
    expect(matrix.value.getMaxScaleOnAxis(), greaterThan(1));
    await hit(t, find.text('ملاءمة الشاشة'));
    expect(matrix.value.isIdentity(), isTrue);
    expect(find.text('ملاءمة الشاشة'), findsOneWidget);
    await hit(t, find.byTooltip('إغلاق'));
    await hit(t, find.textContaining('تصميم الورقة ·'));
    expect(find.textContaining('٤٧ تصميمًا'), findsOneWidget);
    await shot(t, 'gallery');
    expect(t.takeException(), isNull);
  });
}
