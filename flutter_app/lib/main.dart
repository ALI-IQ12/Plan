import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'brand.dart';
import 'daily_sheet.dart';
import 'paper_gallery.dart';
import 'paper_layout.dart';
import 'paper_margins.dart';
import 'paper_tools.dart';
import 'plan_controls.dart';
import 'plan_pdf.dart';
import 'plans.dart';
import 'workspace.dart';
import 'preview.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KhattatiApp());
}

class KhattatiApp extends StatelessWidget {
  const KhattatiApp({super.key, this.nativeWorkspace = true});
  final bool nativeWorkspace;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: nightMode,
    builder: (ctx, dark, child) => MaterialApp(
      title: 'خطتي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'IQ'),
      supportedLocales: const [Locale('ar', 'IQ')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: plannerTheme(false),
      darkTheme: plannerTheme(true),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: nativeWorkspace ? const Workspace() : const _Startup(),
    ),
  );
}

class _Startup extends StatefulWidget {
  const _Startup();
  @override
  State<_Startup> createState() => _StartupState();
}

class _StartupState extends State<_Startup> {
  static Future<(Catalog, PlanStore)> load() async {
    final catalog = await Catalog.load();
    final store = await PlanStore.load(catalog);
    nightMode.value = store.dark;
    return (catalog, store);
  }

  Future<(Catalog, PlanStore)> _initial = load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _initial,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data != null) return PlanHome(catalog: data.$1, store: data.$2);
      return Scaffold(
        body: Center(
          child: snapshot.hasError
              ? FilledButton.icon(
                  onPressed: () => setState(() => _initial = load()),
                  icon: const Icon(Icons.refresh),
                  label: const Text('تعذّر فتح الخطط. أعد المحاولة'),
                )
              : const CircularProgressIndicator(semanticsLabel: 'فتح الخطط'),
        ),
      );
    },
  );
}

class PlanHome extends StatefulWidget {
  const PlanHome({super.key, required this.catalog, required this.store});
  final Catalog catalog;
  final PlanStore store;
  @override
  State<PlanHome> createState() => _PlanHomeState();
}

class _PlanHomeState extends State<PlanHome> {
  int tab = 0;
  AnnualPlan? annualReport;
  bool saveNotice = false;
  final scroll = ScrollController();
  Catalog get catalog => widget.catalog;
  PlanStore get store => widget.store;
  DailySettings get daily => store.daily;
  AnnualSettings get annual => store.annual;

  @override
  void initState() {
    super.initState();
    if (store.generated) {
      try {
        annualReport = AnnualPlan.distribute(annual, catalog, teacher: daily.teacher);
      } on FormatException {
        store.generated = false;
      }
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void persist() async {
    try {
      await store.save();
      saveNotice = false;
    } catch (_) {
      if (!mounted || saveNotice) return;
      saveNotice = true;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تعذّر حفظ الإعدادات على الجهاز.')));
    }
  }

  void edit(VoidCallback action, {bool resetAnnual = false}) {
    setState(() {
      action();
      if (resetAnnual) {
        annualReport = null;
        store.generated = false;
      }
    });
    persist();
  }

  void switchTab(int value) {
    FocusScope.of(context).unfocus();
    setState(() => tab = value);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> openLinkedPlanner(String page) async {
    FocusScope.of(context).unfocus();
    final grade = tab == 1 ? annual.grade : daily.lesson.grade;
    try {
      await PlanStore.channel.invokeMethod<void>(
        'planner',
        jsonEncode({
          'page': page,
          'grade': grade,
          if (daily.lesson.grade == grade) 'lesson': daily.lesson.id,
          'annual': annual.toJson(),
          'teacher': daily.teacher,
          'group': daily.group,
          'dark': store.dark,
          'model': daily.style?.name,
          'dailyPaper': daily.paper.id,
        }),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تعذّر فتح التخطيط المرتبط على هذا الجهاز.')));
    }
  }

  void dailyPreview({bool samples = false, bool content = false}) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DailyPreview(
          sheets: DailySheet.build(daily, catalog, samples: samples),
          samples: samples,
          content: content,
          onStyle: (value) => edit(() => daily.paper = value),
          catalog: catalog,
          onMargins: (value) => edit(() => daily.margins = value),
        ),
      ),
    );
  }

  Future<void> annualPreview(AnnualPlan report, {bool content = false}) async {
    FocusScope.of(context).unfocus();
    final selection = await Navigator.of(context).push<Assignment>(
      MaterialPageRoute(
        builder: (_) => AnnualPreview(
          plan: report,
          content: content,
          initialStyle: annual.paper,
          initialMargins: annual.margins,
          onMargins: (value) => edit(() => annual.margins = value),
          onStyle: (value) => edit(() => annual.paper = value),
        ),
      ),
    );
    if (!mounted || selection == null) return;
    edit(() {
      daily.lesson = selection.lesson;
      daily.date = selection.date;
    });
    switchTab(0);
    dailyPreview();
  }

  AnnualPlan currentAnnualPlan() {
    final report = annualReport;
    if (report != null) return report;
    final next = AnnualPlan.distribute(annual, catalog, teacher: daily.teacher);
    edit(() {
      annualReport = next;
      store.generated = true;
    });
    return next;
  }

  void openAnnual({bool sample = false, bool content = false}) {
    try {
      annualPreview(
        sample ? AnnualPlan.example(annual.grade, catalog, teacher: daily.teacher) : currentAnnualPlan(),
        content: content,
      );
    } on FormatException catch (error) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message.toString())));
    }
  }

  Future<void> margins() async {
    final yearly = tab == 1;
    final next = await choosePaperMargins(context, yearly ? annual.margins : daily.margins);
    if (mounted && next != null)
      edit(() {
        if (yearly) {
          annual.margins = next;
        } else {
          daily.margins = next;
        }
      });
  }

  Widget options(bool yearly) {
    final colors = Theme.of(context).colorScheme;
    Widget item(IconData icon, String title, VoidCallback tap) => Expanded(
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 45,
          child: Row(
            children: [
              Icon(icon, color: colors.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                ),
              ),
              Icon(
                Icons.chevron_left,
                size: 18,
                color: colors.onSurfaceVariant,
                textDirection: TextDirection.ltr,
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        Divider(color: colors.outlineVariant, height: 1),
        Row(
          children: [
            item(Icons.fit_screen_outlined, 'الهوامش', margins),
            Container(
              width: 1,
              height: 20,
              color: colors.outlineVariant,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
            if (yearly)
              item(
                Icons.list_alt,
                'جدول الخطة',
                () => openAnnual(content: true, sample: annual.start == null && annual.end == null),
              )
            else
              item(Icons.tune, 'خيارات الدرس', lessonOptions),
          ],
        ),
      ],
    );
  }

  Future<void> lessonOptions() async {
    var style = daily.style;
    var count = daily.count;
    final selected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('خيارات الدرس', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 18),
                PlanPicker<String>(
                  label: 'نموذج الورقة',
                  value: style?.name ?? 'mixed',
                  icon: Icons.layers_outlined,
                  values: {'mixed': 'نماذج متنوعة', for (final m in DailyStyle.values) m.name: m.label},
                  onChanged: (v) =>
                      refresh(() => style = DailyStyle.values.where((m) => m.name == v).firstOrNull),
                ),
                const SizedBox(height: 16),
                PlanPicker<int>(
                  label: 'عدد الموضوعات المتتالية',
                  value: count,
                  icon: Icons.description_outlined,
                  values: const {1: 'موضوع واحد', 3: '٣ موضوعات', 6: '٦ موضوعات'},
                  onChanged: (v) => refresh(() => count = v),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.layers_outlined),
                  label: const Text('عرض النماذج الثلاثة'),
                ),
                FilledButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تطبيق')),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || selected == null) return;
    if (selected) {
      dailyPreview(samples: true);
      return;
    }
    edit(() {
      daily.style = style;
      daily.count = count;
    });
  }

  Widget paperTools() {
    final yearly = tab == 1;
    final grade = yearly ? annual.grade : daily.lesson.grade;
    Future<Uint8List> annualFile() =>
        PlanPdf.annual(currentAnnualPlan(), annual.paper, margins: annual.margins);
    return PaperTools(
      grade: grade,
      topicCount: catalog.inGrade(grade).length,
      annual: yearly,
      margins: yearly ? annual.margins : daily.margins,
      onMargins: (value) => edit(() {
        if (yearly) {
          annual.margins = value;
        } else {
          daily.margins = value;
        }
      }),
      onPreview: yearly
          ? () => openAnnual(sample: annual.start == null && annual.end == null)
          : () => dailyPreview(),
      buildPdf: yearly ? annualFile : () => PlanPdf.daily(DailySheet.build(daily, catalog)),
      buildCollection: yearly
          ? null
          : (filename, progress, options) => PlanPdf.dailyCollection(
              DailySettings(catalog, daily.toJson()),
              catalog,
              filename,
              onProgress: progress,
              options: options,
            ),
    );
  }

  Future<void> teacherInfo() async {
    var teacher = daily.teacher, group = daily.group;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('بيانات المعلّم'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            textField('اسم المعلّم', teacher, 80, (v) => teacher = v),
            const SizedBox(height: 14),
            textField('الشعبة', group, 40, (v) => group = v),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ البيانات')),
        ],
      ),
    );
    if (mounted && ok == true)
      edit(() {
        daily.teacher = teacher.trim();
        daily.group = group.trim();
        annualReport = null;
      });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width > 810;
    final teacher = daily.teacher.isEmpty ? 'بيانات المعلّم' : daily.teacher;
    Widget tabs() => Row(
      children: [
        PlanTab(
          identifier: 'plan_daily',
          label: 'الخطة اليومية',
          icon: Icons.menu_book_outlined,
          selected: tab == 0,
          tap: () => switchTab(0),
        ),
        const SizedBox(width: 8),
        PlanTab(
          identifier: 'plan_annual',
          label: 'الخطة السنوية',
          icon: Icons.calendar_month_outlined,
          selected: tab == 1,
          tap: () => switchTab(1),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        bottom: wide
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(58),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: Center(
                    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 600), child: tabs()),
                  ),
                ),
              ),
        toolbarHeight: 58,
        titleSpacing: 14,
        shape: Border(bottom: BorderSide(color: colors.outlineVariant)),
        title: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: const Color(0xff087c72),
                borderRadius: BorderRadius.circular(13),
              ),
              padding: const EdgeInsets.all(2),
              child: const CustomPaint(size: Size(34, 34), painter: _BrandBook()),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: FittedBox(
                child: Text('خطتي', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
              ),
            ),
            if (wide) ...[const Spacer(), SizedBox(width: 337, child: tabs()), const Spacer()],
          ],
        ),
        actions: [
          IconButton.outlined(
            onPressed: () => edit(() {
              store.dark = !store.dark;
              nightMode.value = store.dark;
            }),
            tooltip: store.dark ? 'الوضع الفاتح' : 'الوضع الداكن',
            style: IconButton.styleFrom(
              side: BorderSide(color: colors.outlineVariant),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(store.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
          ),
          const SizedBox(width: 6),
          OutlinedButton(
            onPressed: teacherInfo,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 9),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_outline_rounded, size: 19),
                const SizedBox(width: 5),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 135 : 85),
                  child: Text(
                    teacher,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.onSurface, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 3),
                Icon(Icons.expand_more_rounded, color: colors.onSurfaceVariant, size: 16),
              ],
            ),
          ),
          const SizedBox(width: 13),
        ],
      ),
      body: SingleChildScrollView(
        controller: scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(14, wide ? 24 : 14, 14, 25),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 1170 : 570),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final form = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlanBanner(annual: tab == 1, grade: tab == 1 ? annual.grade : daily.lesson.grade),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('linked-plan'),
                            onPressed: () => openLinkedPlanner(tab == 0 ? 'day' : 'annual'),
                            icon: const Icon(Icons.link, size: 19),
                            label: Text(tab == 0 ? 'محرّر الخطة المرتبطة' : 'ربط الخطة اليومية'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          key: const Key('iraqi-calendar'),
                          onPressed: () => openLinkedPlanner('calendar'),
                          icon: const Icon(Icons.calendar_month, size: 18),
                          label: const Text('التقويم العراقي'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TweenAnimationBuilder<double>(
                      key: ValueKey(tab),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 190),
                      tween: Tween(begin: 0, end: 1),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Transform.translate(
                        offset: Offset(0, 6 * (1 - value)),
                        child: Opacity(opacity: value, child: child),
                      ),
                      child: tab == 0 ? dailyForm() : annualForm(),
                    ),
                    if (wide) ...[const SizedBox(height: 14), paperTools()],
                  ],
                );
                final preview = documentTeaser();
                if (wide)
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 10, child: form),
                      const SizedBox(width: 22),
                      Expanded(flex: 11, child: preview),
                    ],
                  );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [form, const SizedBox(height: 14), preview],
                );
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : Material(
              color: colors.surface,
              elevation: 4,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: paperTools(),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget documentTeaser() {
    AnnualPlan? report = annualReport;
    final sample = tab == 1 && annual.start == null && annual.end == null;
    if (sample) report = AnnualPlan.example(annual.grade, catalog, teacher: daily.teacher);
    if (tab == 1 && report == null) {
      try {
        report = AnnualPlan.distribute(annual, catalog, teacher: daily.teacher);
      } on FormatException catch (e) {
        return FormCard(
          title: 'جدول الخطة السنوية',
          icon: Icons.calendar_today_outlined,
          children: [Text(e.message.toString())],
        );
      }
    }
    final pages = tab == 0
        ? [for (final s in DailySheet.build(daily, catalog)) ...PaperLayout.daily(s)]
        : PaperLayout.annual(report!, annual.paper, margins: annual.margins);
    void open() => tab == 0 ? dailyPreview() : openAnnual(sample: sample);
    final viewer = LivePaper(
      key: ValueKey((tab, daily.lesson.id, annual.grade, daily.count)),
      papers: pages,
      open: open,
      content: () => tab == 0 ? dailyPreview(content: true) : openAnnual(content: true, sample: sample),
      annual: tab == 1,
    );
    if (!sample) return viewer;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('مثال للمعاينة · حدّد بداية الدوام ونهايته لإنشاء خطتك.'),
        ),
        viewer,
      ],
    );
  }

  Widget dailyForm() {
    final lesson = daily.lesson;
    final list = catalog.inGrade(lesson.grade);
    final index = list.indexOf(lesson);
    Widget step(int n) => IconButton.outlined(
      tooltip: n < 0 ? 'الموضوع السابق' : 'الموضوع التالي',
      style: IconButton.styleFrom(
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: index + n < 0 || index + n >= list.length
          ? null
          : () => edit(() => daily.lesson = list[index + n]),
      icon: Icon(n < 0 ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded, size: 15),
    );
    return FormCard(
      key: const ValueKey('daily'),
      title: 'تفاصيل الدرس',
      icon: Icons.menu_book_outlined,
      trailing: TextButton(
        onPressed: () => dailyPreview(content: true),
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: const Text('محتوى الدرس', style: TextStyle(fontSize: 12)),
      ),
      children: [
        PlanPair(
          first: PlanPicker<int>(
            label: 'الصف الدراسي',
            value: lesson.grade,
            icon: Icons.school_outlined,
            displayValue: 'الصف ${grades[lesson.grade - 1]}',
            notes: {for (var g = 1; g <= 6; g++) g: '${number(catalog.inGrade(g).length)} موضوعًا'},
            values: {for (var g = 1; g <= 6; g++) g: gradeName(g)},
            onChanged: (grade) =>
                edit(() => daily.lesson = catalog.defaultLesson(grade, catalog.chapters(grade).keys.first)),
          ),
          second: PlanPicker<int>(
            label: 'الفصل',
            value: lesson.chapter,
            searchable: true,
            values: catalog.chapters(lesson.grade),
            icon: Icons.layers_outlined,
            onChanged: (chapter) => edit(() => daily.lesson = catalog.defaultLesson(lesson.grade, chapter)),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: PlanPicker<String>(
                label: 'موضوع الدرس',
                value: lesson.id,
                searchable: true,
                icon: Icons.book_outlined,
                allValues: {for (final item in list) item.id: item.title},
                notes: {
                  for (final item in list) item.id: 'الفصل ${number(item.chapter)} · ${item.chapterName}',
                },
                values: {
                  for (final item in catalog.inChapter(lesson.grade, lesson.chapter)) item.id: item.title,
                },
                onChanged: (value) => edit(() => daily.lesson = catalog.byId[value]!),
              ),
            ),
            const SizedBox(width: 8),
            step(-1),
            step(1),
          ],
        ),
        PlanPair(
          first: PlanDateCard(
            label: 'الحصة الأولى',
            value: daily.date,
            clearable: true,
            onChanged: (value) => edit(() => daily.date = value),
          ),
          second: PlanDateCard(
            label: 'الحصة الثانية',
            value: daily.secondDate,
            clearable: true,
            onChanged: (value) => edit(() => daily.secondDate = value),
          ),
        ),
        designRail(
          context,
          daily.paper,
          (style) => edit(() => daily.paper = style),
          daily: DailySheet.build(daily, catalog).first,
        ),
        options(false),
      ],
    );
  }

  AnnualPlan galleryPlan() {
    try {
      return AnnualPlan.distribute(annual, catalog, teacher: daily.teacher);
    } on FormatException {
      return AnnualPlan.example(annual.grade, catalog, teacher: daily.teacher);
    }
  }

  Widget annualForm() => FormCard(
    key: const ValueKey('annual'),
    title: 'العام الدراسي',
    icon: Icons.date_range_outlined,
    trailing: TextButton.icon(
      key: const Key('annual-sample'),
      onPressed: () => openAnnual(sample: true),
      icon: const Icon(Icons.visibility_outlined, size: 17),
      label: const Text('عرض مثال'),
    ),
    children: [
      PlanPicker<int>(
        label: 'الصف الدراسي',
        value: annual.grade,
        icon: Icons.school_outlined,
        values: {for (var g = 1; g <= 6; g++) g: gradeName(g)},
        onChanged: (value) => edit(() => annual.grade = value, resetAnnual: true),
      ),
      PlanPair(
        first: PlanDateCard(
          label: 'بداية الدوام',
          value: annual.start,
          clearable: true,
          onChanged: (value) => edit(() => annual.start = value, resetAnnual: true),
        ),
        second: PlanDateCard(
          label: 'نهاية الدوام',
          value: annual.end,
          clearable: true,
          onChanged: (value) => edit(() => annual.end = value, resetAnnual: true),
        ),
      ),

      ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        childrenPadding: const EdgeInsets.only(bottom: 7),
        leading: Icon(Icons.tune, color: Theme.of(context).colorScheme.primary, size: 19),
        title: const Text('أيام التدريس والعطل', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 3,
            children: [
              for (final (i, label) in weekdays.indexed)
                FilterChip(
                  label: Text(label),
                  selected: annual.days.contains(i),
                  onSelected: (selected) => edit(() {
                    if (selected) {
                      annual.days.add(i);
                    } else {
                      annual.days.remove(i);
                    }
                  }, resetAnnual: true),
                ),
            ],
          ),
          for (final period in annual.breaks)
            Padding(
              key: ObjectKey(period),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PlanPicker<String>(
                        label: 'نوع الفترة',
                        value: period.type,
                        icon: Icons.event_outlined,
                        values: SchoolBreak.types,
                        onChanged: (value) => edit(() {
                          period.type = value;
                          if (period.name.isEmpty || SchoolBreak.types.containsValue(period.name)) {
                            period.name = value == 'other' ? '' : SchoolBreak.types[value]!;
                          }
                        }, resetAnnual: true),
                      ),
                      if (period.examKind != null)
                        const Text('تُخصّص أيام التدريس في الأسبوع السابق للامتحانات للمراجعة.'),
                      const SizedBox(height: 8),
                      KeyedSubtree(
                        key: ValueKey(period.type),
                        child: textField(
                          'اسم الفترة',
                          period.name,
                          60,
                          (value) => edit(() => period.name = value, resetAnnual: true),
                        ),
                      ),
                      const SizedBox(height: 8),
                      PlanPair(
                        first: PlanDateCard(
                          label: 'من',
                          value: period.start,
                          clearable: true,
                          onChanged: (value) => edit(() => period.start = value, resetAnnual: true),
                        ),
                        second: PlanDateCard(
                          label: 'إلى',
                          value: period.end,
                          clearable: true,
                          onChanged: (value) => edit(() => period.end = value, resetAnnual: true),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: () => edit(() => annual.breaks.remove(period), resetAnnual: true),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('حذف الفترة'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 7),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: annual.breaks.length < 40
                  ? () => edit(() => annual.breaks.add(SchoolBreak()), resetAnnual: true)
                  : null,
              icon: const Icon(Icons.add, size: 18),
              label: Text(annual.breaks.length < 40 ? 'إضافة فترة' : 'الحد الأقصى ٤٠ فترة'),
            ),
          ),
        ],
      ),
      designRail(
        context,
        annual.paper,
        (value) => edit(() => annual.paper = value),
        annual: galleryPlan(),
        margins: annual.margins,
      ),
      options(true),
    ],
  );
}

Widget textField(String label, String initial, int max, ValueChanged<String> onChanged) => TextFormField(
  initialValue: initial,
  maxLength: max,
  onChanged: onChanged,
  decoration: InputDecoration(labelText: label, counterText: ''),
);

class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.title, required this.icon, required this.children, this.trailing});
  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final gutter = MediaQuery.sizeOf(context).width < 370 ? 12.0 : 17.0;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(gutter, 11, gutter, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            for (final child in children) ...[const SizedBox(height: 11), child],
          ],
        ),
      ),
    );
  }
}

class _BrandBook extends CustomPainter {
  const _BrandBook();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 52, size.height / 52);
    final white = Paint()..color = Colors.white;
    final green = Paint()..color = const Color(0xff087c72);
    canvas.drawRRect(RRect.fromLTRBR(11, 10, 40, 42, const Radius.circular(4)), white);
    canvas.drawRRect(RRect.fromLTRBR(14, 33, 37, 38, const Radius.circular(2.5)), green);
    canvas.drawRRect(RRect.fromLTRBR(18, 16, 32, 19, const Radius.circular(1.5)), green);
    canvas.drawRRect(RRect.fromLTRBR(18, 23, 28, 26, const Radius.circular(1.5)), green);
    canvas.drawPath(
      Path()
        ..moveTo(26, 33)
        ..lineTo(34, 33)
        ..lineTo(34, 46)
        ..lineTo(30, 43)
        ..lineTo(26, 46)
        ..close(),
      Paint()..color = const Color(0xffffba56),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrandBook oldDelegate) => false;
}
