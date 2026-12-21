part of 'workspace.dart';

extension _Planning on _WorkspaceState {
  Widget toolbar(bool annual) => list([
    txt(_tabs[annual ? 1 : 2], size: 23, weight: 7),
    txt(
      'الرياضيات · ${number(table.start.year)} – ${number(table.end.year)}${m.config['sample'] == true ? ' · مواعيد تجريبية' : ''}',
      color: muted,
    ),
    Row(
      children: [
        Expanded(child: btn(gradeName(m.grade), pickGrade, symbol: Icons.school_outlined, pad: 6)),
        _space,
        icon(Icons.tune, 'إعدادات الدوام', settings, size: 44, border: edge, fill: panel, color: ink),
        _space,
        if (annual)
          icon(
            Icons.visibility_outlined,
            'معاينة الخطة السنوية',
            () => preview(true),
            fill: _teal,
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
    final upcoming = table.rows.where((r) => !r.taught).firstOrNull;
    return list([
      toolbar(true),
      pairColumns(
        list([
          Container(
            height: 78,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              gradient: const LinearGradient(colors: [Color(0xff069987), Color(0xff035957)]),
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
          card([
            title('أسبوع المراجعة قبل الامتحانات', _calendar),
            _gap,
            for (final kind in ['midterm', 'final']) ...[
              reviewButton(kind),
              if (kind == 'midterm') const SizedBox(height: 6),
            ],
          ]),
          if (table.missing > 0) shortage(),
          paperPanel(true),
        ]),
        list([
          card([
            title('متابعة التدريس', Icons.gps_fixed),
            _gap,
            progress(),
            _gap,
            btn(
              'فتح أول حصة غير منجزة',
              upcoming == null ? null : () => openLesson(upcoming.lesson, upcoming.session),
              symbol: Icons.menu_book_outlined,
            ),
          ]),
          if (table.rows.any((r) => r.late(m.today))) lateCard(),
          info(),
          if (m.plan['last'] != null) undo(),
        ]),
      ),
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

  Widget calendarView() => list([
    duo(
      btn(
        'مواعيد اليومية',
        () => switchCalendar(false),
        solid: !m.annualScope,
        symbol: Icons.menu_book_outlined,
        pad: 4,
      ),
      btn('مواعيد السنوية', () => switchCalendar(true), solid: m.annualScope, symbol: _calendar, pad: 4),
    ),
    toolbar(false),
    if (table.missing > 0) shortage(),
    pairColumns(
      list([calendar(false), details(), if (m.plan['last'] != null) undo()]),
      list([eventsList(), info()]),
    ),
  ]);
  Widget miniCalendar() => calendar(true);
  Widget calendar(bool mini) {
    final end = DateTime.utc(month.year, month.month + 1, 0), first = month.weekday % 7;
    final startMonth = DateTime.utc(table.start.year, table.start.month);
    final endMonth = DateTime.utc(table.end.year, table.end.month);
    void move(int n) => update(() => month = DateTime.utc(month.year, month.month + n));
    return card([
      if (mini)
        title(
          'التقويم العراقي',
          _calendar,
          icon(Icons.add, 'إضافة عطلة أو امتحان', () => editEvent(), border: edge),
        ),
      Row(
        children: [
          icon(
            Icons.chevron_right,
            'الشهر السابق',
            month.isAfter(startMonth) ? () => move(-1) : null,
            size: 34,
            color: muted,
          ),
          fit('${months[month.month - 1]} ${number(month.year)}', size: 14, weight: 7),
          icon(
            Icons.chevron_left,
            'الشهر التالي',
            month.isBefore(endMonth) ? () => move(1) : null,
            size: 34,
            color: muted,
          ),
          const Spacer(),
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
            h: 34,
            pad: 6,
            size: 11,
            symbol: Icons.schedule,
          ),
        ],
      ),
      _gap,
      Row(
        children: [
          for (final day in weekdays)
            Expanded(
              child: Center(child: fit(mini ? day.substring(2, 3) : day, size: 10, color: muted, weight: 4)),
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
      Divider(color: edge, height: 24),
      Wrap(
        spacing: 12,
        runSpacing: 5,
        alignment: WrapAlignment.center,
        children: [
          for (final (s, c) in [
            (mini ? 'مواعيد الدرس' : 'اليوم المحدد', _teal),
            ('منجزة', const Color(0xff73dec5)),
            ('عطلة', Colors.deepOrangeAccent),
            ('امتحان', Colors.deepPurpleAccent),
            ('مراجعة', Colors.amber.shade700),
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 4, backgroundColor: c),
                const SizedBox(width: 4),
                txt(s, size: 10, color: muted),
              ],
            ),
        ],
      ),
    ]);
  }

  Widget cell(DateTime d, bool mini) {
    final row = table.byDay[d], e = table.blocked[d]?.first;
    final complete = table.onDay[d]?.every((r) => r.taught) == true;
    final chosen = mini ? row?.lesson == m.lesson : selected == d;
    final disabled = d.isBefore(table.start) || d.isAfter(table.end);
    final off = !table.weekdaysOn.contains(d.weekday % 7) || d.isAfter(table.last);
    final hue = e == null
        ? null
        : e['type'] == 'review'
        ? Colors.amber
        : ['exam', 'midterm', 'final'].contains(e['type'])
        ? Colors.deepPurpleAccent
        : Colors.deepOrange;
    return tap(
      SizedBox(
        height: mini ? 35 : 43,
        child: Center(
          child: fit(
            number(d.day),
            color: chosen
                ? _white
                : complete
                ? accent
                : off || disabled
                ? muted
                : ink,
          ),
        ),
      ),
      disabled
          ? null
          : () {
              if (mini) {
                navigate(2, day: d);
              } else {
                update(() => selected = d);
              }
            },
      hint: '${sessionDate(d)} · ${e?['name'] ?? row?.lesson.title ?? (off ? 'لا توجد حصة' : 'متاح')}',
      fill: chosen
          ? _teal
          : hue != null
          ? hue.withValues(alpha: .18)
          : complete
          ? soft
          : off || disabled
          ? bg
          : panel,
      border: d == m.today ? accent : edge,
    );
  }

  Widget details() {
    final periods = table.onDay[selected], events = table.blocked[selected] ?? [];
    return card([
      title(sessionDate(selected), _calendar),
      _gap,
      if (events.isNotEmpty)
        for (final e in events) btn(e['name'], () => editEvent(old: findEvent(e['id'])), symbol: _edit)
      else if (periods != null) ...[
        for (final r in periods) ...[
          txt('${r.lesson.title} · ${r.label}', weight: 7, size: 15),
          _gap,
          if (m.annualScope)
            btn('خيارات الحصة', () => when(r), symbol: Icons.schedule)
          else
            duo(
              btn(
                'فتح الدرس',
                () => openLesson(r.lesson, r.session),
                symbol: Icons.menu_book_outlined,
                solid: true,
              ),
              btn('خيارات الحصة', () => when(r), symbol: Icons.schedule),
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
      btn('إضافة عطلة أو امتحان', () => editEvent(), link: true, symbol: Icons.add),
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
