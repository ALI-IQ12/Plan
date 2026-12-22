part of 'workspace.dart';

extension _Day on _WorkspaceState {
  String reference(Lesson l) => [
    l.kind == 'درس' ? 'الدرس ${number(l.index)}' : l.kind,
    if (l.book > 0) 'ص ${number(l.book)}${l.id == '6.1.3' ? ' – ١٦' : ''}',
  ].join(' · ');
  Widget dailyGradeButton() {
    final grade = gradeName(m.grade);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 246),
      child: tap(
        SizedBox(
          height: 48,
          child: Row(
            children: [
              if (!small) ...[
                Icon(Icons.school_outlined, size: 22, color: primary),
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
                            Icon(Icons.school_outlined, size: 14, color: primary),
                            const SizedBox(width: 4),
                          ],
                          Flexible(child: fit('الرياضيات', size: 10.5, color: primary)),
                        ],
                      ),
                    ),
                    Flexible(
                      flex: 2,
                      child: fit(grade, size: small ? 11.5 : 12.5, weight: 7, color: const Color(0xff143c40)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(_down, size: 22, color: primary),
            ],
          ),
        ),
        pickGrade,
        key: const Key('daily-grade'),
        hint: 'تغيير الصف الدراسي، $grade، الرياضيات',
        fill: const Color(0xfff5fffc),
        radius: 13,
        pad: const EdgeInsets.symmetric(horizontal: 9),
      ),
    );
  }

  Widget dailyView() {
    final focus = table.focus(m.today);
    return board(
      {
        'hero': hero,
        'times': dates,
        'paper': () => paperPanel(false),
        'progress': progress,
        'mini': miniCalendar,
        if (table.rows.any((r) => r.late(m.today))) 'late': lateCard,
      },
      after: [
        if (focus != null && focus.lesson != m.lesson)
          card([
            title(
              focus.date == m.today ? 'حصة اليوم' : 'الحصة القادمة',
              _calendar,
              btn('فتح الدرس', () => openLesson(focus.lesson, focus.session), link: true),
            ),
            txt('${focus.lesson.title} · ${sessionDate(focus.date)}', size: 12, color: muted),
          ]),
        if (hidden(0, 'times')) btn('ضبط اليومية', settings, symbol: Icons.tune),
      ],
    );
  }

  Widget hero() {
    final l = m.lesson,
        idx = m.lessons.indexOf(l),
        marked = m.bookmarks.contains(l.id),
        total = m.lessons.length;
    const glass = Color(0x14ffffff), line = Color(0x54ffffff);
    void step(int n) {
      if (idx + n >= 0 && idx + n < total) openLesson(m.lessons[idx + n]);
    }

    return swipe(
      step,
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [high, primary, deep],
            ),
          ),
          child: LayoutBuilder(
            builder: (_, b) {
              final narrow = b.maxWidth < 380;
              return Stack(
                children: [
                  const Positioned.fill(child: CustomPaint(painter: _GridArt())),
                  Positioned(
                    left: b.maxWidth * .015,
                    top: 16,
                    height: narrow ? 115 : 133,
                    width: b.maxWidth * .37,
                    child: Image.asset('assets/planner.webp', fit: BoxFit.contain),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(narrow ? 15 : 20, 15, narrow ? 15 : 20, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(width: b.maxWidth * .57, child: dailyGradeButton()),
                            if (taught(l) == l.sessions.length)
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xffd6fae8),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const FittedBox(
                                    child: Row(
                                      children: [
                                        Icon(Icons.check_circle_outline, size: 15, color: Color(0xff0f6946)),
                                        Text(
                                          ' مكتمل',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Color(0xff0f6946),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: b.maxWidth * .62,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              txt(
                                l.title,
                                size: narrow ? (b.maxWidth * .058).clamp(18, 22) : 24,
                                color: _white,
                                weight: 7,
                                height: 1.5,
                              ),
                              const SizedBox(height: 5),
                              txt(
                                '${l.chapterName}  •  ${reference(l)}',
                                color: const Color(0xffe5fffa),
                                size: narrow ? 11.5 : 12.5,
                                height: 1.65,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: btn(
                                'تغيير الدرس',
                                pickLesson,
                                symbol: Icons.search,
                                fill: const Color(0xffffdd94),
                                color: const Color(0xff14383c),
                                weight: 7,
                                h: 42,
                                pad: 6,
                                size: 13,
                              ),
                            ),
                            _space,
                            icon(
                              marked ? Icons.bookmark : Icons.bookmark_outline,
                              marked ? 'إزالة من المحفوظات' : 'حفظ الدرس',
                              () => bookmark(l),
                              size: 42,
                              color: marked ? const Color(0xffffdc91) : _white,
                              fill: glass,
                              border: line,
                            ),
                            const Spacer(),
                            icon(
                              Icons.chevron_right,
                              'الموضوع السابق',
                              idx > 0 ? () => step(-1) : null,
                              size: 42,
                              color: _white,
                              fill: glass,
                              border: line,
                            ),
                            const SizedBox(width: 6),
                            icon(
                              Icons.chevron_left,
                              'الموضوع التالي',
                              idx + 1 < total ? () => step(1) : null,
                              size: 42,
                              color: _white,
                              fill: glass,
                              border: line,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            tap(
                              SizedBox(
                                height: 29,
                                child: Row(
                                  children: [
                                    fit(
                                      'الموضوع ${number(idx + 1)} من ${number(total)}',
                                      size: 11,
                                      color: _white,
                                    ),
                                    Icon(_down, color: _white, size: 15),
                                  ],
                                ),
                              ),
                              jumpLesson,
                              key: const Key('jump-topic'),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: (idx + 1) / total,
                                minHeight: 5,
                                backgroundColor: const Color(0x35ffffff),
                                color: const Color(0xffffdc8e),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget dates() {
    final folded = prefs['foldDates'] == true;
    return card([
      title(
        'مواعيد الدرس',
        _calendar,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            btn(
              'أسبوعي',
              () => showWeek(m.slot(m.lesson, 1).date ?? table.start),
              symbol: _calendar,
              fill: soft,
              color: accent,
              h: 33,
              size: 11.5,
              pad: 9,
            ),
            icon(
              folded ? _down : Icons.keyboard_arrow_up,
              folded ? 'عرض الحصص' : 'طي الحصص',
              () => change(() => prefs['foldDates'] = !folded),
              size: 37,
              color: muted,
            ),
          ],
        ),
      ),
      if (!folded) ...[
        const SizedBox(height: 7),
        if (m.lesson.singleSession) sessionCard(1) else duo(sessionCard(1), sessionCard(2)),
        const SizedBox(height: 5),
        tap(
          SizedBox(
            height: 34,
            child: Row(
              children: [
                Icon(Icons.tune, size: 17, color: accent),
                const SizedBox(width: 7),
                txt('بداية الدوام', size: 11.5, color: muted, weight: 5),
                const SizedBox(width: 6),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: fit(sessionDate(table.start), size: 11.5),
                  ),
                ),
                Icon(Icons.chevron_left, size: 17, color: accent, textDirection: TextDirection.ltr),
              ],
            ),
          ),
          settings,
        ),
        if (table.missing > 0) shortage(),
      ],
    ], padding: 11);
  }

  (Color, Color) tones(String name) => switch (name) {
    'good' => (Color(dark ? 0xff75e9bf : 0xff167455), Color(dark ? 0xff123c37 : 0xffe4f7ed)),
    'late' => (Color(dark ? 0xffffb482 : 0xffb0511e), Color(dark ? 0xff49312b : 0xfffff0e5)),
    'today' => (Color(dark ? 0xffffda75 : 0xff8c5a05), Color(dark ? 0xff483c22 : 0xfffff5d4)),
    'exam' => (Color(dark ? 0xffcbb2ff : 0xff7051ae), Color(dark ? 0xff352e50 : 0xfff0eaff)),
    'official' => (Color(dark ? 0xffffaab9 : 0xffb23a5b), Color(dark ? 0xff4b2b38 : 0xffffecf0)),
    'review' => (Color(dark ? 0xff8bcef0 : 0xff12699d), Color(dark ? 0xff123853 : 0xffe3f3ff)),
    'off' => (muted, bg),
    _ => (accent, soft),
  };
  Widget sessionCard(int i) {
    final r = m.slot(m.lesson, i), single = m.lesson.singleSession;
    final (state, label) = r.taught
        ? ('good', 'منجزة')
        : r.date == m.today
        ? ('today', 'اليوم')
        : r.late(m.today)
        ? ('late', 'متأخرة')
        : ('next', r.date == null ? 'بلا موعد' : 'مجدولة');
    final (tone, tint) = tones(state);
    final info = tap(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: fit(r.label, size: 12, weight: 7)),
                const SizedBox(width: 3),
                CircleAvatar(radius: 3, backgroundColor: tone),
                const SizedBox(width: 4),
                fit(label, color: tone, size: 10),
              ],
            ),
            const SizedBox(height: 3),
            fit(
              r.date == null ? 'غير مجدولة' : '${weekdays[r.date!.weekday % 7]}، ${shortDate(r.date!)}',
              size: 11.5,
              color: tone,
            ),
          ],
        ),
      ),
      () => when(r),
      hint: 'خيارات ${r.label}',
    );
    final record = btn(
      r.taught ? 'إلغاء الإنجاز' : 'تسجيل الإنجاز',
      r.date == null ? null : () => toggle(r),
      symbol: r.taught ? Icons.check : Icons.task_alt,
      color: tone,
      size: 11,
      h: 34,
      link: true,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: tint,
        border: Border.all(color: tone.withValues(alpha: .22)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: single
          ? Row(
              children: [
                Expanded(child: info),
                _space,
                record,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                Divider(height: 1, color: tone.withValues(alpha: .16)),
                record,
              ],
            ),
    );
  }

  Widget progress() {
    final n = table.rows.where((r) => r.taught).length, t = table.rows.length;
    return card([
      Row(
        children: [
          SizedBox.square(
            dimension: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: CircularProgressIndicator(
                      value: n / t,
                      color: high,
                      backgroundColor: soft,
                      strokeWidth: 5,
                    ),
                  ),
                ),
                fit('${number((n * 100 / t).round())}٪', size: 12, color: accent, weight: 7),
              ],
            ),
          ),
          _space,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fit('إنجاز المنهج', size: 15, weight: 7),
                fit('${number(n)} من ${number(t)} حصة', size: 11, color: muted),
              ],
            ),
          ),
          btn('التقويم', () => navigate(2), symbol: _calendar, link: true),
        ],
      ),
    ]);
  }

  Widget editor() {
    final all = m.parts(m.sheet(m.lesson));
    final r = m.slot(m.lesson, m.session == 2 ? 2 : 1);
    final hidden = all.where((p) => p.hidden).length;
    return card([
      const SizedBox(height: 42),
      _gap,
      editingBar(all),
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
                  )) {
                    recordEdit();
                    update(() {
                      m.edits.remove(m.lesson.id);
                      editRevision++;
                    });
                    saveEdit();
                  }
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
        writeParts(all);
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
      if (!manage) {
        result.add(richPart(all, p, glyph, tone));
        continue;
      }
      result.add(
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: edge)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [txt(entryTitle(p.item), weight: 7, size: 14, color: p.hidden ? muted : ink)],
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
                    writeParts(all);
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
    final center = Offset(size.width * .20, size.height * .32);
    c.drawCircle(center, 66, Paint()..color = const Color(0x13ffffff));
    c.drawCircle(
      center,
      79,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x2affffff),
    );
  }

  @override
  bool shouldRepaint(_GridArt old) => false;
}
