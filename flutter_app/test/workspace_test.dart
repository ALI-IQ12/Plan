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
import 'package:khattati/paper_layout.dart';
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

  test(
    'independent classes, taught dates, review weeks and edited Arabic rows round-trip in SQLite format',
    () {
      final m = fresh();
      expect(m.schedule.days.first, DateTime.utc(2026, 9, 27));
      expect(m.schedule.rows.length, 133);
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
        expect(saved.schedule.rows.length, [157, 146, 141, 130, 128, 133][grade - 1]);
        expect(
          saved.schedule.rows.map((e) => e.key).toSet().length,
          [157, 146, 141, 130, 128, 133][grade - 1],
        );
      }
    },
  );
  test('short daily term, optional double periods, no lost topics or changes to annual plan', () {
    final m = WorkspaceData(catalog, {});
    m.changeGrade(1);
    final start = DateTime.utc(2026, 10, 4), end = DateTime.utc(2027, 4, 8);
    m.config.addAll({'start': dateKey(start), 'end': dateKey(end), 'events': holidays(start, end)});
    m.changeGrade(1);
    final day = m.schedule;
    expect(day.days.length, 132);
    expect(day.missing, 25);
    expect(day.rows.first.date, start);
    expect(day.rows.where((r) => r.date != null).map((r) => r.date), day.days);
    expect(day.annual(1, '').pending, isNotEmpty);
    m.config['pair'] = true;
    m.changeGrade(1);
    final packed = m.schedule;
    expect(packed.missing, 0);
    expect(packed.paired.length, 25);
    for (final sessions in packed.onDay.values.where((s) => s.length == 2)) {
      expect(sessions[0].lesson, sessions[1].lesson);
      expect(sessions[0].lesson.singleSession, isFalse);
    }
    m.config['pinned'] = packed.paired.toList();
    final mark = packed.onDay.values.firstWhere((s) => s.length == 2).first;
    m.done[mark.key] = dateKey(mark.date!);
    m.changeGrade(1);
    expect(m.schedule.conflicts, isEmpty);
    expect(m.schedule.missing, 0);
    m.activate(true);
    expect(m.grade, 6);
    m.changeGrade(1);
    expect(m.config['pair'], isNull);
    expect(m.done, isEmpty);
    m.config['days'] = [1, 2, 3];
    m.changeGrade(3);
    m.activate(false);
    expect(m.grade, 1);
    expect(m.schedule.missing, 0);
    expect(m.schedule.paired.length, 25);
    expect(m.schedule.start, start);
    final restored = WorkspaceData(catalog, clone(m.db));
    expect(restored.done.length, 1);
    restored.activate(true);
    expect(restored.grade, 3);
    restored.changeGrade(1);
    expect(restored.config['days'], [1, 2, 3]);
  });
  test('migrate old completed second period and keep edited sections', () {
    final m = WorkspaceData(catalog, {});
    final l = m.lesson;
    expect(l.singleSession, isTrue);
    final old = clone(m.db)..remove('annualPlans');
    final plan = old['plans']['6'];
    plan.remove('chapterPeriods');
    plan['done']['${l.id}-2'] = dateKey(m.schedule.days[1]);
    plan['edits'][l.id] = {
      'items': [
        {'id': 'think', 's': 2, 'text': 'فقرة محفوظة'},
      ],
    };
    final migrated = WorkspaceData(catalog, old);
    expect(migrated.done.keys, ['${l.id}-1']);
    final part = migrated.parts(migrated.sheet(l)).single;
    expect(part.session, 1);
    expect(part.item.text, 'فقرة محفوظة');
    migrated.done.clear();
    migrated.activate(true);
    expect(migrated.done.length, 1);
    expect(migrated.schedule.conflicts, isEmpty);
  });
  test('all grades follow original record order and grade six fits two annual sheets', () {
    final m = fresh();
    for (var grade = 1; grade <= 6; grade++) {
      m.changeGrade(grade);
      for (final ch in m.lessons.map((l) => l.chapter).toSet()) {
        final chapter = m.lessons.where((l) => l.chapter == ch).toList();
        expect(chapter.first.kind, 'تمهيد');
        expect(chapter[chapter.length - 2].kind, 'مراجعة الفصل');
        expect(chapter.last.kind, 'اختبار الفصل');
      }
      for (final l in m.lessons) {
        final day = m.sheet(l);
        final parts = m.parts(day);
        expect(parts.length, 19);
        expect(parts.map((p) => p.session).toSet(), l.sessions.toSet());
        if (l.singleSession) expect(day.settings.secondDate, isNull);
      }
    }
    expect(m.lessons[m.lessons.indexOf(catalog.byId['6.8.2']!) + 1].id, '6.8.-3');
    final annual = m.schedule.annual(6, 'معلم الرياضيات');
    for (final style in paperStyles) {
      final pages = PaperLayout.annual(annual, style);
      expect(pages.length, 2, reason: style.name);
      expect(pages.expand((p) => p.lessonIds).toSet(), m.lessons.map((l) => l.id).toSet());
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

  Future<void> start(WidgetTester t, double width, {bool dark = false}) async {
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
          theme: plannerTheme(dark),
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar', 'IQ'),
          supportedLocales: const [Locale('ar', 'IQ')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Workspace(data: fresh()..db['dark'] = dark),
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
  for (final dark in [false, true]) {
    testWidgets('daily grade opens the six grades directly and design fills the row, dark=$dark', (t) async {
      await start(t, dark ? 320 : 390, dark: dark);
      final grade = find.byKey(const Key('daily-grade'));
      final design = find.byKey(const Key('daily-design'));
      expect(t.getSize(grade).height, greaterThanOrEqualTo(48));
      expect(find.descendant(of: grade, matching: find.text(gradeName(6))), findsOneWidget);
      await hit(t, grade);
      expect(find.text('اختر الصف الدراسي'), findsOneWidget);
      expect(find.text('اختر موضوع الدرس'), findsNothing);
      for (var g = 1; g <= 6; g++) {
        expect(find.text(gradeName(g)), findsWidgets);
      }
      await shot(t, 'grades-$dark');
      await hit(t, find.text(gradeName(1)).last);
      expect(find.descendant(of: grade, matching: find.text(gradeName(1))), findsOneWidget);
      expect(find.text('طباعة الصف كاملًا'), findsNothing);
      expect(find.byKey(const Key('print-0')), findsOneWidget);
      expect(t.getSize(design).width, t.getSize(find.byKey(const Key('inline-0'))).width);
      await shot(t, 'daily-$dark');
      await t.ensureVisible(design);
      await t.pumpAndSettle();
      await shot(t, 'design-$dark');
      await hit(t, design);
      expect(find.textContaining('٤٧ تصميمًا'), findsOneWidget);
      await hit(t, find.text(paperStyles.first.name).last);
      expect(find.descendant(of: design, matching: find.text(paperStyles.first.name)), findsOneWidget);
      await hit(t, find.byKey(const Key('nav-1')));
      expect(find.text(gradeName(6)), findsWidgets);
      expect(find.textContaining('تصميم الورقة ·'), findsOneWidget);
      expect(find.text('ضبط الدوام'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('daily and annual open their paper first and edit in place', (t) async {
    await start(t, 320);
    for (final p in [0, 1]) {
      if (p == 1) await hit(t, find.byKey(const Key('nav-1')));
      final name = p == 0 ? 'اليومية' : 'السنوية';
      expect(find.text('ورقة الخطة $name'), findsOneWidget);
      expect(find.text('محرّر الخطة $name'), findsNothing);
      await t.ensureVisible(find.byKey(Key('inline-$p')));
      await t.pumpAndSettle();
      await shot(t, 'sheet-$p');
      if (p == 1) await hit(t, find.bySemanticsLabel('التالي'));
      await hit(t, find.text('تعديل الخطة'));
      expect(find.text('محرّر الخطة $name'), findsOneWidget);
      expect(find.byKey(Key('inline-$p')), findsNothing);
      if (p == 1) expect(find.text('دروس الصفحة ٢'), findsOneWidget);
      await hit(t, find.text('العودة للورقة'));
      expect(find.text('ورقة الخطة $name'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });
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
    await hit(t, find.text('تعديل الخطة'));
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
    await hit(t, find.textContaining('تصميم الورقة ·').last);
    expect(find.textContaining('٤٧ تصميمًا'), findsOneWidget);
    await shot(t, 'gallery');
    expect(t.takeException(), isNull);
  });
}
