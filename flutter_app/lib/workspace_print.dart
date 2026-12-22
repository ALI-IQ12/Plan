part of 'workspace.dart';

extension _Output on _WorkspaceState {
  List<PlanPaper> lessonPages(Lesson l, {bool course = false, bool manual = false}) {
    final day = m.sheet(l, course: course);
    return PaperLayout.daily(
      day,
      dateFields: !course || manual,
      edited: m.edits.containsKey(l.id)
          ? [
              for (final part in m.parts(day))
                if (!part.hidden) (id: part.id, session: part.session, item: part.item),
            ]
          : null,
    );
  }

  List<PlanPaper> yearPages() {
    final teacher = [m.db['teacher'], m.db['school']].where((s) => s != '').join('     ');
    final style = m.paper(true);
    if (cachedSchedule != table || cachedStyle != style || cachedTeacher != teacher) {
      cachedYear = PaperLayout.annual(
        table.annual(m.grade, teacher),
        style,
        margins: readPaperMargins(readMap(m.legacy['annual'])['margins']),
      );
      cachedTeacher = teacher;
      cachedSchedule = table;
      cachedStyle = style;
    }
    return cachedYear!;
  }

  Widget outputButton(bool print) {
    final fg = print ? accent : _white;
    final label = print ? 'طباعة الخطة' : 'حفظ الخطة';
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x16082f2e), blurRadius: 7, offset: Offset(0, 3))],
        gradient: print ? null : const LinearGradient(colors: [Color(0xff076e63), Color(0xff078375)]),
      ),
      child: tap(
        SizedBox(
          height: 50,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 6 : 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 27,
                  height: 28,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(print ? _print : Icons.insert_drive_file_outlined, color: fg, size: 26),
                      if (print)
                        const Positioned(
                          top: 10,
                          right: 6,
                          child: CircleAvatar(radius: 1.6, backgroundColor: Color(0xffffae3b)),
                        )
                      else
                        Positioned(
                          bottom: 1,
                          left: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xffffdf91),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                            child: const Text(
                              'PDF',
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                color: Color(0xff133e42),
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(width: small ? 4 : 9),
                Expanded(
                  child: Center(child: fit(label, size: 14, weight: 7, color: fg)),
                ),
                SizedBox(width: small ? 1 : 7),
                Icon(_down, color: fg.withValues(alpha: .8), size: 19),
              ],
            ),
          ),
        ),
        () => chooseOutput(page == 1, print, index: page == 1 ? yearIndex : dayIndex),
        key: Key('${print ? 'print' : 'save'}-$page'),
        hint: '$label ${m.scopeName}${print ? '' : ' PDF'}',
        radius: 14,
        fill: print ? panel : null,
        border: print ? accent.withValues(alpha: .4) : null,
      ),
    );
  }

  Widget paperHeading(bool annual) => title(
    '${editing ? 'محرّر' : 'ورقة'} الخطة ${annual ? 'السنوية' : 'اليومية'}',
    editing ? Icons.edit_note_rounded : Icons.description_outlined,
    btn(
      editing ? 'العودة للورقة' : 'تعديل الخطة',
      () {
        resetSearch();
        update(() {
          editing = !editing;
          manage = false;
          onSheet = editing && annual;
        });
      },
      symbol: editing ? Icons.visibility_outlined : _edit,
      solid: true,
      size: 12,
      h: 40,
      pad: 8,
    ),
  );

  Widget paperPanel(bool annual) {
    if (editing && !annual) return editor();
    final pages = annual ? yearPages() : lessonPages(m.lesson);
    final index = (annual ? yearIndex : dayIndex).clamp(0, pages.length - 1);
    final paper = pages[index];
    if (editing) {
      return card([
        paperHeading(true),
        _gap,
        title(
          'توزيع الدروس',
          Icons.checklist_rtl,
          btn('التقويم', () => navigate(2), symbol: _calendar, link: true),
        ),
        _gap,
        duo(
          btn('دروس الصفحة ${number(index + 1)}', () => update(() => onSheet = true), solid: onSheet),
          btn('كل الدروس', () => update(() => onSheet = false), solid: !onSheet),
        ),
        _gap,
        lookup(false, () => update(), ids: onSheet ? paper.lessonIds : null),
      ]);
    }
    final lessonIndex = m.lessons.indexOf(m.lesson);
    void move(int amount) {
      final target = index + amount;
      if (target >= 0 && target < pages.length) {
        update(() {
          if (annual) {
            yearIndex = target;
          } else {
            dayIndex = target;
          }
        });
      } else if (!annual) {
        change(() {
          m.plan['lesson'] = m.lessons[lessonIndex + amount].id;
          m.session = 1;
          dayIndex = amount > 0 ? 0 : lessonPages(m.lesson).length - 1;
          selectLessonDate();
        });
      }
    }

    return card([
      paperHeading(annual),
      _gap,
      tap(
        RepaintBoundary(child: PaperThumbnail(paper: paper)),
        () => zoom(paper),
        key: Key('inline-${annual ? 1 : 0}'),
        hint: 'تكبير ورقة الخطة',
        border: edge,
        radius: 4,
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          icon(
            Icons.chevron_right,
            'السابق',
            index > 0 || (!annual && lessonIndex > 0) ? () => move(-1) : null,
            border: edge,
          ),
          _space,
          Expanded(
            child: Center(
              child: fit(
                !annual && pages.length == 1
                    ? 'الموضوع ${number(lessonIndex + 1)} من ${number(m.lessons.length)}'
                    : 'الورقة ${number(index + 1)} من ${number(pages.length)}',
                weight: 7,
                size: 12,
              ),
            ),
          ),
          _space,
          icon(
            Icons.chevron_left,
            'التالي',
            index + 1 < pages.length || (!annual && lessonIndex + 1 < m.lessons.length)
                ? () => move(1)
                : null,
            border: edge,
          ),
          _space,
          icon(Icons.zoom_in, 'تكبير الورقة', () => zoom(paper), fill: soft),
        ],
      ),
      const SizedBox(height: 8),
      if (annual)
        duo(
          btn(
            'تصميم الورقة · ${m.paper(true).name}',
            () => designs(true),
            symbol: Icons.grid_view_outlined,
            pad: 4,
            size: 12,
          ),
          btn('ضبط الدوام', settings, symbol: Icons.tune, pad: 4, size: 12),
        )
      else
        dailyDesignButton(),
    ], padding: 11);
  }

  Widget dailyDesignButton() {
    final design = m.paper(false);
    return tap(
      Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [BoxShadow(color: Color(0x26133738), blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.asset(design.thumbnail(true), width: 32, height: 45, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fit('تصميم الورقة', size: 11.5, color: muted),
                fit(design.name, size: 14, weight: 7, color: ink),
              ],
            ),
          ),
          _space,
          Icon(Icons.palette_outlined, color: accent, size: 19),
          const SizedBox(width: 5),
          fit('تغيير', size: 12, weight: 7, color: accent),
          Icon(Icons.chevron_left, color: accent, size: 19, textDirection: TextDirection.ltr),
        ],
      ),
      () => designs(false),
      key: const Key('daily-design'),
      hint: 'تغيير تصميم الورقة، التصميم الحالي ${design.name}',
      fill: soft,
      border: accent.withValues(alpha: .18),
      radius: 14,
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  Future<void> designs(bool annual) async {
    await sheet(
      'تصميم الورقة',
      (_) => list([
        txt('${_tabs[annual ? 1 : 0]}  ·  ${number(paperStyles.length)} تصميمًا'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: width < 580 ? 3 : 5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: .61,
          ),
          itemCount: paperStyles.length,
          itemBuilder: (_, i) {
            final design = paperStyles[i], on = m.paper(annual) == design;
            return tap(
              Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Image.asset(
                          design.thumbnail(!annual),
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                      Center(child: fit(design.name, size: 10, color: on ? accent : ink)),
                    ],
                  ),
                  if (on)
                    const Positioned(
                      top: 2,
                      right: 2,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: _teal,
                        child: Icon(Icons.check, color: _white, size: 15),
                      ),
                    ),
                ],
              ),
              () {
                change(() => m.db[annual ? 'annualPaper' : 'dailyPaper'] = design.id);
                pop();
              },
              fill: on ? soft : bg,
              border: on ? accent : edge,
              pad: const EdgeInsets.all(4),
            );
          },
        ),
      ]),
      footer: (_) => SizedBox(
        width: double.infinity,
        child: btn('العودة إلى المعاينة', pop, symbol: Icons.visibility_outlined),
      ),
    );
  }

  Future<void> zoom(PlanPaper paper) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (c) => Scaffold(
          backgroundColor: const Color(0xff12272f),
          appBar: AppBar(
            backgroundColor: const Color(0xff12272f),
            foregroundColor: _white,
            title: const Text(
              'معاينة الورقة',
              style: TextStyle(fontFamily: 'ReadexPro', fontSize: 18, color: _white),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(c), tooltip: 'إغلاق'),
            ],
            automaticallyImplyLeading: false,
          ),
          body: SafeArea(child: _ZoomPage(paper)),
        ),
      ),
    );
  }

  Future<void> preview(bool annual, {bool course = false}) async {
    int index = 0, pageIndex = 0;
    bool manual = false;
    List<PlanPaper> pages = [];
    void layout() {
      pages = annual
          ? yearPages()
          : lessonPages(course ? m.lessons[index] : m.lesson, course: course, manual: manual);
      pageIndex =
          (course
                  ? 0
                  : annual
                  ? yearIndex
                  : dayIndex)
              .clamp(0, pages.length - 1);
    }

    layout();
    await sheet(
      course ? 'الخطة اليومية للصف كاملًا' : 'معاينة ${_tabs[annual ? 1 : 0]}',
      (refresh) => list([
        if (course) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Icon(Icons.school_outlined, color: accent),
                _space,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      txt(gradeName(m.grade), weight: 7, color: accent),
                      txt(
                        '${number(m.lessons.length)} موضوعًا · ${number(table.rows.length)} حصة بالترتيب',
                        size: 12,
                        color: accent,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: manual,
            onChanged: (v) {
              manual = v!;
              layout();
              refresh();
            },
            title: txt('إظهار خانتَي اليوم والتاريخ فارغتين للكتابة باليد'),
            subtitle: txt(
              manual ? 'لن تُطبع مواعيد الحصص.' : 'تُطبع الحصص بدون يوم وتاريخ. تبقى مواعيدك محفوظة.',
              size: 11,
              color: muted,
            ),
          ),
          labelled(
            'معاينة موضوع من الملف',
            select(
              '$index',
              {
                for (final (i, l) in m.lessons.indexed)
                  '$i': '${number(i + 1)} · ${l.title} — ${l.chapterName}',
              },
              (s) {
                index = int.parse(s);
                layout();
                refresh();
              },
            ),
          ),
        ],
        Row(
          children: [
            Expanded(
              child: btn(
                'تصميم الورقة · ${m.paper(annual).name}',
                () async {
                  await designs(annual);
                  layout();
                  refresh();
                },
                symbol: Icons.grid_view_outlined,
                pad: 6,
              ),
            ),
            _space,
            btn('تكبير', () => zoom(pages[pageIndex]), symbol: Icons.zoom_in, link: true),
          ],
        ),
        if (pages.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              icon(
                Icons.chevron_right,
                'الورقة السابقة',
                pageIndex == 0
                    ? null
                    : () {
                        pageIndex--;
                        refresh();
                      },
                border: edge,
              ),
              txt('الورقة ${number(pageIndex + 1)} من ${number(pages.length)}', weight: 7),
              icon(
                Icons.chevron_left,
                'الورقة التالية',
                pageIndex == pages.length - 1
                    ? null
                    : () {
                        pageIndex++;
                        refresh();
                      },
                border: edge,
              ),
            ],
          ),
        GestureDetector(
          key: const Key('paper-preview'),
          onDoubleTap: () => zoom(pages[pageIndex]),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _white,
              border: Border.all(color: edge),
            ),
            child: InteractiveViewer(
              maxScale: 6,
              panEnabled: true,
              child: PaperThumbnail(paper: pages[pageIndex]),
            ),
          ),
        ),
      ]),
      footer: (_) => duo(
        btn(
          'حفظ PDF',
          () => chooseOutput(
            annual,
            false,
            whole: course,
            manual: manual,
            index: pageIndex,
            topic: course ? m.lessons[index] : null,
          ),
          symbol: Icons.file_download_outlined,
        ),
        btn(
          course ? 'طباعة الصف كاملًا' : 'طباعة',
          () => chooseOutput(
            annual,
            true,
            whole: course,
            manual: manual,
            index: pageIndex,
            topic: course ? m.lessons[index] : null,
          ),
          solid: true,
          symbol: _print,
          pad: 5,
        ),
      ),
    );
  }

  Future<void> chooseOutput(
    bool annual,
    bool print, {
    bool whole = false,
    bool manual = false,
    int index = 0,
    Lesson? topic,
  }) async {
    if (busy) return;
    final lesson = topic ?? m.lesson;
    final pages = annual ? yearPages() : lessonPages(lesson, course: topic != null, manual: manual);
    int selected = index.clamp(0, pages.length - 1);
    final action = print ? 'طباعة' : 'حفظ PDF';
    bool accepted = false;
    await sheet(
      '$action · ${_tabs[annual ? 1 : 0]}',
      (refresh) {
        Widget option(bool value, String label, String help, IconData glyph) => tap(
          Row(
            children: [
              Icon(glyph, size: 23, color: accent),
              _space,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(label, weight: 7, color: ink, size: 14),
                    txt(help, size: 11.5, color: muted),
                  ],
                ),
              ),
              _space,
              Icon(whole == value ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: accent),
            ],
          ),
          () {
            whole = value;
            refresh();
          },
          key: Key(value ? 'entire-file' : 'one-page'),
          fill: whole == value ? soft : panel,
          border: whole == value ? accent : edge,
          pad: const EdgeInsets.all(13),
        );
        return list([
          option(
            false,
            'الورقة الحالية',
            annual ? 'الورقة ${number(selected + 1)} من ${number(pages.length)}' : lesson.title,
            Icons.description_outlined,
          ),
          if (!whole && pages.length > 1)
            select(
              '$selected',
              {
                for (final (idx, paper) in pages.indexed)
                  '$idx': 'الورقة ${number(idx + 1)} · ${paper.title}',
              },
              (s) {
                selected = int.parse(s);
                refresh();
              },
            ),
          option(
            true,
            'الملف كاملًا',
            annual
                ? 'جميع أوراق الخطة السنوية · ${number(pages.length)}'
                : '${gradeName(m.grade)} · ${number(m.lessons.length)} موضوعًا بالترتيب',
            Icons.picture_as_pdf_outlined,
          ),
          if (whole && !annual)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: manual,
              onChanged: (v) {
                manual = v!;
                refresh();
              },
              title: txt('إظهار خانتَي اليوم والتاريخ فارغتين للكتابة باليد'),
              subtitle: txt('لن تتغيّر مواعيد الدروس المحفوظة.', color: muted, size: 11),
            ),
        ]);
      },
      footer: (_) => duo(
        btn(
          action,
          () {
            accepted = true;
            pop();
          },
          key: const Key('confirm-output'),
          symbol: print ? _print : Icons.file_download_outlined,
          solid: true,
        ),
        btn('إلغاء', pop),
      ),
    );
    if (!accepted || !mounted) return;
    final filename =
        'Khattati-${annual ? 'Annual' : 'Daily'}-${m.grade}-${whole
            ? 'Full'
            : annual
            ? 'Page-${selected + 1}'
            : lesson.id}.pdf';
    busy = true;
    bool cancelled = false, picked = false, completed = false, failed = false;
    final status = ValueNotifier<(String, double?, bool)>(('جارٍ تجهيز الملف…', null, true));
    DialogRoute<void>? dialog;
    try {
      // Destination first. A cancelled picker does not render or encode any page.
      if (!print) {
        picked = await PlanPdf.choose(filename);
        if (!picked || !mounted) return;
      }
      final route = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: panel,
            title: txt(print ? 'تجهيز الطباعة' : 'حفظ ملف PDF', weight: 7, size: 16),
            content: ValueListenableBuilder<(String, double?, bool)>(
              valueListenable: status,
              builder: (_, value, child) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinearProgressIndicator(value: value.$2, color: accent, backgroundColor: soft),
                  _gap,
                  txt(value.$1),
                  if (value.$3)
                    btn('إلغاء', () {
                      cancelled = true;
                    }, link: true),
                ],
              ),
            ),
          ),
        ),
      );
      dialog = route;
      Navigator.of(context).push(route);
      await WidgetsBinding.instance.endOfFrame;
      final output = <PlanPaper>[];
      final batch = whole && !annual;
      if (batch) {
        for (final (i, l) in m.lessons.indexed) {
          if (cancelled || !mounted) throw const CourseCancelled();
          output.addAll(lessonPages(l, course: true, manual: manual));
          status.value = ('تجهيز الموضوع ${number(i + 1)} من ${number(m.lessons.length)}', null, true);
          await Future<void>.delayed(Duration.zero);
        }
      } else {
        output.addAll(whole ? pages : [pages[selected]]);
      }
      completed = await PlanPdf.output(
        output,
        filename,
        print: print,
        batch: batch,
        onProgress: (n, total) {
          if (cancelled || !mounted) throw const CourseCancelled();
          status.value = (
            n == total
                ? print
                      ? 'جارٍ فتح نافذة الطباعة…'
                      : 'جارٍ كتابة الملف…'
                : 'الورقة ${number(n)} من ${number(total)}',
            n / total,
            n < total,
          );
        },
      );
    } on CourseCancelled {
      cancelled = true;
    } catch (_) {
      failed = true;
    } finally {
      if (picked && !completed) {
        try {
          await PlanPdf.discard();
        } on PlatformException {
          /* Provider already closed. */
        }
      }
      if (dialog != null && dialog.isActive) dialog.navigator?.removeRoute(dialog);
      busy = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => status.dispose());
    }
    if (!mounted || cancelled) return;
    if (failed) {
      await sheet(
        'تعذّر إكمال العملية',
        (_) => txt('تحقّق من مساحة التخزين وصلاحية المجلد ثم أعد المحاولة. لم تتغيّر خطتك.'),
      );
      return;
    }
    if (completed && !print) {
      if (Navigator.of(context).canPop()) pop();
      note('تم حفظ ملف PDF');
    }
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage(this.paper);
  final PlanPaper paper;
  @override
  State<_ZoomPage> createState() => _ZoomState();
}

class _ZoomState extends State<_ZoomPage> {
  final transform = TransformationController();
  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  void scale(double target, Offset pivot) {
    final factor = target.clamp(1.0, 7.0) / transform.value.getMaxScaleOnAxis();
    transform.value = Matrix4.identity()
      ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
      ..scaleByDouble(factor, factor, 1, 1)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1)
      ..multiply(transform.value);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (_, bounds) {
            return GestureDetector(
              onDoubleTapDown: (d) {
                if (transform.value.getMaxScaleOnAxis() > 1.1) {
                  transform.value = Matrix4.identity();
                } else {
                  scale(2.6, d.localPosition);
                }
              },
              child: InteractiveViewer(
                transformationController: transform,
                maxScale: 7,
                child: Center(child: PaperThumbnail(paper: widget.paper)),
              ),
            );
          },
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: () => scale(
              transform.value.getMaxScaleOnAxis() * 1.35,
              MediaQuery.sizeOf(context).center(Offset.zero),
            ),
            icon: const Icon(Icons.zoom_in, color: _white),
            tooltip: 'تكبير',
          ),
          TextButton(
            onPressed: () => transform.value = Matrix4.identity(),
            child: const Text(
              'ملاءمة الشاشة',
              style: TextStyle(color: _white, fontFamily: 'ReadexPro'),
            ),
          ),
          IconButton(
            onPressed: () => scale(
              transform.value.getMaxScaleOnAxis() / 1.35,
              MediaQuery.sizeOf(context).center(Offset.zero),
            ),
            icon: const Icon(Icons.zoom_out, color: _white),
            tooltip: 'تصغير',
          ),
        ],
      ),
    ],
  );
}
