part of 'workspace.dart';

typedef _Palette = ({String name, int base, int deep, int high, int light});
const _palettes = <String, _Palette>{
  'jade': (name: 'زمردي', base: 0xff067769, deep: 0xff10424b, high: 0xff0b9585, light: 0xff81dfcb),
  'blue': (name: 'أزرق', base: 0xff1764a1, deep: 0xff142e56, high: 0xff2384b6, light: 0xff98d8ff),
  'plum': (name: 'بنفسجي', base: 0xff70469e, deep: 0xff342054, high: 0xff9765ba, light: 0xffd9baff),
  'slate': (name: 'نيلي', base: 0xff394f98, deep: 0xff252e55, high: 0xff6577cb, light: 0xffc3cbff),
};
const _names = {
  'hero': 'بطاقة الدرس',
  'times': 'مواعيد الدرس',
  'paper': 'ورقة الخطة',
  'progress': 'إنجاز المنهج',
  'mini': 'التقويم المصغّر',
  'late': 'الحصص المتأخرة',
  'track': 'إنجاز الفصول',
  'review': 'أسبوع المراجعة',
  'stats': 'إحصائيات الخطة',
  'events': 'العطل والامتحانات',
  'details': 'إعدادات الدوام',
  'calendar': 'التقويم',
};
const _layouts = [
  ['hero', 'times', 'paper', 'progress', 'mini', 'late'],
  ['stats', 'review', 'paper', 'track', 'progress', 'details', 'late'],
  ['calendar', 'events', 'details'],
];

extension _Appearance on _WorkspaceState {
  List<String> order(int section) {
    final keys = _layouts[section];
    final saved = (prefs['order$section'] as List? ?? const []).whereType<String>().where(keys.contains);
    return {...saved, ...keys}.toList();
  }

  bool hidden(int section, String key) =>
      prefs['hide$section.$key'] == true && key != 'paper' && key != 'calendar';
  Widget board(
    Map<String, Widget Function()> parts, {
    List<Widget> before = const [],
    List<Widget> after = const [],
  }) {
    final main = page == 2 ? 'calendar' : 'paper';
    final rest = [
      if (page != 2) duo(outputButton(false), outputButton(true)),
      ...before,
      for (final k in order(page))
        if ((!wide || k != main) && !hidden(page, k) && parts.containsKey(k))
          KeyedSubtree(key: ValueKey(k), child: parts[k]!()),
      ...after,
    ];
    if (!wide)
      return Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 660), child: list(rest)),
      );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 77, child: list(rest, gap: 16)),
        const SizedBox(width: 21),
        Expanded(flex: 123, child: parts[main]!()),
      ],
    );
  }

  Widget segments(List<String> labels, int active, ValueChanged<int> choose, {List<IconData>? icons}) =>
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            for (final (i, label) in labels.indexed)
              Expanded(
                child: Semantics(
                  selected: i == active,
                  child: btn(
                    label,
                    () => choose(i),
                    symbol: icons?[i],
                    fill: i == active ? panel : Colors.transparent,
                    color: i == active ? accent : muted,
                    weight: i == active ? 7 : 5,
                    pad: 4,
                    h: 40,
                  ),
                ),
              ),
          ],
        ),
      );
  Future<void> preferences() {
    int section = page;
    return sheet(
      'تخصيص الواجهة',
      (refresh) {
        void apply(VoidCallback fn) {
          change(fn);
          refresh();
        }

        final keys = order(section);
        void move(int i, int j) => apply(() {
          keys.insert(j, keys.removeAt(i));
          prefs['order$section'] = keys;
        });
        Widget heading(String s) => txt(s, size: 15, weight: 7);
        return ColoredBox(
          color: panel,
          child: list([
            heading('لون التطبيق'),
            Row(
              children: [
                for (final entry in _palettes.entries) ...[
                  if (entry.key != 'jade') const SizedBox(width: 6),
                  Expanded(
                    child: tap(
                      Column(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(entry.value.base),
                            child: palette == entry.value
                                ? const Icon(Icons.check, size: 18, color: _white)
                                : null,
                          ),
                          const SizedBox(height: 5),
                          fit(entry.value.name, size: 12, color: palette == entry.value ? accent : muted),
                        ],
                      ),
                      () => apply(() => prefs['hue'] = entry.key),
                      key: Key('hue-${entry.key}'),
                      pad: const EdgeInsets.symmetric(vertical: 8),
                      border: palette == entry.value ? accent : edge,
                      fill: palette == entry.value ? soft : panel,
                    ),
                  ),
                ],
              ],
            ),
            heading('المظهر'),
            segments(
              ['فاتح', 'داكن', 'تلقائي'],
              ['light', 'dark', 'auto'].indexOf(mode),
              (i) => apply(() => prefs['mode'] = ['light', 'dark', 'auto'][i]),
              icons: [Icons.wb_sunny_outlined, Icons.dark_mode_outlined, Icons.desktop_windows_outlined],
            ),
            heading('حجم خط الواجهة'),
            segments(
              ['صغير', 'متوسط', 'كبير'],
              ['s', 'm', 'l'].indexOf(prefs['font'] ?? 'm'),
              (i) => apply(() => prefs['font'] = ['s', 'm', 'l'][i]),
            ),
            Divider(color: edge),
            heading('ترتيب الأقسام وظهورها'),
            segments(['اليومية', 'السنوية', 'التقويم'], section, (i) {
              section = i;
              refresh();
            }),
            for (final (i, k) in keys.indexed)
              Container(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: edge)),
                ),
                child: Row(
                  children: [
                    Expanded(child: fit(_names[k]!, color: hidden(section, k) ? muted : ink)),
                    icon(
                      Icons.keyboard_arrow_up,
                      'رفع ${_names[k]}',
                      i == 0 ? null : () => move(i, i - 1),
                      color: muted,
                    ),
                    icon(
                      _down,
                      'خفض ${_names[k]}',
                      i + 1 == keys.length ? null : () => move(i, i + 1),
                      color: muted,
                    ),
                    icon(
                      hidden(section, k) ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      'إخفاء أو إظهار ${_names[k]}',
                      ['paper', 'calendar'].contains(k)
                          ? null
                          : () => apply(() => prefs['hide$section.$k'] = !hidden(section, k)),
                    ),
                  ],
                ),
              ),
            txt(
              'تظل الورقة والتقويم الأساسي متاحَين. على الشاشات الواسعة تظهر الورقة بجانب الأقسام الأخرى.',
              size: 11,
              color: muted,
            ),
          ], gap: 10),
        );
      },
      footer: (refresh) => duo(
        btn(
          'استعادة المظهر',
          () {
            change(() {
              prefs.removeWhere((k, _) => !['favorites', 'recent'].contains(k));
              prefs['mode'] = 'auto';
            });
            refresh();
          },
          symbol: Icons.restore,
          pad: 4,
        ),
        btn('تمّ', pop, solid: true, symbol: Icons.check),
      ),
    );
  }

  Widget header() {
    final active = [
      accent,
      dark ? const Color(0xffa0d7ff) : const Color(0xff175e98),
      dark ? const Color(0xffcebaff) : const Color(0xff6846a2),
    ][page];
    final desktop = width > 960, narrow = width <= 560;
    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: const Size.square(31), painter: _Mark(primary)),
        _space,
        fit('خطتي', size: small ? 20 : 23, color: _white, weight: 7),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon(Icons.tune, 'تخصيص الواجهة', preferences, size: small ? 33 : 38, color: _white),
        icon(
          dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
          dark ? 'الوضع الفاتح' : 'الوضع الداكن',
          () => change(() => prefs['mode'] = dark ? 'light' : 'dark'),
          size: small ? 33 : 38,
          color: _white,
        ),
        const SizedBox(width: 4),
        tap(
          SizedBox(
            height: 36,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_outline, color: _white, size: 19),
                const SizedBox(width: 5),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: small
                        ? 66
                        : width <= 390
                        ? 86
                        : 110,
                  ),
                  child: fit(
                    m.db['teacher'] == '' ? 'بيانات المعلّم' : m.db['teacher'],
                    size: 11.5,
                    color: _white,
                  ),
                ),
                if (width > 350) const Icon(_down, size: 16, color: _white),
              ],
            ),
          ),
          profile,
          fill: const Color(0x0dffffff),
          border: const Color(0x38ffffff),
          radius: 12,
          pad: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ],
    );
    Widget tab(int i) {
      final color = i == page ? active : _white;
      final symbol = CustomPaint(size: Size.square(narrow ? 19 : 21), painter: _NavIcon(i, color));
      final label = fit(
        _tabs[i],
        size: narrow ? math.min(13, width * .031) : 13.5,
        color: color,
        weight: i == page ? 7 : 5,
      );
      return Expanded(
        child: Semantics(
          identifier: ['plan_daily', 'plan_annual', 'plan_calendar'][i],
          selected: i == page,
          child: tap(
            SizedBox(
              height: desktop
                  ? 51
                  : narrow
                  ? 51
                  : 43,
              child: narrow
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [symbol, const SizedBox(height: 3), label],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        symbol,
                        _space,
                        Flexible(child: label),
                      ],
                    ),
            ),
            () => navigate(i),
            key: Key('nav-$i'),
          ),
        ),
      );
    }

    final tabs = CustomPaint(
      painter: _Tabs(page, bg),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [for (int i = 0; i < 3; i++) tab(i)]),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: dark ? [const Color(0xff102b34), deep, primary] : [deep, primary, high],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1196),
            child: ValueListenableBuilder<bool>(
              valueListenable: compact,
              builder: (_, shrink, child) {
                final duration = Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 190);
                if (desktop)
                  return AnimatedContainer(
                    height: shrink ? 54 : 70,
                    duration: duration,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    child: Stack(
                      children: [
                        if (!shrink) Align(alignment: Alignment.centerRight, child: brand),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(width: math.min(530, width - 510), child: tabs),
                        ),
                        if (!shrink) Align(alignment: Alignment.centerLeft, child: actions),
                      ],
                    ),
                  );
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: duration,
                      alignment: Alignment.bottomCenter,
                      child: shrink
                          ? const SizedBox(width: double.infinity)
                          : SizedBox(
                              height: narrow ? 54 : 57,
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: width * .03),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    brand,
                                    Flexible(
                                      child: FittedBox(fit: BoxFit.scaleDown, child: actions),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    SizedBox(height: narrow ? 2 : 4),
                    tabs,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
