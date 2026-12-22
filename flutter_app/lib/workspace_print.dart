part of 'workspace.dart';

extension _Output on _WorkspaceState {
  List<PlanPaper> lessonPages(Lesson l, {bool course = false, bool manual = false, PaperStyle? trial}) {
    final day = m.sheet(l, course: course);
    return PaperLayout.daily(
      day,
      paper: trial,
      formats: readMap(readMap(m.edits[l.id])['fmt']),
      dateFields: !course || manual,
      edited: m.edits.containsKey(l.id)
          ? [
              for (final part in m.parts(day))
                if (!part.hidden) (id: part.id, session: part.session, item: part.item),
            ]
          : null,
    );
  }

  List<PlanPaper> yearPages({PaperStyle? trial}) {
    final teacher = [m.db['teacher'], m.db['school']].where((s) => s != '').join('     ');
    final style = trial ?? m.paper(true);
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
        gradient: print ? null : LinearGradient(colors: [primary, Color.lerp(primary, high, .3)!]),
      ),
      child: tap(
        SizedBox(
          height: 45,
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
                  child: Center(child: fit(label, size: 13, weight: 7, color: fg)),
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

  Widget designButton(bool annual) {
    final design = m.paper(annual);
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
              child: Image.asset(design.thumbnail(!annual), width: 32, height: 45, fit: BoxFit.cover),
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
      () => designs(annual),
      key: Key(annual ? 'annual-design' : 'daily-design'),
      hint: 'تغيير تصميم الورقة، التصميم الحالي ${design.name}',
      fill: soft,
      border: accent.withValues(alpha: .18),
      radius: 14,
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  await designs(annual, courseTopic: course ? m.lessons[index] : null, manual: manual);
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
  const _ZoomPage(this.paper, {super.key, required this.label, this.previous, this.next});
  final String label;
  final VoidCallback? previous, next;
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

  Offset? down;
  bool multi = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    final live = widget.label.isNotEmpty;
    return LayoutBuilder(
      builder: (context, b) {
        final center = Offset(b.maxWidth * .5, b.maxHeight * .5);
        void resize(double step) {
          final zoom = transform.value.getMaxScaleOnAxis() + step;
          if (zoom <= 1) {
            transform.value = Matrix4.identity();
          } else {
            scale(zoom.clamp(1, 4), center);
          }
        }

        Widget control(IconData symbol, String label, VoidCallback? action) => IconButton(
          tooltip: label,
          onPressed: action,
          icon: Icon(symbol, size: 20),
          color: theme.primary,
          style: IconButton.styleFrom(
            backgroundColor: theme.primaryContainer,
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            minimumSize: const Size(35, 40),
          ),
        );
        return Column(
          children: [
            Expanded(
              child: Listener(
                onPointerDown: (e) {
                  if (down != null) multi = true;
                  down = e.localPosition;
                },
                onPointerCancel: (_) {
                  down = null;
                  multi = false;
                },
                onPointerUp: (e) {
                  final start = down;
                  down = null;
                  if (start == null || multi || transform.value.getMaxScaleOnAxis() > 1.01) {
                    multi = false;
                    return;
                  }
                  final delta = e.localPosition - start;
                  if (delta.dx.abs() > 50 && delta.dx.abs() > delta.dy.abs() * 1.6)
                    (delta.dx > 0 ? widget.next : widget.previous)?.call();
                },
                child: GestureDetector(
                  onDoubleTapDown: (d) {
                    if (transform.value.getMaxScaleOnAxis() > 1.1) {
                      transform.value = Matrix4.identity();
                    } else {
                      scale(2.25, d.localPosition);
                    }
                  },
                  child: InteractiveViewer(
                    transformationController: transform,
                    maxScale: 4,
                    child: Center(child: PaperThumbnail(paper: widget.paper)),
                  ),
                ),
              ),
            ),
            Container(
              color: theme.surface,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (live) ...[
                    control(Icons.chevron_right, 'السابق', widget.previous),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          child: Text(
                            widget.label,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    control(Icons.chevron_left, 'التالي', widget.next),
                    SizedBox(height: 26, child: VerticalDivider(width: b.maxWidth < 360 ? 10 : 24)),
                  ],
                  control(Icons.remove, 'تصغير', () => resize(-.5)),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () => transform.value = Matrix4.identity(),
                    child: ValueListenableBuilder<Matrix4>(
                      valueListenable: transform,
                      builder: (_, v, child) => Text(
                        live ? '${number((v.getMaxScaleOnAxis() * 100).round())}٪' : 'ملاءمة الشاشة',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  control(Icons.add, 'تكبير', () => resize(.5)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
