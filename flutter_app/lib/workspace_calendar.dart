part of 'workspace.dart';

extension _Planning on _WorkspaceState {
  Widget toolbar(bool annual) => list([
    txt(_tabs[annual ? 1 : 2], size: 19, weight: 7),
    txt(
      'الرياضيات · ${number(table.start.year)} – ${number(table.end.year)}${m.config['sample'] == true ? ' · مواعيد تجريبية' : ''}',
      color: muted,
    ),
    Row(
      children: [
        Expanded(
          child: tap(
            SizedBox(
              height: 43,
              child: Row(
                children: [
                  if (width > 379) ...[Icon(Icons.school_outlined, color: accent, size: 18), _space],
                  Expanded(child: fit(gradeName(m.grade), size: 12, weight: 7)),
                  Icon(_down, size: 18, color: ink),
                ],
              ),
            ),
            pickGrade,
            pad: const EdgeInsets.symmetric(horizontal: 10),
            fill: panel,
            border: edge,
          ),
        ),
        _space,
        icon(Icons.tune, 'إعدادات الدوام', settings, size: 44, border: edge, fill: panel, color: ink),
        _space,
        if (annual)
          icon(
            Icons.fullscreen,
            'معاينة الخطة السنوية',
            () => zoom(yearPages()[yearIndex.clamp(0, yearPages().length - 1)], live: true),
            fill: primary,
            color: _white,
            size: 44,
          )
        else
          btn('إضافة فترة', () => editEvent(), symbol: Icons.add, solid: true, pad: 7),
      ],
    ),
  ], gap: 5);
  int taught(Lesson l) => l.sessions.where((s) => m.slot(l, s).taught).length;
  Widget annualView() {
    final vals = [
      m.lessons.length,
      m.lessons.where((l) => taught(l) == l.sessions.length).length,
      m.lessons.where((l) => !l.singleSession && taught(l) == 1).length,
      table.days.length - table.byDay.length,
    ];
    return board(
      {
        'stats': () => Container(
          height: 88,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            gradient: LinearGradient(colors: [high, primary, deep]),
          ),
          child: Row(
            children: [
              for (int i = 0; i < 4; i++)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      border: i == 0 ? null : const Border(right: BorderSide(color: Color(0x38ffffff))),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        txt(number(vals[i]), color: _white, size: 22, weight: 7),
                        fit(
                          ['موضوعًا', 'مكتملة', 'قيد التدريس', 'أيام احتياط'][i],
                          size: 11,
                          color: _white,
                          weight: 4,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        'review': () => card([
          title('أسبوع المراجعة قبل الامتحانات', _calendar),
          _gap,
          reviewButton('midterm'),
          const SizedBox(height: 6),
          reviewButton('final'),
        ]),
        'paper': () => paperPanel(true),
        'track': chapterCard,
        'progress': progress,
        'details': () => list([info(), if (m.plan['last'] != null) undo()]),
        if (table.rows.any((r) => r.late(m.today))) 'late': lateCard,
      },
      before: [toolbar(true), if (table.missing > 0) shortage()],
    );
  }

  Widget chapterCard() => card([
    title('إنجاز الفصول', Icons.donut_large),
    const SizedBox(height: 6),
    for (final e in m.catalog.chapters(m.grade).entries)
      Builder(
        builder: (_) {
          final rows = table.rows.where((r) => r.lesson.chapter == e.key);
          final pct = rows.where((r) => r.taught).length / rows.length;
          return tap(
            list([
              Row(
                children: [
                  Expanded(child: txt(e.value, size: 12, weight: 7)),
                  txt('${number((pct * 100).round())}٪', color: accent, weight: 7, size: 12),
                ],
              ),
              LinearProgressIndicator(
                value: pct,
                color: high,
                backgroundColor: bg,
                minHeight: 6,
                borderRadius: BorderRadius.circular(7),
              ),
            ], gap: 6),
            () {
              editMode(true);
              update(() {
                chapter = e.key;
                onSheet = false;
                selectedMonth = null;
              });
            },
            pad: const EdgeInsets.symmetric(vertical: 9),
          );
        },
      ),
  ]);
  void selectAnnualMonth(DateTime d, {DateTime? week}) {
    resetSearch();
    final ix = yearPages().indexWhere((p) => p.monthAreas.containsKey(months[d.month - 1]));
    update(() {
      selectedMonth = d;
      selectedWeek = week;
      onSheet = false;
      if (ix >= 0) yearIndex = ix;
    });
  }

  void centerMonth(DateTime d) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = monthKeys[d]?.currentContext;
      if (ctx != null)
        Scrollable.of(ctx, axis: Axis.horizontal).position.ensureVisible(
          ctx.findRenderObject()!,
          alignment: .5,
          duration: const Duration(milliseconds: 200),
        );
    });
  }

  Widget monthStrip() {
    final entries = table.annual(m.grade, '').months.keys;
    if (selectedMonth != null) centerMonth(selectedMonth!);
    void shiftBar(int dir) {
      final p = monthController.position;
      monthController.animateTo(
        (p.pixels + dir * 190).clamp(0, p.maxScrollExtent),
        duration: const Duration(milliseconds: 230),
        curve: Curves.easeOut,
      );
    }

    return Row(
      children: [
        icon(Icons.chevron_right, 'الأشهر السابقة', () => shiftBar(-1), size: 32, color: muted),
        Expanded(
          child: SingleChildScrollView(
            controller: monthController,
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final d in entries) ...[
                  KeyedSubtree(
                    key: monthKeys.putIfAbsent(d, GlobalKey.new),
                    child: tap(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (d.year == m.today.year && d.month == m.today.month) ...[
                            const CircleAvatar(radius: 3, backgroundColor: Color(0xffdf9b2b)),
                            const SizedBox(width: 5),
                          ],
                          txt(
                            months[d.month - 1],
                            color: selectedMonth == d ? _white : ink,
                            size: 12,
                            weight: 5,
                          ),
                        ],
                      ),
                      () => selectAnnualMonth(d),
                      key: Key('month-${d.month}'),
                      radius: 22,
                      pad: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      fill: selectedMonth == d ? primary : panel,
                      border: selectedMonth == d ? primary : edge,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
        icon(Icons.chevron_left, 'الأشهر التالية', () => shiftBar(1), size: 32, color: muted),
      ],
    );
  }

  Widget annualEditor() {
    final pages = yearPages(), i = yearIndex.clamp(0, pages.length - 1);
    final map = table.annual(m.grade, '').months;
    final d = selectedMonth ?? DateTime.utc(m.today.year, m.today.month);
    final ws = map[d] ?? <PlanWeek>[];
    final subset = ws.where((w) => selectedWeek == null || selectedWeek == w.first);
    final ids = selectedMonth != null
        ? {
            for (final w in subset)
              for (final item in w.items) item.lesson.id,
          }
        : onSheet
        ? pages[i].lessonIds
        : null;
    void scope(bool one) {
      resetSearch();
      update(() {
        onSheet = one;
        selectedWeek = selectedMonth = null;
      });
    }

    return card([
      const SizedBox(height: 48),
      Divider(color: edge),
      monthStrip(),
      Divider(color: edge),
      title(
        'توزيع الدروس',
        Icons.checklist_rtl,
        btn('التقويم', () => navigate(2), symbol: _calendar, link: true),
      ),
      LayoutBuilder(
        builder: (_, box) {
          final count = (box.maxWidth / 100).floor().clamp(1, 6);
          return Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (j, w) in ws.indexed)
                if (selectedMonth != null || (!m.today.isBefore(w.first) && !m.today.isAfter(w.last)))
                  Builder(
                    builder: (_) {
                      final rows = table.rows.where(
                        (r) => r.date != null && !r.date!.isBefore(w.first) && !r.date!.isAfter(w.last),
                      );
                      final current = !m.today.isBefore(w.first) && !m.today.isAfter(w.last);
                      final (state, label) = rows.isNotEmpty && rows.every((r) => r.taught)
                          ? ('good', 'مكتمل')
                          : current
                          ? ('today', 'الأسبوع الحالي')
                          : rows.any((r) => r.late(m.today))
                          ? ('late', 'متأخر')
                          : ('next', rows.isNotEmpty ? 'مجدول' : w.breaks.firstOrNull ?? 'استراحة');
                      final (tone, tint) = tones(state);
                      return SizedBox(
                        width: selectedMonth == null ? box.maxWidth : (box.maxWidth + 6) / count - 6,
                        child: tap(
                          Column(
                            children: [
                              fit(
                                selectedMonth == null ? months[d.month - 1] : 'الأسبوع ${grades[j]}',
                                size: 12,
                                weight: 7,
                                color: tone,
                              ),
                              fit(label, size: 11, color: tone),
                            ],
                          ),
                          () => selectAnnualMonth(d, week: selectedWeek == w.first ? null : w.first),
                          fill: tint,
                          border: selectedWeek == w.first ? tone : null,
                          pad: const EdgeInsets.all(6),
                        ),
                      );
                    },
                  ),
            ],
          );
        },
      ),
      _gap,
      segments(
        [
          selectedMonth != null ? '${months[d.month - 1]} ${number(d.year)}' : 'دروس الصفحة ${number(i + 1)}',
          'كل الدروس',
        ],
        selectedMonth != null || onSheet ? 0 : 1,
        (j) {
          if (j == 0 && selectedMonth != null) {
            selectAnnualMonth(d);
          } else {
            scope(j == 0);
          }
        },
      ),
      _gap,
      lookup(false, () => update(), ids: ids),
    ]);
  }

  Widget reviewButton(String kind) {
    final days = table.reviews[kind] ?? [];
    final label = days.isEmpty
        ? (table.exams[kind] == null ? 'تحديد موعد الامتحان' : 'لا توجد أيام متاحة')
        : '${days.first.month == days.last.month ? number(days.first.day) : shortDate(days.first)} – ${shortDate(days.last)}';
    return tap(
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              Expanded(
                child: fit(
                  kind == 'midterm' ? 'مراجعة نصف السنة' : 'مراجعة نهاية السنة',
                  size: 12,
                  weight: 7,
                  color: accent,
                ),
              ),
              _space,
              Expanded(child: fit(label, size: 11, color: accent)),
              Icon(days.isEmpty ? Icons.add : _edit, size: 18, color: accent),
            ],
          ),
        ),
      ),
      () => editEvent(old: table.exams[kind], kind: kind),
      fill: soft,
    );
  }

  Widget lookup(bool simple, VoidCallback refresh, {Set<String>? ids}) {
    final choices = m.lessons
        .where(
          (l) =>
              (ids == null || ids.contains(l.id)) &&
              matchesLesson(l, query) &&
              (chapter == 0 || l.chapter == chapter) &&
              (!onlySaved || m.bookmarks.contains(l.id)) &&
              switch (filter) {
                'مكتملة' => taught(l) == l.sessions.length,
                'غير مكتملة' => taught(l) < l.sessions.length,
                'متأخرة' => l.sessions.any((s) => m.slot(l, s).late(m.today)),
                'معدّلة' => m.edits.containsKey(l.id),
                _ => true,
              },
        )
        .toList();
    final chapters = {'0': 'جميع الفصول', for (final l in m.lessons) '${l.chapter}': l.chapterName};
    final saved = btn(
      'المحفوظة (${number(m.bookmarks.length)})',
      () {
        onlySaved = !onlySaved;
        refresh();
      },
      symbol: onlySaved ? Icons.bookmark : Icons.bookmark_outline,
      color: accent,
      fill: onlySaved ? soft : null,
      pad: 7,
      size: 11,
    );
    return list([
      SizedBox(
        height: 46,
        child: TextField(
          key: const Key('query'),
          controller: simple ? null : search,
          focusNode: simple ? null : focusSearch,
          onChanged: (s) {
            query = s;
            refresh();
          },
          style: style(13),
          decoration: const InputDecoration(
            hintText: 'اسم الدرس أو رقم الصفحة…',
            prefixIcon: Icon(Icons.search, size: 20),
            contentPadding: EdgeInsets.symmetric(horizontal: 10),
          ),
        ),
      ),
      select('$chapter', chapters, (v) {
        chapter = int.parse(v);
        refresh();
      }),
      if (!simple)
        Row(
          children: [
            Expanded(
              child: select(
                filter,
                {
                  'الكل': 'كل الحالات',
                  for (final f in ['غير مكتملة', 'مكتملة', 'متأخرة', if (!m.annualScope) 'معدّلة']) f: f,
                },
                (v) {
                  filter = v;
                  refresh();
                },
              ),
            ),
            _space,
            saved,
          ],
        )
      else
        saved,
      Row(
        children: [
          Expanded(
            child: txt(
              'النتائج · ${number(choices.length)} من ${number(m.lessons.length)}',
              size: 12,
              color: muted,
            ),
          ),
          if (query.isNotEmpty || chapter != 0 || filter != 'الكل' || onlySaved)
            btn(
              'مسح التصفية',
              () {
                resetSearch();
                refresh();
              },
              link: true,
              h: 32,
              size: 11,
            ),
        ],
      ),
      if (choices.isEmpty)
        txt(onlySaved ? 'لا توجد دروس محفوظة لهذا الصف' : 'لا توجد موضوعات مطابقة', color: muted),
      ListView.builder(
        itemCount: choices.length,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (_, i) {
          final l = choices[i], marked = m.bookmarks.contains(l.id);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: l == m.lesson ? soft : null,
              border: Border(bottom: BorderSide(color: edge)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: tap(
                        Row(
                          children: [
                            taught(l) == l.sessions.length
                                ? Icon(Icons.check_circle, color: accent)
                                : labelBox(number(m.lessons.indexOf(l) + 1)),
                            _space,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  txt(l.title, weight: 7),
                                  txt('${l.chapterName} · ${reference(l)}', size: 11, color: muted),
                                ],
                              ),
                            ),
                          ],
                        ),
                        () {
                          if (simple) Navigator.pop(context);
                          openLesson(l);
                        },
                      ),
                    ),
                    icon(marked ? Icons.bookmark : Icons.bookmark_outline, 'حفظ ${l.title}', () {
                      bookmark(l);
                      refresh();
                    }),
                  ],
                ),
                if (!simple) ...[
                  const SizedBox(height: 6),
                  if (l.singleSession) lessonDate(l, 1) else duo(lessonDate(l, 1), lessonDate(l, 2)),
                ],
              ],
            ),
          );
        },
      ),
    ], gap: 8);
  }

  Widget lessonDate(Lesson l, int session) {
    final row = m.slot(l, session);
    return tap(
      SizedBox(
        height: 45,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            fit(row.label, size: 11, color: row.taught ? accent : ink),
            fit(
              row.date == null
                  ? 'غير مجدولة'
                  : '${shortDate(row.date!)}${row.taught
                        ? ' · منجزة'
                        : row.late(m.today)
                        ? ' · متأخرة'
                        : ''}',
              size: 10.5,
              color: muted,
            ),
          ],
        ),
      ),
      () => when(row),
      fill: panel,
      border: edge,
    );
  }

  Widget shortage() => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: txt('${number(table.missing)} حصة بلا موعد', weight: 7),
    children: [
      for (final r in table.rows.where((r) => r.date == null))
        btn('${r.lesson.title} · ${r.lesson.chapterName} · ${r.label}', () => when(r), link: true),
      btn('ضبط الدوام', settings, symbol: Icons.tune),
    ],
  );
  Widget info() => card([
    title('إعدادات الدوام', Icons.tune, icon(_edit, 'تعديل أيام الدوام', settings)),
    txt('${m.config['province']} · ${number(table.weekdaysOn.length)} أيام في الأسبوع'),
    txt('${shortDate(table.start)} – ${fullDate(table.end)}'),
    txt('تاريخ متابعة الإنجاز · ${sessionDate(m.today)}'),
    if (m.config['sample'] == true)
      txt('هذه مواعيد للتجربة. عدّلها حسب تقويم مدرستك.', color: muted, size: 12),
    btn('ضبط الجدول', settings, link: true),
  ]);
  Widget undo() => card([
    title('آخر تعديل للجدول', Icons.restore),
    txt(m.plan['last']['label']),
    btn(
      'مراجعة التراجع',
      () => propose(
        m.plan['last']['config'],
        'التراجع عن آخر تعديل',
        ref: m.plan['last']['ref'] ?? '',
        undo: true,
      ),
      link: true,
    ),
  ]);
  Widget lateCard() {
    final late = table.rows.where((r) => r.late(m.today));
    return card([
      title('حصص متأخرة', Icons.schedule, labelBox(number(late.length))),
      _gap,
      txt('تجاوزت هذه الحصص تاريخ المتابعة دون تسجيل تدريسها.'),
      btn('اقتراح تعويض الحصص', () {
        final c = clone(m.config);
        for (final r in late) {
          c['limits'][r.key] = dateKey(m.today);
        }
        propose(c, 'تعويض الحصص المتأخرة');
      }, link: true),
    ]);
  }

  Widget calendarView() => board(
    {
      'calendar': () => calendar(false),
      'events': eventsList,
      'details': () => list([info(), if (m.plan['last'] != null) undo()]),
    },
    before: [
      card([
        duo(
          btn(
            'مواعيد اليومية',
            () => switchCalendar(false),
            color: !m.annualScope ? accent : ink,
            fill: !m.annualScope ? soft : panel,
            symbol: Icons.menu_book_outlined,
            pad: 4,
          ),
          btn(
            'مواعيد السنوية',
            () => switchCalendar(true),
            color: m.annualScope ? accent : ink,
            fill: m.annualScope ? soft : panel,
            symbol: _calendar,
            pad: 4,
          ),
        ),
      ], padding: 5),
      toolbar(false),
      if (table.missing > 0) shortage(),
    ],
  );
  Widget miniCalendar() => calendar(true);
  Widget calendar(bool mini) {
    final isWeek = weekly && !mini;
    final sunday = shift(selected, -(selected.weekday % 7)), saturday = shift(sunday, 6);
    final from = sunday.isBefore(table.start) ? table.start : sunday,
        to = saturday.isAfter(table.end) ? table.end : saturday;
    final end = DateTime.utc(month.year, month.month + 1, 0), first = month.weekday % 7;
    void move(int n) {
      update(() {
        if (isWeek) {
          selectMonth(shift(sunday, n < 0 ? -1 : 7));
        } else {
          month = DateTime.utc(month.year, month.month + n);
          selected = month.isBefore(table.start) ? table.start : month;
        }
      });
    }

    final back = isWeek ? sunday.isAfter(table.start) : month.isAfter(table.start);
    final next = isWeek ? saturday.isBefore(table.end) : end.isBefore(table.end);
    return card([
      if (mini)
        title(
          'التقويم العراقي',
          _calendar,
          icon(Icons.add, 'إضافة عطلة أو امتحان', () => editEvent(), border: edge),
        )
      else
        segments(
          ['شهري', 'أسبوعي'],
          isWeek ? 1 : 0,
          (i) => update(() => weekly = i == 1),
          icons: [_calendar, Icons.list],
        ),
      _gap,
      Row(
        children: [
          icon(
            Icons.chevron_right,
            isWeek ? 'الأسبوع السابق' : 'الشهر السابق',
            back ? () => move(-1) : null,
            size: 32,
            color: muted,
          ),
          Flexible(
            flex: isWeek ? 1 : 20,
            child: fit(
              isWeek
                  ? '${shortDate(from)} – ${shortDate(to)}'
                  : '${months[month.month - 1]} ${number(month.year)}',
              size: isWeek ? 12 : 14,
              weight: 7,
            ),
          ),
          icon(
            Icons.chevron_left,
            isWeek ? 'الأسبوع التالي' : 'الشهر التالي',
            next ? () => move(1) : null,
            size: 32,
            color: muted,
          ),
          if (!isWeek) const Spacer(flex: 10),
          const SizedBox(width: 5),
          btn(
            'اليوم',
            () {
              final d = m.today;
              update(
                () => selectMonth(
                  d.isBefore(table.start)
                      ? table.start
                      : d.isAfter(table.end)
                      ? table.end
                      : d,
                ),
              );
            },
            h: 36,
            pad: 7,
            size: 11,
            symbol: Icons.schedule,
          ),
        ],
      ),
      _gap,
      if (isWeek)
        list([for (int i = 0; i < 7; i++) cell(shift(sunday, i), false, week: true)], gap: 7)
      else ...[
        Row(
          children: [
            for (final day in weekdays)
              Expanded(
                child: Center(
                  child: fit(mini ? day.substring(2, 3) : day, size: 10, color: muted, weight: 4),
                ),
              ),
          ],
        ),
        _gap,
        for (var i = 0; i < end.day + first; i += 7)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                for (int j = 0; j < 7; j++) ...[
                  if (j != 0) const SizedBox(width: 4),
                  Expanded(
                    child: i + j < first || i + j >= end.day + first
                        ? const SizedBox()
                        : cell(DateTime.utc(month.year, month.month, 1 + i + j - first), mini),
                  ),
                ],
              ],
            ),
          ),
      ],
      _gap,
      Wrap(
        spacing: 10,
        runSpacing: 6,
        children: [
          for (final (k, label) in [
            if (mini) ('next', 'مواعيد الدرس'),
            ('good', 'منجزة'),
            ('late', 'متأخرة'),
            ('official', 'عطلة'),
            ('exam', 'امتحان'),
            ('review', 'مراجعة'),
            ('today', 'اليوم'),
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 4,
                  backgroundColor: k == 'today' ? const Color(0xffdc9d26) : tones(k).$1,
                ),
                const SizedBox(width: 4),
                txt(label, size: 10, color: muted),
              ],
            ),
        ],
      ),
      if (!mini) ...[
        const SizedBox(height: 9),
        txt('اضغط على يوم لعرض تفاصيله. يشير الرقم الصغير إلى عدد الحصص.', color: muted, size: 11),
      ],
    ], padding: small ? 9 : 12);
  }

  Widget cell(DateTime d, bool mini, {bool week = false}) {
    final rows = table.onDay[d] ?? <Period>[], e = table.blocked[d]?.first;
    final disabled = d.isBefore(table.start) || d.isAfter(table.end);
    final off = !table.weekdaysOn.contains(d.weekday % 7) || d.isAfter(table.last);
    final selectedDay = mini ? rows.any((r) => r.lesson == m.lesson) : selected == d;
    final state = e != null
        ? switch (e['type']) {
            'review' => 'review',
            'exam' || 'midterm' || 'final' => 'exam',
            _ => 'official',
          }
        : rows.isEmpty
        ? 'off'
        : rows.every((r) => r.taught)
        ? 'good'
        : rows.any((r) => r.late(m.today))
        ? 'late'
        : 'next';
    final (tone, fill) = tones(state);
    final label = disabled
        ? 'خارج الدوام'
        : e?['name'] ?? rows.firstOrNull?.lesson.title ?? (off ? 'لا توجد حصة' : 'يوم احتياط');
    Widget count(bool word) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20)),
      child: fit(
        rows.isEmpty ? '•' : '${number(rows.length)}${word ? ' حصة' : ''}',
        size: 10,
        color: tone,
        weight: 7,
      ),
    );
    return tap(
      week
          ? Padding(
              padding: const EdgeInsets.all(9),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fit(weekdays[d.weekday % 7], color: tone, weight: 7),
                        fit(shortDate(d), color: tone, size: 10),
                      ],
                    ),
                  ),
                  _space,
                  Expanded(flex: 6, child: txt(label, size: 12, color: tone)),
                  if (rows.isNotEmpty) count(true),
                  Icon(Icons.chevron_left, color: tone, size: 16, textDirection: TextDirection.ltr),
                ],
              ),
            )
          : LayoutBuilder(
              builder: (_, box) {
                final big = !mini && box.maxWidth >= 72;
                return Container(
                  height: mini
                      ? 35
                      : big
                      ? 100
                      : 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    border: d == m.today ? Border.all(color: const Color(0xffdc9d26), width: 2) : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      fit(
                        number(d.day),
                        color: mini && selectedDay ? _white : tone,
                        weight: 7,
                        size: mini ? 12 : 14,
                      ),
                      if (big && !disabled)
                        txt(label, size: 10, color: tone, lines: 2, align: TextAlign.center),
                      if (!mini && (rows.isNotEmpty || e != null)) count(big),
                    ],
                  ),
                );
              },
            ),
      disabled
          ? null
          : () {
              update(() => selectMonth(d));
              sheet(
                sessionDate(d),
                (_) => details(),
                footer: (_) => SizedBox(
                  width: double.infinity,
                  child: btn('تمّ', pop, solid: true, symbol: Icons.check),
                ),
              );
            },
      hint: '${sessionDate(d)} · $label · ${number(rows.length)} حصة',
      key: Key('date-${dateKey(d)}'),
      fill: mini && selectedDay ? primary : fill,
      border: selectedDay ? tone : null,
    );
  }

  Widget details() {
    final periods = table.onDay[selected], events = table.blocked[selected] ?? [];
    void act(VoidCallback fn) {
      pop();
      fn();
    }

    return card([
      if (events.isNotEmpty)
        for (final e in events)
          btn(e['name'], () => act(() => editEvent(old: findEvent(e['id']))), symbol: _edit)
      else if (periods != null) ...[
        for (final r in periods) ...[
          Row(
            children: [
              Expanded(child: txt('${r.lesson.title} · ${r.label}', weight: 7, size: 14)),
              _space,
              labelBox(
                r.taught
                    ? 'منجزة'
                    : r.date == m.today
                    ? 'اليوم'
                    : r.late(m.today)
                    ? 'متأخرة'
                    : 'مجدولة',
                color: r.taught
                    ? tones('good').$1
                    : r.late(m.today)
                    ? tones('late').$1
                    : accent,
              ),
            ],
          ),
          _gap,
          if (m.annualScope)
            btn('خيارات الحصة', () => act(() => when(r)), symbol: Icons.schedule)
          else
            duo(
              btn(
                'فتح الدرس',
                () => act(() => openLesson(r.lesson, r.session)),
                symbol: Icons.menu_book_outlined,
                solid: true,
              ),
              btn('خيارات الحصة', () => act(() => when(r)), symbol: Icons.schedule),
            ),
        ],
      ] else
        txt(
          selected.isAfter(table.last)
              ? 'انتهت فترة التدريس.'
              : table.weekdaysOn.contains(selected.weekday % 7)
              ? 'يوم احتياط للتعويض.'
              : 'لا توجد حصة في هذا اليوم من الأسبوع.',
        ),
      btn('إضافة عطلة أو امتحان', () => act(() => editEvent()), link: true, symbol: Icons.add),
    ]);
  }

  Json? findEvent(String id) =>
      (m.config['events'] as List).whereType<Json>().where((e) => e['id'] == id).firstOrNull;
  Widget eventsList() {
    final end = DateTime.utc(month.year, month.month + 1, 0);
    final events =
        (m.config['events'] as List)
            .whereType<Json>()
            .where(
              (e) =>
                  (e['province'] == null || e['province'] == '' || e['province'] == m.config['province']) &&
                  (allEvents ||
                      (!readDate(e['start'])!.isAfter(end) && !readDate(e['end'])!.isBefore(month))),
            )
            .toList()
          ..sort((a, b) => a['start'].compareTo(b['start']));
    return card([
      title('العطل والامتحانات', _calendar, btn('إضافة', () => editEvent(), link: true, symbol: Icons.add)),
      duo(
        btn('هذا الشهر', () => update(() => allEvents = false), solid: !allEvents),
        btn('العام الدراسي', () => update(() => allEvents = true), solid: allEvents),
      ),
      _gap,
      for (final e in events)
        tap(
          Row(
            children: [
              labelBox(shortDate(readDate(e['start'])!)),
              _space,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(e['name'], weight: 7),
                    txt(
                      '${eventNames[e['type']] ?? ''} ${e['province'] ?? ''}${e['start'] == e['end'] ? '' : ' حتى ${fullDate(readDate(e['end'])!)}'}',
                      size: 11,
                      color: muted,
                    ),
                  ],
                ),
              ),
              Icon(_edit, color: muted, size: 16),
            ],
          ),
          () => editEvent(old: e),
          pad: const EdgeInsets.symmetric(vertical: 9),
        ),
      _gap,
      btn('اختيار العطل العراقية', holidayPicker, symbol: Icons.add),
      _gap,
      txt(
        'راجع مواعيد العطل والامتحانات مع مدرستك. تُحدّد العطل المحلية حسب المحافظة المختارة.',
        size: 12,
        color: muted,
      ),
    ]);
  }
}
