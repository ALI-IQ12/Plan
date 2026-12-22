part of 'workspace.dart';

extension _Day on _WorkspaceState {
  String reference(Lesson l) => [
    l.kind == 'درس' ? 'الدرس ${number(l.index)}' : l.kind,
    if (l.book > 0) 'ص ${number(l.book)}${l.id == '6.1.3' ? ' – ١٦' : ''}',
  ].join(' · ');
  Widget dailyView() {
    final side = [miniCalendar(), if (table.rows.any((r) => r.late(m.today))) lateCard()];
    if (width > 860) return pairColumns(list([hero(), paperPanel(false)]), list([dates(), ...side]));
    return list([hero(), dates(), paperPanel(false), ...side]);
  }

  Widget dailyGradeButton() {
    final grade = gradeName(m.grade);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 246),
      child: tap(
        SizedBox(
          height: 52,
          child: Row(
            children: [
              if (!small) ...[
                const Icon(Icons.school_outlined, size: 22, color: _teal),
                const SizedBox(width: 7),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Row(
                        children: [
                          if (small) ...[
                            const Icon(Icons.school_outlined, size: 14, color: _teal),
                            const SizedBox(width: 4),
                          ],
                          Flexible(child: fit('الرياضيات', size: 10.5, color: _teal)),
                        ],
                      ),
                    ),
                    Flexible(flex: 2, child: fit(grade, size: 14, weight: 7, color: const Color(0xff103c3d))),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(_down, size: 22, color: _teal),
            ],
          ),
        ),
        pickGrade,
        key: const Key('daily-grade'),
        hint: 'تغيير الصف الدراسي، $grade، الرياضيات',
        fill: const Color(0xfff4fffb),
        radius: 13,
        pad: const EdgeInsets.symmetric(horizontal: 9),
      ),
    );
  }

  Widget hero() {
    final l = m.lesson, idx = m.lessons.indexOf(l), marked = m.bookmarks.contains(l.id);
    final focus = table.focus(m.today), stamp = focus?.date;
    const glass = Color(0x17ffffff), line = Color(0x40ffffff);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff108e83), Color(0xff087069), Color(0xff06474c)],
              ),
            ),
            child: LayoutBuilder(
              builder: (_, b) => Stack(
                children: [
                  const Positioned.fill(child: CustomPaint(painter: _GridArt())),
                  Positioned(
                    left: b.maxWidth * .005,
                    top: 7,
                    height: 125,
                    width: b.maxWidth * .38,
                    child: Image.asset('assets/planner.webp', fit: BoxFit.contain),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 13, 15, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: b.maxWidth * .60,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              dailyGradeButton(),
                              const SizedBox(height: 8),
                              txt(l.title, size: small ? 19 : 22, color: _white, weight: 7, height: 1.5),
                              const SizedBox(height: 3),
                              txt(
                                '${l.chapterName}  •  ${reference(l)}',
                                color: const Color(0xffe0f8f4),
                                size: 11.5,
                                height: 1.7,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              btn(
                                'تغيير الدرس',
                                pickLesson,
                                symbol: Icons.search,
                                fill: const Color(0xffffdc91),
                                color: const Color(0xff12383c),
                                weight: 7,
                                pad: 14,
                              ),
                              for (final b in [
                                icon(
                                  marked ? Icons.bookmark : Icons.bookmark_outline,
                                  marked ? 'إزالة من المحفوظات' : 'حفظ الدرس',
                                  () => bookmark(l),
                                  size: 44,
                                  color: marked ? const Color(0xffffdc91) : _white,
                                  fill: glass,
                                  border: line,
                                ),
                                icon(
                                  Icons.chevron_right,
                                  'الموضوع السابق',
                                  idx > 0 ? () => openLesson(m.lessons[idx - 1]) : null,
                                  size: 44,
                                  color: _white,
                                  fill: glass,
                                  border: line,
                                ),
                                icon(
                                  Icons.chevron_left,
                                  'الموضوع التالي',
                                  idx < m.lessons.length - 1 ? () => openLesson(m.lessons[idx + 1]) : null,
                                  size: 44,
                                  color: _white,
                                  fill: glass,
                                  border: line,
                                ),
                              ]) ...[const SizedBox(width: 7), b],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: panel,
              border: Border.all(color: edge),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: tap(
                    Row(
                      children: [
                        if (stamp != null) ...[
                          Container(
                            width: 62,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(10)),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                txt(number(stamp.day), color: accent, weight: 7, size: 15),
                                fit(months[stamp.month - 1], color: accent, size: 10),
                              ],
                            ),
                          ),
                          _space,
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (focus != null)
                                fit(
                                  '${stamp == m.today
                                      ? (m.plan['ref'] == null || m.plan['ref'] == '' ? 'حصة اليوم' : 'حصة المتابعة')
                                      : focus.late(m.today)
                                      ? 'حصة متأخرة'
                                      : 'الحصة القادمة'} · ${focus.label}',
                                  size: 11,
                                  color: muted,
                                  weight: 4,
                                ),
                              txt(
                                focus?.lesson.title ??
                                    (table.missing > 0 ? 'راجع الحصص غير المجدولة' : 'اكتمل تدريس المنهج'),
                                weight: 7,
                                lines: 1,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    () => focus == null ? navigate(1) : openLesson(focus.lesson, focus.session),
                  ),
                ),
                _space,
                btn(
                  'أسبوعي',
                  () => showWeek(stamp ?? m.today),
                  symbol: _calendar,
                  fill: soft,
                  color: accent,
                  size: 11.5,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget dates() => card([
    title(
      'مواعيد الدرس',
      _calendar,
      btn('ضبط اليومية', settings, symbol: Icons.tune, h: 28, size: 11, color: accent, fill: soft),
    ),
    const SizedBox(height: 10),
    tap(
      SizedBox(
        height: 40,
        child: Row(
          children: [
            Icon(Icons.schedule, size: 18, color: accent),
            const SizedBox(width: 5),
            txt('بداية الدوام', size: 12, color: accent, weight: 5),
            const Spacer(),
            Flexible(flex: 4, child: fit(sessionDate(table.start), size: 12, color: accent)),
            const SizedBox(width: 5),
            Icon(_edit, size: 15, color: accent),
          ],
        ),
      ),
      settings,
      fill: soft,
      pad: const EdgeInsets.symmetric(horizontal: 10),
    ),
    const SizedBox(height: 10),
    if (m.lesson.singleSession) sessionCard(1) else duo(sessionCard(1), sessionCard(2)),
    if (table.missing > 0) shortage(),
    if (width > 860) ...[_gap, progress()],
  ], padding: 12);
  Widget sessionCard(int i) {
    final r = m.slot(m.lesson, i), on = i == m.session;
    return Container(
      height: 67,
      padding: const EdgeInsets.only(right: 8, left: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: on ? const Color(0xff51c7b7) : edge),
        color: on ? soft.withValues(alpha: .5) : panel,
      ),
      child: Row(
        children: [
          Expanded(
            child: tap(
              SizedBox(
                height: 62,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        if (r.taught) Icon(Icons.check_circle_outline, size: 13, color: accent),
                        Flexible(child: fit(r.label, weight: 7)),
                      ],
                    ),
                    fit(
                      r.date == null
                          ? 'غير مجدولة'
                          : '${weekdays[r.date!.weekday % 7]}، ${shortDate(r.date!)}',
                      size: 10.5,
                      color: muted,
                      weight: 4,
                    ),
                  ],
                ),
              ),
              () => change(() => m.session = i),
            ),
          ),
          icon(Icons.more_horiz, 'خيارات ${r.label}', () => when(r), color: muted, size: 36),
        ],
      ),
    );
  }

  Widget progress() {
    final n = table.rows.where((r) => r.taught).length, t = table.rows.length;
    return list([
      Row(
        children: [
          txt('إنجاز المنهج', weight: 7),
          const Spacer(),
          txt('${number((n * 100 / t).round())}٪', color: accent),
        ],
      ),
      LinearProgressIndicator(
        value: n / t,
        backgroundColor: soft,
        color: accent,
        minHeight: 7,
        borderRadius: BorderRadius.circular(7),
      ),
      txt('${number(n)} من ${number(t)} حصة', color: muted, size: 12),
    ], gap: 8);
  }

  Widget editor() {
    final all = m.parts(m.sheet(m.lesson));
    final r = m.slot(m.lesson, m.session == 2 ? 2 : 1);
    final hidden = all.where((p) => p.hidden).length;
    return card([
      paperHeading(false),
      _gap,
      duo(
        btn('معاينة الدرس', () => preview(false), symbol: Icons.visibility_outlined, pad: 6),
        btn('طباعة الصف كاملًا', () => preview(false, course: true), symbol: _print, solid: true, pad: 5),
      ),
      const SizedBox(height: 10),
      Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: edge)),
        ),
        child: Row(
          children: [
            for (final i in m.lesson.singleSession ? const [1] : const [1, 2, 0])
              Expanded(
                flex: i == 0 ? 4 : 8,
                child: tap(
                  Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: m.session == i ? accent : Colors.transparent, width: 3),
                      ),
                    ),
                    child: fit(
                      i == 0 ? 'الكل' : m.slot(m.lesson, i).label,
                      size: 11.5,
                      weight: m.session == i ? 7 : 5,
                      color: m.session == i ? accent : muted,
                    ),
                  ),
                  () => change(() => m.session = i),
                ),
              ),
            const SizedBox(width: 6),
            Expanded(
              flex: 10,
              child: btn(
                manage ? 'تمّ' : 'ترتيب الفقرات',
                () => update(() => manage = !manage),
                size: 11.5,
                color: manage ? accent : muted,
                link: true,
              ),
            ),
          ],
        ),
      ),
      if (manage)
        txt(
          m.lesson.singleSession
              ? 'استخدم السهمين لترتيب الفقرات، والعين لإظهار الفقرة أو إخفائها.'
              : 'استخدم السهمين لترتيب الفقرات، والعين لإظهار الفقرة أو إخفائها. يمكنك نقلها إلى الحصة الأخرى عند تعديلها.',
          color: muted,
        ),
      if (m.session != 0) ...[
        _gap,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Expanded(
                child: btn(
                  r.date == null ? 'غير مجدولة' : sessionDate(r.date),
                  () => when(r),
                  link: true,
                  size: 11,
                  color: muted,
                  symbol: Icons.schedule,
                ),
              ),
              if (r.late(m.today)) labelBox('متأخرة', color: const Color(0xffb97632)),
              btn(
                r.taught ? 'تمّ التدريس' : 'تسجيل التدريس',
                r.date == null ? null : () => toggle(r),
                link: true,
                size: 11,
                symbol: r.taught ? Icons.check_circle : Icons.check_circle_outline,
              ),
            ],
          ),
        ),
      ],
      for (final i in m.lesson.sessions)
        if (m.session == i || m.session == 0) ...[
          if (m.session == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: txt(
                '${sessionLabel(i)} · ${sessionDate(m.slot(m.lesson, i).date)}',
                weight: 7,
                color: accent,
              ),
            ),
          ...entries(all, i),
        ],
      if (hidden > 0 && !manage)
        btn('فقرات مخفية · ${number(hidden)}', () => update(() => manage = true), link: true),
      _gap,
      duo(
        btn('إضافة فقرة', () => editPart(all, null), symbol: Icons.add, pad: 4),
        btn(
          'استعادة الأصل',
          m.edits[m.lesson.id] == null
              ? null
              : () async {
                  if (await confirm(
                    'استعادة الأصل',
                    'تُستعاد فقرات هذا الدرس وتُحذف التعديلات والإضافات الخاصة به.',
                  ))
                    change(() => m.edits.remove(m.lesson.id));
                },
          symbol: Icons.restore,
          link: true,
          color: muted,
        ),
      ),
      _gap,
      txt('تُحفظ التعديلات على هذا الجهاز', align: TextAlign.center, size: 11, color: muted),
    ]);
  }

  List<Widget> entries(List<Part> all, int i) {
    final parts = all.where((p) => p.session == i && (manage || !p.hidden)).toList();
    if (parts.isEmpty) return [txt('لا توجد فقرات ظاهرة هنا.', color: muted)];
    final head = parts
        .where((p) => i == 2 || ['learn', 'example', 'check', 'talk', 'reteach', 'home'].contains(p.id))
        .firstOrNull;
    final training = m.lesson.singleSession
        ? parts.where((p) => const ['review', 'recover', 'solve', 'think'].contains(p.id)).firstOrNull
        : null;
    final result = <Widget>[];
    for (final (idx, p) in parts.indexed) {
      if (head == p || training == p)
        result.add(
          Container(
            color: soft,
            padding: const EdgeInsets.all(9),
            child: txt(
              i == 1 && training != p ? 'التدريس (الشرح والتفسير)' : 'التدريب',
              color: accent,
              weight: 7,
            ),
          ),
        );
      void move(int j) {
        final a = all.indexOf(p), b = all.indexOf(parts[j]);
        all[a] = all[b];
        all[b] = p;
        change(() => m.saveParts(all));
      }

      final glyph = switch (p.id) {
        'goal' => Icons.gps_fixed,
        'idea' || 'think' => Icons.lightbulb_outline,
        'warm' => Icons.wb_sunny_outlined,
        'materials' => Icons.inventory_2_outlined,
        'words' => Icons.text_fields,
        'talk' => Icons.forum_outlined,
        'home' => Icons.home_outlined,
        'learn' => Icons.menu_book_outlined,
        'check' || 'review' => Icons.check_circle_outline,
        'extend' => Icons.star_border,
        _ => Icons.calculate_outlined,
      };
      final tone = switch (p.id) {
        'idea' || 'think' || 'warm' || 'home' => const Color(0xffb97816),
        'materials' || 'talk' || 'extend' => const Color(0xff8554bf),
        'goal' || 'example' || 'ex1' || 'ex2' => const Color(0xff3071ae),
        _ => accent,
      };
      result.add(
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: edge)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!manage) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(glyph, color: tone, size: 19),
                ),
                _space,
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(entryTitle(p.item), weight: 7, size: 14, color: p.hidden ? muted : ink),
                    if (!manage) ...[
                      txt(p.item.text, size: 13, height: 1.95),
                      if (p.item.figure != null) Image.asset(p.item.figure!.asset),
                    ],
                  ],
                ),
              ),
              if (manage) ...[
                icon(Icons.keyboard_arrow_up, 'رفع الفقرة', idx == 0 ? null : () => move(idx - 1), size: 32),
                icon(_down, 'خفض الفقرة', idx == parts.length - 1 ? null : () => move(idx + 1), size: 32),
                icon(
                  p.hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  'إظهار أو إخفاء',
                  () {
                    all[all.indexOf(p)] = (
                      id: p.id,
                      session: i,
                      item: p.item,
                      hidden: !p.hidden,
                      custom: p.custom,
                    );
                    change(() => m.saveParts(all));
                  },
                  size: 34,
                ),
              ],
              icon(_edit, 'تعديل ${p.item.label}', () => editPart(all, p), size: 32, color: muted, glyph: 17),
            ],
          ),
        ),
      );
    }
    return result;
  }
}

class _GridArt extends CustomPainter {
  const _GridArt();
  @override
  void paint(Canvas c, Size size) {
    final p = Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(size.width, 0), const [
        Color(0x1affffff),
        Color(0x02ffffff),
      ]);
    for (double x = 0; x < size.width; x += 24) c.drawLine(Offset(x, 0), Offset(x, size.height), p);
    for (double y = 0; y < size.height; y += 24) c.drawLine(Offset(0, y), Offset(size.width, y), p);
    final center = Offset(size.width * .20, size.height * .63);
    c.drawCircle(center, 66, Paint()..color = const Color(0x1f70f6d2));
    c.drawCircle(
      center,
      79,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x38b4ffea),
    );
  }

  @override
  bool shouldRepaint(_GridArt old) => false;
}
