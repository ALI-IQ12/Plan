import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'brand.dart';
import 'plans.dart';
import 'daily_sheet.dart';
import 'paper_gallery.dart';
import 'paper_layout.dart';
import 'plan_pdf.dart';
import 'workspace_data.dart';
part 'workspace_day.dart';
part 'workspace_calendar.dart';
part 'workspace_forms.dart';
part 'workspace_print.dart';

const _teal = Color(0xff067769), _blue = Color(0xff14577e), _white = Colors.white;
const _gap = SizedBox(height: 12), _space = SizedBox(width: 8);
const _tabs = ['الخطة اليومية', 'الخطة السنوية', 'التقويم العراقي'];
const _calendar = Icons.calendar_month_outlined;
const _print = Icons.print_outlined;
const _edit = Icons.edit_outlined;
const _down = Icons.keyboard_arrow_down_rounded;

class Workspace extends StatefulWidget {
  const Workspace({super.key, this.data});
  final WorkspaceData? data;
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  WorkspaceData? data;
  WorkspaceData get m => data!;
  String? issue;
  bool busy = false, manage = false, allEvents = false, onlySaved = false;
  int page = 0;
  String query = '', filter = 'الكل';
  int chapter = 0;
  late DateTime selected, month;
  final scroll = ScrollController();
  final search = TextEditingController();
  final focusSearch = FocusNode();
  bool get dark => data?.db['dark'] == true;
  Color get bg => dark ? const Color(0xff102029) : const Color(0xfff4f7f8);
  Color get ink => dark ? const Color(0xffeaf5f6) : const Color(0xff172f3e);
  Color get muted => dark ? const Color(0xffb1c5c9) : const Color(0xff536a77);
  Color get accent => dark ? const Color(0xff68d9c1) : _teal;
  Color get panel => dark ? const Color(0xff1a303b) : _white;
  Color get edge => dark ? const Color(0xff354c56) : const Color(0xffe0e8ea);
  Color get soft => dark ? const Color(0xff1e4848) : const Color(0xffe5f6f1);
  double get width => MediaQuery.sizeOf(context).width;
  bool get small => width < 360;
  Schedule get table => m.schedule;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    scroll.dispose();
    search.dispose();
    focusSearch.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final value = widget.data ?? await WorkspaceData.load();
      if (!mounted) return;
      data = value;
      selectLessonDate();
      setState(() {
        issue = null;
      });
      persist();
    } catch (e) {
      if (mounted) setState(() => issue = 'تعذّر فتح البيانات المحفوظة. أعد المحاولة');
    }
  }

  void update([VoidCallback? action]) {
    if (mounted) setState(action ?? () {});
  }

  void selectLessonDate() {
    final day = m.slot(m.lesson, m.session == 2 ? 2 : 1).date ?? table.start;
    selectMonth(day);
  }

  void selectMonth(DateTime day) {
    selected = day;
    month = DateTime.utc(day.year, day.month);
  }

  Future<void> persist() async {
    try {
      await m.save();
    } catch (_) {
      if (mounted) note('لم يتم حفظ التغييرات. تحقّق من مساحة الجهاز.');
    }
  }

  void change(VoidCallback action) {
    update(action);
    persist();
  }

  void note(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
  }

  void resetSearch() {
    search.clear();
    query = '';
    filter = 'الكل';
    chapter = 0;
    onlySaved = false;
  }

  void navigate(int next, {DateTime? day}) {
    FocusScope.of(context).unfocus();
    resetSearch();
    update(() {
      page = next;
      manage = false;
      allEvents = false;
      if (next == 2) {
        if (day != null) {
          selectMonth(day);
        } else {
          selectLessonDate();
        }
      }
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void grade(int grade) {
    change(() {
      m.changeGrade(grade);
      resetSearch();
      selectLessonDate();
      manage = false;
    });
  }

  void openLesson(Lesson lesson, [int session = 1]) {
    change(() {
      m.plan['lesson'] = lesson.id;
      m.session = session;
      selectLessonDate();
    });
    navigate(0);
  }

  void bookmark(Lesson l) {
    change(() {
      if (!m.bookmarks.remove(l.id)) m.bookmarks.add(l.id);
    });
  }

  TextStyle style(double size, {Color? color, int weight = 4, double height = 1.55}) => TextStyle(
    fontFamily: 'ReadexPro',
    fontSize: size,
    height: height,
    fontWeight: weight >= 7
        ? FontWeight.w700
        : weight >= 5
        ? FontWeight.w500
        : FontWeight.w400,
    color: color ?? ink,
  );
  Widget txt(
    String text, {
    double size = 13,
    Color? color,
    int weight = 4,
    int? lines,
    TextAlign? align,
    double height = 1.55,
  }) => Text(
    text,
    style: style(size, color: color, weight: weight, height: height),
    textAlign: align,
    maxLines: lines,
    overflow: lines == null ? null : TextOverflow.ellipsis,
  );
  Widget fit(String label, {double size = 13, Color? color, int weight = 5}) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerRight,
    child: txt(label, size: size, color: color, weight: weight, lines: 1),
  );
  Widget tap(
    Widget child,
    VoidCallback? action, {
    String? hint,
    Key? key,
    Color? fill,
    Color? border,
    double radius = 11,
    EdgeInsetsGeometry? pad,
  }) {
    final r = BorderRadius.circular(radius);
    Widget button = Semantics(
      button: true,
      enabled: action != null,
      label: hint,
      excludeSemantics: hint != null,
      child: Opacity(
        opacity: action == null ? 0.43 : 1,
        child: Material(
          color: fill ?? Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: r,
            side: border == null ? BorderSide.none : BorderSide(color: border),
          ),
          child: InkWell(
            key: key,
            borderRadius: r,
            onTap: action,
            child: Padding(padding: pad ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    );
    return button;
  }

  Widget icon(
    IconData symbol,
    String hint,
    VoidCallback? action, {
    double size = 40,
    double glyph = 20,
    Color? color,
    Color? fill,
    Color? border,
  }) => tap(
    SizedBox.square(
      dimension: size,
      child: Icon(symbol, color: color ?? accent, size: glyph, textDirection: TextDirection.ltr),
    ),
    action,
    hint: hint,
    border: border,
    fill: fill,
  );
  Widget btn(
    String label,
    VoidCallback? action, {
    Key? key,
    IconData? symbol,
    Color? fill,
    Color? color,
    bool solid = false,
    bool link = false,
    double h = 44,
    double size = 12.5,
    Color? border,
    double pad = 11,
    int? weight,
  }) {
    final fg =
        color ??
        (solid
            ? _white
            : link
            ? accent
            : ink);
    return tap(
      SizedBox(
        height: h,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: link ? 0 : pad),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (symbol != null) ...[Icon(symbol, size: 18, color: fg), const SizedBox(width: 6)],
              Flexible(
                child: fit(label, size: size, color: fg, weight: weight ?? (solid ? 7 : 5)),
              ),
            ],
          ),
        ),
      ),
      action,
      key: key,
      fill:
          fill ??
          (solid
              ? _teal
              : link
              ? null
              : panel),
      border: border ?? (solid || link || fill != null ? null : edge),
    );
  }

  Widget title(String label, IconData symbol, [Widget? end]) => Row(
    children: [
      Icon(symbol, size: 19, color: accent),
      const SizedBox(width: 6),
      Expanded(child: fit(label, size: 16, weight: 7)),
      if (end != null) end,
    ],
  );
  Widget card(List<Widget> children, {double padding = 14, double radius = 18, Color? fill}) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: fill ?? panel,
      border: Border.all(color: edge),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [BoxShadow(color: Color(0x07193e51), offset: Offset(0, 2), blurRadius: 4)],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
  Widget list(List<Widget> items, {double gap = 12}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, item) in items.indexed) ...[if (i > 0) SizedBox(height: gap), item],
    ],
  );
  Widget duo(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      _space,
      Expanded(child: b),
    ],
  );
  Widget pairColumns(Widget main, Widget side, {bool reverse = false}) => width > 860
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 7, child: main),
            const SizedBox(width: 18),
            Expanded(flex: 4, child: side),
          ],
        )
      : list(reverse ? [side, main] : [main, side]);
  Widget labelBox(String s, {Color? color}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(16)),
    child: fit(s, size: 11, color: color ?? accent),
  );
  Widget header() {
    final active = dark
        ? [accent, const Color(0xff82caff), const Color(0xffc7aeff)][page]
        : const [_teal, Color(0xff1163a2), Color(0xff6943af)][page];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: dark
              ? const [Color(0xff102d37), Color(0xff114f4f)]
              : const [Color(0xff123f48), Color(0xff065952), Color(0xff13816f)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    height: 66,
                    child: Row(
                      children: [
                        const CustomPaint(size: Size.square(35), painter: _Mark()),
                        _space,
                        txt('خطتي', color: _white, size: small ? 21 : 25, weight: 7),
                        const Spacer(),
                        icon(
                          dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                          dark ? 'الوضع الفاتح' : 'الوضع الداكن',
                          () => change(() => m.db['dark'] = !dark),
                          size: 44,
                          color: _white,
                          glyph: 22,
                        ),
                        _space,
                        tap(
                          SizedBox(
                            height: 44,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.person_outline, color: _white, size: 20),
                                  const SizedBox(width: 5),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(maxWidth: small ? 78 : 115),
                                    child: txt(
                                      m.db['teacher'] == '' ? 'بيانات المعلّم' : m.db['teacher'],
                                      size: 12,
                                      color: _white,
                                      weight: 5,
                                      lines: 1,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(_down, size: 16, color: _white),
                                ],
                              ),
                            ),
                          ),
                          profile,
                          fill: const Color(0x0dffffff),
                          border: const Color(0x38ffffff),
                          radius: 14,
                        ),
                      ],
                    ),
                  ),
                ),
                CustomPaint(
                  painter: _Tabs(page, bg),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: Semantics(
                              identifier: ['plan_daily', 'plan_annual', 'plan_calendar'][i],
                              selected: i == page,
                              child: tap(
                                SizedBox(
                                  height: 68,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CustomPaint(
                                        size: const Size.square(24),
                                        painter: _NavIcon(i, page == i ? active : _white),
                                      ),
                                      const SizedBox(height: 4),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: fit(
                                          _tabs[i],
                                          size: 13,
                                          color: i == page ? active : _white,
                                          weight: 7,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                () => navigate(i),
                                key: Key('nav-$i'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data == null)
      return Scaffold(
        body: Center(child: issue == null ? const CircularProgressIndicator() : btn(issue!, load)),
      );
    return Theme(
      data: plannerTheme(dark),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: PopScope(
          canPop: page == 0 && !busy,
          onPopInvokedWithResult: (popped, result) {
            if (!popped && !busy) navigate(0);
          },
          child: Scaffold(
            backgroundColor: bg,
            body: Column(
              children: [
                header(),
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      controller: scroll,
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1160),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 16, 12, 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (page != 2) ...[
                                  duo(
                                    btn(
                                      'حفظ ${_tabs[page]} PDF',
                                      () => chooseOutput(page == 1, false),
                                      key: Key('save-$page'),
                                      symbol: Icons.file_download_outlined,
                                      solid: true,
                                      pad: 6,
                                    ),
                                    btn(
                                      page == 0 ? 'طباعة اليومية' : 'طباعة السنوية',
                                      () => chooseOutput(page == 1, true),
                                      key: Key('print-$page'),
                                      symbol: _print,
                                      solid: true,
                                      fill: _blue,
                                      pad: 6,
                                    ),
                                  ),
                                  _gap,
                                ],
                                TweenAnimationBuilder<double>(
                                  key: ValueKey(page),
                                  duration: Duration(
                                    milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 155,
                                  ),
                                  tween: Tween(begin: 0, end: 1),
                                  builder: (_, v, c) => Opacity(opacity: v, child: c),
                                  child: page == 0
                                      ? dailyView()
                                      : page == 1
                                      ? annualView()
                                      : calendarView(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Mark extends CustomPainter {
  const _Mark();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = _white;
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10)), p);
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8, 6, 19, 22), const Radius.circular(3)),
      p..color = _teal,
    );
    p
      ..color = _white
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final y in [11.0, 15.0, 22.0]) c.drawLine(Offset(13, y), Offset(y == 15 ? 18 : 22, y), p);
    c.drawRect(const Rect.fromLTWH(18, 22, 5, 7), p..color = const Color(0xffffb743));
  }

  @override
  bool shouldRepaint(_Mark old) => false;
}

class _Tabs extends CustomPainter {
  const _Tabs(this.index, this.color);
  final int index;
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final w = (s.width - 24) / 3, x = 12 + (2 - index) * w, y = s.height;
    final path = Path()
      ..moveTo(x - 12, y)
      ..quadraticBezierTo(x, y, x, y - 12)
      ..lineTo(x, 18)
      ..quadraticBezierTo(x, 0, x + 18, 0)
      ..lineTo(x + w - 18, 0)
      ..quadraticBezierTo(x + w, 0, x + w, 18)
      ..lineTo(x + w, y - 12)
      ..quadraticBezierTo(x + w, y, x + w + 12, y)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Tabs old) => index != old.index || color != old.color;
}

class _NavIcon extends CustomPainter {
  const _NavIcon(this.index, this.color);
  final int index;
  final Color color;
  @override
  void paint(Canvas c, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final gold = Paint()..color = const Color(0xffffb743);
    if (index == 0) {
      c.drawPath(
        Path()
          ..moveTo(12, 6)
          ..quadraticBezierTo(7, 3, 2, 5)
          ..lineTo(2, 19)
          ..quadraticBezierTo(7, 17, 12, 20)
          ..quadraticBezierTo(17, 17, 22, 19)
          ..lineTo(22, 5)
          ..quadraticBezierTo(17, 3, 12, 6)
          ..lineTo(12, 20),
        p,
      );
      for (final y in [9.0, 12.0]) c.drawLine(Offset(5, y), Offset(8, y + .4), p);
      c.drawPath(
        Path()
          ..moveTo(15.5, 5)
          ..lineTo(19.5, 5)
          ..lineTo(19.5, 13)
          ..lineTo(17.5, 11.5)
          ..lineTo(15.5, 13)
          ..close(),
        gold,
      );
    } else if (index == 1) {
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(4, 3, 21, 21), const Radius.circular(2)), p);
      for (final y in [7.0, 11.0, 15.0]) {
        c.drawLine(Offset(2, y), Offset(6, y), p);
        c.drawLine(Offset(13, y + 1), Offset(17, y + 1), p);
        c.drawRect(Rect.fromLTWH(9, y, 2, 2), gold);
      }
    } else {
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(3, 5, 21, 21), const Radius.circular(2)), p);
      c.drawPath(
        Path()
          ..moveTo(7, 2)
          ..lineTo(7, 8)
          ..moveTo(17, 2)
          ..lineTo(17, 8)
          ..moveTo(3, 10)
          ..lineTo(21, 10),
        p,
      );
      c.drawPath(
        Path()
          ..moveTo(9, 15)
          ..lineTo(11, 17)
          ..lineTo(15, 13),
        p..color = gold.color,
      );
    }
  }

  @override
  bool shouldRepaint(_NavIcon old) => index != old.index || color != old.color;
}
