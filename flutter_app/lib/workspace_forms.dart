part of 'workspace.dart';

typedef Refresh = void Function();
typedef Panel = Widget Function(Refresh refresh);

extension _Forms on _WorkspaceState {
  void pop() => Navigator.of(context).pop();
  Future<void> sheet(String heading, Panel body, {Panel? footer, bool scrollable = true}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x730c253d),
      constraints: const BoxConstraints(maxWidth: 750),
      builder: (ctx) => BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
        child: Theme(
          data: uiTheme,
          child: StatefulBuilder(
            builder: (c, set) {
              void refresh() {
                if (c.mounted) set(() {});
              }

              final inset = MediaQuery.viewInsetsOf(c).bottom;
              final content = body(refresh);
              return Padding(
                padding: EdgeInsets.only(bottom: inset),
                child: Theme(
                  data: uiTheme,
                  child: Material(
                    color: panel,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                    clipBehavior: Clip.antiAlias,
                    child: SafeArea(
                      top: false,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .94),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                              child: Row(
                                children: [
                                  Expanded(child: fit(heading, size: 17, weight: 7)),
                                  icon(Icons.close, 'إغلاق', pop, color: muted, size: 44),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: edge),
                            Flexible(
                              child: scrollable
                                  ? SingleChildScrollView(padding: const EdgeInsets.all(14), child: content)
                                  : content,
                            ),
                            if (footer != null)
                              Container(
                                decoration: BoxDecoration(
                                  color: panel,
                                  border: Border(top: BorderSide(color: edge)),
                                ),
                                padding: const EdgeInsets.all(14),
                                child: footer(refresh),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget actions(String label, VoidCallback? action) =>
      duo(btn(label, action, solid: true, symbol: Icons.check), btn('إلغاء', pop));
  Future<bool> confirm(String heading, String message, {String ok = 'اعتماد'}) async {
    bool approved = false;
    await sheet(
      heading,
      (_) => SizedBox(width: double.infinity, child: txt(message, size: 14, height: 1.9)),
      footer: (_) => actions(ok, () {
        approved = true;
        pop();
      }),
    );
    return approved;
  }

  Widget select(String value, Map<String, String> choices, ValueChanged<String> onChanged) {
    return Container(
      height: 45,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: edge),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          dropdownColor: panel,
          borderRadius: BorderRadius.circular(13),
          menuMaxHeight: 400,
          value: choices.containsKey(value) ? value : choices.keys.first,
          icon: Icon(_down, color: ink, size: 19),
          items: [
            for (final item in choices.entries)
              DropdownMenuItem(value: item.key, child: txt(item.value, lines: 1, size: 12.5)),
          ],
          onChanged: (s) {
            if (s != null) onChanged(s);
          },
        ),
      ),
    );
  }

  Widget field(
    String label,
    String initial,
    ValueChanged<String> onChanged, {
    int lines = 1,
    int limit = 80,
    Key? key,
  }) => TextFormField(
    key: key,
    initialValue: initial,
    maxLines: lines,
    maxLength: limit,
    onChanged: onChanged,
    style: style(14),
    decoration: InputDecoration(labelText: label, counterText: '', alignLabelWithHint: lines > 1),
  );
  Widget labelled(String text, Widget child) =>
      list([txt(text, color: muted, weight: 5, size: 12.5), child], gap: 4);
  Future<void> profile() async {
    String name = m.db['teacher'], school = m.db['school'], group = m.db['group'];
    await sheet(
      'بيانات المعلّم',
      (_) => list([
        field('اسم المعلّم', name, (s) => name = s),
        field('المدرسة', school, (s) => school = s),
        field('الشعبة', group, (s) => group = s),
      ]),
      footer: (_) => actions('حفظ', () {
        change(() {
          m.db.addAll({'teacher': name.trim(), 'school': school.trim(), 'group': group.trim()});
        });
        pop();
        note('حُفظت بيانات المعلّم');
      }),
    );
  }

  Future<void> pickGrade() => sheet(
    'اختر الصف الدراسي',
    (_) => list([
      for (var i = 1; i <= 6; i++)
        btn(
          gradeName(i),
          () {
            grade(i);
            pop();
          },
          symbol: i == m.grade ? Icons.check : Icons.school_outlined,
          solid: i == m.grade,
        ),
    ]),
  );
  Future<void> pickLesson() {
    resetSearch();
    return sheet(
      'اختر موضوع الدرس',
      (refresh) => list([
        labelled(
          'الصف الدراسي',
          select('${m.grade}', {for (var i = 1; i <= 6; i++) '$i': gradeName(i)}, (s) {
            grade(int.parse(s));
            refresh();
          }),
        ),
        KeyedSubtree(key: ValueKey(m.grade), child: lookup(true, refresh)),
      ]),
    );
  }

  Future<void> showWeek(DateTime date) {
    var anchor = date.isBefore(table.start)
        ? table.start
        : date.isAfter(table.end)
        ? table.end
        : date;
    return sheet('أسبوعي', (refresh) {
      final sunday = shift(anchor, -(anchor.weekday % 7));
      final days = [
        for (int i = 0; i < 7; i++)
          if (!shift(sunday, i).isBefore(table.start) && !shift(sunday, i).isAfter(table.end))
            shift(sunday, i),
      ];
      final rows = days.expand((d) => table.onDay[d] ?? <Period>[]);
      return list([
        Row(
          children: [
            icon(
              Icons.chevron_right,
              'الأسبوع السابق',
              days.first == table.start
                  ? null
                  : () {
                      anchor = shift(sunday, -1);
                      refresh();
                    },
              border: edge,
            ),
            Expanded(
              child: Center(
                child: fit('${shortDate(days.first)} – ${fullDate(days.last)}', size: 14, weight: 7),
              ),
            ),
            icon(
              Icons.chevron_left,
              'الأسبوع التالي',
              days.last == table.end
                  ? null
                  : () {
                      anchor = shift(sunday, 7);
                      refresh();
                    },
              border: edge,
            ),
          ],
        ),
        txt(
          'الحصص المنجزة  ${number(rows.where((r) => r.taught).length)} من ${number(rows.length)}',
          weight: 7,
        ),
        for (final d in days)
          for (final r in table.onDay[d] ?? <Period?>[null]) weekRow(d, r),
        duo(
          btn(
            'هذا الأسبوع',
            m.today.isBefore(table.start) || m.today.isAfter(table.end)
                ? null
                : () {
                    anchor = m.today;
                    refresh();
                  },
          ),
          btn('أسبوع الدرس', () {
            anchor = selected;
            refresh();
          }),
        ),
      ], gap: 7);
    });
  }

  Widget weekRow(DateTime day, Period? r) {
    return tap(
      Row(
        children: [
          SizedBox(
            width: 67,
            child: txt(
              '${weekdays[day.weekday % 7]}\n${number(day.day)}',
              size: 12,
              weight: 7,
              color: accent,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                txt(
                  r?.lesson.title ??
                      table.blocked[day]?.first['name'] ??
                      (table.weekdaysOn.contains(day.weekday % 7) ? 'يوم احتياط' : 'خارج أيام التدريس'),
                  weight: 7,
                ),
                txt(
                  r == null ? 'عرض في التقويم' : '${r.label}${r.taught ? ' · تمّ التدريس' : ''}',
                  color: muted,
                  size: 11,
                ),
              ],
            ),
          ),
          Icon(r?.taught == true ? Icons.check : Icons.chevron_left, color: accent),
        ],
      ),
      () {
        pop();
        if (r == null) {
          navigate(2, day: day);
        } else {
          openLesson(r.lesson, r.session);
        }
      },
      border: edge,
      fill: day == m.today ? soft : panel,
      pad: const EdgeInsets.all(10),
    );
  }

  Future<void> editPart(List<Part> parts, Part? old) {
    final original = m.originals(m.sheet(m.lesson)).where((p) => p.id == old?.id).firstOrNull;
    String label = old?.item.label ?? '', text = old?.item.text ?? '';
    int session = old?.session ?? (m.session == 0 ? 1 : m.session), revision = 0;
    bool hidden = old?.hidden ?? false;
    return sheet(
      old == null ? 'إضافة فقرة' : 'تعديل الفقرة',
      (refresh) => list([
        if (old == null)
          field('عنوان الفقرة', label, (v) {
            label = v;
            refresh();
          })
        else
          txt(entryTitle(old.item), size: 16, weight: 7),
        field('نصّ الفقرة', text, (v) => text = v, lines: 6, limit: 6000, key: ValueKey(revision)),
        if (original?.item.figure != null && text == original!.item.text)
          Image.asset(original.item.figure!.asset),
        duo(
          labelled(
            'الحصة',
            m.lesson.singleSession
                ? txt('حصة واحدة')
                : select('$session', {'1': sessionLabel(1), '2': sessionLabel(2)}, (v) {
                    session = int.parse(v);
                    refresh();
                  }),
          ),
          labelled(
            'الظهور',
            select('$hidden', const {'false': 'ظاهرة في الورقة', 'true': 'مخفية'}, (v) {
              hidden = v == 'true';
              refresh();
            }),
          ),
        ),
        txt('تُطبّق التعديلات على «${m.lesson.title}» فقط.', color: muted),
        if (original != null)
          btn(
            'استرجاع النص الأصلي',
            () {
              text = original.item.text;
              revision++;
              refresh();
            },
            link: true,
            symbol: Icons.restore,
          )
        else if (old != null)
          btn(
            'حذف الفقرة',
            () {
              parts.remove(old);
              writeParts(parts);
              pop();
            },
            color: Colors.red,
            symbol: Icons.delete_outline,
          ),
      ]),
      footer: (_) => actions(
        'حفظ',
        label.trim().isEmpty
            ? null
            : () {
                final value = (
                  id: old?.id ?? 'u${DateTime.now().microsecondsSinceEpoch}',
                  session: session,
                  hidden: hidden,
                  custom: original == null,
                  item: original != null && text.trim() == original.item.text
                      ? original.item
                      : entry(label.trim(), text.trim(), page: original?.item.page),
                );
                if (old != null && old.session == session) {
                  parts[parts.indexOf(old)] = value;
                } else {
                  parts.remove(old);
                  parts.add(value);
                }
                if (m.session != 0) m.session = session;
                writeParts(parts);
                pop();
              },
      ),
    );
  }

  void toggle(Period r) {
    if (r.date == null) return;
    change(() {
      if (r.taught) {
        m.done.remove(r.key);
      } else {
        m.done[r.key] = dateKey(r.date!);
      }
      m.schedule = Schedule(m.config, m.lessons, m.done);
    });
  }

  Future<void> when(Period r) {
    DateTime target = r.date ?? table.start;
    return sheet(
      '${r.label} · ${r.lesson.title}',
      (refresh) => list([
        txt(r.date == null ? 'غير مجدولة' : sessionDate(r.date), weight: 7),
        if (!m.annualScope)
          btn('فتح الدرس', () {
            pop();
            openLesson(r.lesson, r.session);
          }, symbol: Icons.menu_book_outlined),
        btn(
          r.taught ? 'إلغاء تسجيل الإنجاز' : 'تسجيل تدريس الحصة',
          r.date == null
              ? null
              : () {
                  pop();
                  toggle(r);
                },
          symbol: Icons.check_circle_outline,
          solid: true,
        ),
        if (!r.taught) ...[
          dateInput('لا تُجدول الحصة قبل', target, (v) {
            target = v;
            refresh();
          }),
          btn('مراجعة الموعد', () {
            pop();
            final c = clone(m.config);
            c['limits'][r.key] = dateKey(target);
            propose(c, 'تأجيل ${r.label}');
          }, symbol: Icons.schedule),
          if (m.config['limits'][r.key] != null)
            btn('إلغاء التأجيل', () {
              pop();
              final c = clone(m.config);
              c['limits'].remove(r.key);
              propose(c, 'إلغاء التأجيل');
            }, link: true),
        ],
        if (r.date != null)
          btn(
            'عرض في التقويم',
            () {
              pop();
              navigate(2, day: r.date);
            },
            symbol: _calendar,
            link: true,
          ),
      ]),
    );
  }

  Widget dateInput(String label, DateTime value, ValueChanged<DateTime> changed) => labelled(
    label,
    btn(sessionDate(value), () => pickDate(label, value, changed), symbol: _calendar, key: Key(label)),
  );
  Future<void> pickDate(String heading, DateTime initial, ValueChanged<DateTime> callback) {
    DateTime d = initial;
    return sheet(
      heading,
      (refresh) {
        final count = DateTime.utc(d.year, d.month + 1, 0).day;
        void set(int year, int month, int day) {
          d = DateTime.utc(year, month, math.min(day, DateTime.utc(year, month + 1, 0).day));
          refresh();
        }

        return list([
          txt(sessionDate(d), size: 16, color: accent, weight: 7, align: TextAlign.center),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: labelled(
                  'اليوم',
                  select('${d.day}', {
                    for (var i = 1; i <= count; i++) '$i': number(i),
                  }, (s) => set(d.year, d.month, int.parse(s))),
                ),
              ),
              _space,
              Expanded(
                flex: 5,
                child: labelled(
                  'الشهر',
                  select('${d.month}', {
                    for (var i = 1; i <= 12; i++) '$i': months[i - 1],
                  }, (s) => set(d.year, int.parse(s), d.day)),
                ),
              ),
              _space,
              Expanded(
                flex: 4,
                child: labelled(
                  'السنة',
                  select('${d.year}', {
                    for (var i = 1900; i <= 2200; i++) '$i': number(i),
                  }, (s) => set(int.parse(s), d.month, d.day)),
                ),
              ),
            ],
          ),
          btn(
            'اليوم',
            () {
              d = iraqToday;
              refresh();
            },
            link: true,
            symbol: Icons.today,
          ),
        ]);
      },
      footer: (_) => actions('اعتماد', () {
        callback(d);
        pop();
      }),
    );
  }

  Future<void> settings() {
    final c = clone(m.config);
    var start = table.start, end = table.end, ref = m.today;
    bool auto = readDate(m.plan['ref']) == null;
    final days = table.weekdaysOn.toSet();
    return sheet(
      'إعدادات الدوام · ${m.scopeName}',
      (refresh) => list([
        dateInput('بداية الدوام', start, (v) {
          start = v;
          refresh();
        }),
        dateInput('نهاية الدوام', end, (v) {
          end = v;
          refresh();
        }),
        labelled(
          'أيام تدريس الرياضيات',
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (int i = 0; i < 7; i++)
                btn(
                  weekdays[i],
                  () {
                    if (!days.remove(i)) days.add(i);
                    refresh();
                  },
                  solid: days.contains(i),
                  h: 40,
                  size: 12,
                ),
            ],
          ),
        ),
        labelled(
          'المحافظة',
          select(c['province'] ?? 'بغداد', {for (final s in provinces) s: s}, (s) {
            c['province'] = s;
            refresh();
          }),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: c['pair'] == true,
          onChanged: (v) {
            c['pair'] = v == true;
            refresh();
          },
          title: txt('السماح بحصتين للدرس نفسه في يوم واحد عند الحاجة'),
        ),
        dateInput('تاريخ متابعة الإنجاز', auto ? iraqToday : ref, (v) {
          ref = v;
          auto = false;
          refresh();
        }),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: auto,
          onChanged: (v) {
            auto = v!;
            refresh();
          },
          title: txt('استخدام تاريخ اليوم في العراق تلقائيًا'),
        ),
      ]),
      footer: (_) => actions('مراجعة الجدول', () {
        if (days.isEmpty || end.isBefore(start) || end.difference(start).inDays > 370) {
          note('اختر أيام تدريس وتواريخ ضمن سنة واحدة.');
          return;
        }
        c.addAll({
          'start': dateKey(start),
          'end': dateKey(end),
          'days': days.toList()..sort(),
          'sample': false,
        });
        pop();
        propose(c, 'ضبط مواعيد الدوام', ref: auto ? '' : dateKey(ref), first: table.start != start);
      }),
    );
  }

  Future<void> editEvent({Json? old, String kind = 'official'}) {
    final e = old == null ? <String, dynamic>{} : clone(old);
    String type = e['type'] ?? kind;
    String name = e['name'] ?? (type == 'midterm' || type == 'final' ? eventNames[type]! : '');
    var start = readDate(e['start']) ?? selected, end = readDate(e['end']) ?? selected;
    String province = e['province'] ?? m.config['province'] ?? 'بغداد';
    return sheet(
      old == null ? 'إضافة فترة' : 'تعديل الفترة',
      (refresh) => list([
        labelled(
          'نوع الفترة',
          select(type, eventNames, (s) {
            if (name.isEmpty || eventNames.values.contains(name)) name = eventNames[s]!;
            type = s;
            refresh();
          }),
        ),
        field('اسم الفترة', name, (s) => name = s, key: ValueKey(type)),
        if (type == 'local')
          labelled(
            'المحافظة',
            select(province, {for (final p in provinces) p: p}, (v) {
              province = v;
              refresh();
            }),
          ),
        dateInput('من', start, (d) {
          start = d;
          if (end.isBefore(d)) end = d;
          refresh();
        }),
        dateInput('إلى', end, (d) {
          end = d;
          refresh();
        }),
        if (old != null)
          btn(
            'حذف الفترة',
            () {
              pop();
              final c = clone(m.config);
              (c['events'] as List).removeWhere((a) => a['id'] == old['id']);
              propose(c, 'حذف ${old['name']}');
            },
            symbol: Icons.delete_outline,
            color: Colors.red,
          ),
      ]),
      footer: (_) => actions('مراجعة التغييرات', () {
        if (end.isBefore(start) || end.isBefore(table.start) || start.isAfter(shift(table.end, 7))) {
          note('راجع بداية الفترة ونهايتها ضمن العام الدراسي.');
          return;
        }
        final c = clone(m.config);
        (c['events'] as List).removeWhere((a) => a['id'] == e['id']);
        (c['events'] as List).add({
          'id': e['id'] ?? 'p${DateTime.now().microsecondsSinceEpoch}',
          'type': type,
          'name': name.trim().isEmpty ? eventNames[type] : name.trim(),
          'start': dateKey(start),
          'end': dateKey(end),
          if (type == 'local') 'province': province,
        });
        pop();
        propose(c, 'تعديل العطل والامتحانات');
      }),
    );
  }

  Future<void> holidayPicker() async {
    final c = clone(m.config);
    final choices = holidays(table.start, table.end);
    try {
      final lunar = await PlanStore.channel.invokeListMethod<String>('lunarHolidays', [
        dateKey(table.start),
        dateKey(table.end),
      ]);
      for (final line in lunar ?? <String>[]) {
        final fields = line.split('|');
        choices.add({
          'id': 'h${fields[0]}-moon',
          'start': fields[0],
          'end': fields[1],
          'type': 'official',
          'name': fields[2],
          'estimated': true,
        });
      }
    } on MissingPluginException {
      /* Non-Android tests use fixed dates only. */
    }
    if (!mounted) return;
    choices.sort((a, b) => a['start'].compareTo(b['start']));
    final events = c['events'] as List;
    await sheet(
      'اختيار العطل العراقية',
      (refresh) => list([
        txt('العطل الهجرية تقديرية. راجع مواعيدها مع المدرسة.', color: muted),
        for (final h in choices)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: txt(h['name'], weight: 7),
            subtitle: txt(
              '${sessionDate(readDate(h['start']))}${h['estimated'] == true ? ' · تقديرية' : ''}',
              color: muted,
              size: 11,
            ),
            value: events.any((e) => e['start'] == h['start'] && e['name'] == h['name']),
            onChanged: (checked) {
              if (checked == true) {
                events.add(h);
              } else {
                events.removeWhere((e) => e['start'] == h['start'] && e['name'] == h['name']);
              }
              refresh();
            },
          ),
      ], gap: 3),
      footer: (_) => actions('مراجعة', () {
        pop();
        propose(c, 'العطل العراقية');
      }),
    );
  }

  Future<void> propose(Json c, String label, {String? ref, bool undo = false, bool first = false}) async {
    c = clone(c)..['scope'] = m.scope;
    final next = Schedule(c, m.lessons, m.done);
    if (first && next.days.isNotEmpty && next.days.first != next.start) {
      if (!await confirm(
        'بداية الدوام',
        'اليوم المحدد عطلة أو خارج أيام التدريس. أول يوم متاح هو ${sessionDate(next.days.first)}.',
        ok: 'اختيار أول يوم متاح',
      ))
        return;
      final copy = clone(c);
      copy['start'] = dateKey(next.days.first);
      return propose(copy, label, ref: ref, first: true);
    }
    final moves = next.rows.where((r) => table.byKey[r.key]!.date != r.date).toList();
    final blocked = next.conflicts.isNotEmpty;
    final alt = next.missing > 0 && c['pair'] != true
        ? Schedule(clone(c)..['pair'] = true, m.lessons, m.done)
        : null;
    void retry(bool pair) {
      pop();
      propose(clone(c)..['pair'] = pair, label, ref: ref, first: first, undo: undo);
    }

    await sheet(
      'مراجعة التغييرات',
      (_) => list([
        txt(label, size: 16, weight: 7),
        txt(
          'الخطة ${m.scopeName} · ${number(next.rows.length)} حصة · ${number(next.days.length)} يوم تدريس',
          color: accent,
        ),
        if (next.missing > 0)
          txt(
            'وُزِّعت ${number(next.rows.length - next.missing)} حصة. يمكنك اعتماد المتاح وإبقاء ${number(next.missing)} حصة بلا تاريخ لتحديد مواعيدها لاحقًا.',
          ),
        if (next.paired.isNotEmpty)
          ExpansionTile(
            title: txt('أيام الحصتين (${number(next.paired.length)})'),
            children: [
              for (final entry in next.onDay.entries.where((e) => e.value.length == 2))
                txt('${sessionDate(entry.key)} · ${entry.value.first.lesson.title}'),
            ],
          ),
        if (alt != null && alt.missing < next.missing && alt.conflicts.isEmpty)
          btn('تجربة حصتين في ${number(alt.paired.length)} يومًا', () => retry(true), symbol: _calendar)
        else if (c['pair'] == true)
          btn('العودة إلى حصة في اليوم', () => retry(false), symbol: Icons.undo),
        for (final r in next.conflicts.take(8))
          txt('يتعارض التعديل مع ${r.label} التي دُرست من «${r.lesson.title}».', color: Colors.deepOrange),
        txt('الحصص التي ستتغيّر مواعيدها · ${number(moves.length)}', color: muted),
        for (final r in moves)
          Row(
            children: [
              Expanded(child: txt('${r.lesson.title} · ${r.label}', size: 12)),
              _space,
              txt('${shortStamp(table.byKey[r.key]!.date)} ← ${shortStamp(r.date)}', size: 11, color: accent),
            ],
          ),
      ]),
      footer: (_) => actions(
        blocked
            ? 'تعديل الدوام'
            : next.missing > 0
            ? 'اعتماد المتاح'
            : 'اعتماد التوزيع',
        () {
          pop();
          if (blocked) {
            settings();
            return;
          }
          change(() {
            m.plan['last'] = undo ? null : {'config': m.config, 'ref': m.plan['ref'], 'label': label};
            c['pinned'] = next.paired.toList();
            m.plan['config'] = c;
            m.schedule = next;
            if (ref != null) m.plan['ref'] = ref;
            if (first) {
              m.plan['lesson'] = m.lessons.first.id;
              m.session = 1;
            }
            selectLessonDate();
          });
          note('حُفظت مواعيد الخطة ${m.scopeName} فقط');
        },
      ),
    );
  }

  String shortStamp(DateTime? date) => date == null ? '—' : shortDate(date);
}
