part of 'workspace.dart';

const _categories = {
  'رسمية':
      'diwan jade river portico atlas palace sapphireInk burgundy-frame burgundy-arch burgundy-crest burgundy-formal',
  'عصرية':
      'velvet silk sunset terrace spectrum nocturne tide orbits peaks flights compass aurora burgundy-facets burgundy-diagonal burgundy-wave',
  'زخرفية':
      'orchid filigree pomegranate jasmine arabesque olive fan dunes peacock sakura mosaic lotus burgundy-diamond',
  'بسيطة': 'burgundy-rail burgundy-bands sapphire emerald lilac petrol amber coral',
};

extension _Reader on _WorkspaceState {
  Widget swipe(ValueChanged<int> move, Widget child) {
    double x = 0;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => x = 0,
      onHorizontalDragUpdate: (d) => x += d.delta.dx,
      onHorizontalDragEnd: (d) {
        if (x.abs() > 45 || d.velocity.pixelsPerSecond.dx.abs() > 400) move(x > 0 ? 1 : -1);
      },
      child: child,
    );
  }

  void revealPaper() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = paperKey.currentContext;
      if (mounted && ctx != null) Scrollable.ensureVisible(ctx, alignment: 0);
    });
  }

  void focusSwitch(bool on) {
    if (on) priorOffset = scroll.offset;
    update(() {
      focusing = on;
      editing = manage = false;
      compact.value = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients)
        scroll.jumpTo(on ? 0 : priorOffset.clamp(0, scroll.position.maxScrollExtent));
    });
  }

  void editMode(bool open) {
    resetSearch();
    update(() {
      focusing = manage = false;
      editing = open;
      selectedWeek = null;
      onSheet = open && page == 1 && selectedMonth == null;
    });
    revealPaper();
  }

  Widget focusPage() => ColoredBox(
    color: panel,
    child: list([
      Padding(
        padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  txt('${gradeName(m.grade)} · الرياضيات', color: muted, size: 12),
                  txt(page == 1 ? 'الخطة السنوية' : m.lesson.title, weight: 7, size: 17),
                ],
              ),
            ),
            icon(Icons.close, 'إنهاء وضع التركيز', () => focusSwitch(false), border: edge),
          ],
        ),
      ),
      ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(
            0,
            MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical - 143,
          ),
        ),
        child: Center(child: paperPanel(page == 1)),
      ),
    ]),
  );
  Widget focusTools() => ColoredBox(
    color: panel,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Expanded(
              flex: 13,
              child: btn('تعديل الخطة', () => editMode(true), symbol: _edit, pad: 5, solid: true),
            ),
            for (final print in [false, true]) ...[
              _space,
              Expanded(
                flex: 10,
                child: btn(
                  print ? 'طباعة' : 'حفظ',
                  () => chooseOutput(page == 1, print, index: page == 1 ? yearIndex : dayIndex),
                  symbol: print ? _print : Icons.download_outlined,
                  pad: 5,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  void selectTopic(int n, {bool previous = false}) {
    if (n < 0 || n >= m.lessons.length) return;
    change(() {
      m.plan['lesson'] = m.lessons[n].id;
      m.session = 1;
      dayIndex = previous ? lessonPages(m.lesson).length - 1 : 0;
      selectLessonDate();
    });
    if (focusing) scroll.jumpTo(0);
  }

  Future<void> jumpLesson() async {
    int? target;
    var invalid = false;
    final idx = m.lessons.indexOf(m.lesson);
    void go(int n) {
      pop();
      selectTopic(n);
      revealPaper();
    }

    await sheet(
      'الانتقال إلى موضوع',
      (refresh) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: list([
              txt('رقم الموضوع من ١ إلى ${number(m.lessons.length)}', weight: 5),
              TextField(
                key: const Key('topic-number'),
                keyboardType: TextInputType.number,
                maxLength: 3,
                decoration: InputDecoration(hintText: number(idx + 1), counterText: ''),
                onSubmitted: (_) {
                  if (target != null) go(target!);
                },
                onChanged: (v) {
                  final n = int.tryParse(normalize(v)) ?? 0;
                  invalid = v.isNotEmpty && (n < 1 || n > m.lessons.length);
                  target = n >= 1 && n <= m.lessons.length ? n - 1 : null;
                  refresh();
                },
              ),
              if (invalid) txt('رقم الموضوع خارج النطاق', color: accent),
              if (target != null) txt(m.lessons[target!].title, color: accent, weight: 7),
            ]),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: m.lessons.length,
              itemBuilder: (_, i) {
                final l = m.lessons[i];
                return tap(
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: soft,
                        child: fit(number(i + 1), color: accent),
                      ),
                      _space,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            txt(l.title, weight: 5),
                            txt(l.chapterName, size: 11, color: muted),
                          ],
                        ),
                      ),
                      Icon(
                        taught(l) == l.sessions.length ? Icons.check : Icons.chevron_left,
                        textDirection: TextDirection.ltr,
                        color: accent,
                        size: 17,
                      ),
                    ],
                  ),
                  () => go(i),
                  fill: i == idx ? soft : null,
                  pad: const EdgeInsets.all(10),
                );
              },
            ),
          ),
        ],
      ),
      scrollable: false,
      footer: (_) => actions('انتقال', target == null ? null : () => go(target!)),
    );
  }

  Future<void> jumpYear(List<PlanPaper> pages) => sheet(
    'الانتقال إلى صفحة',
    (_) => list([
      for (final (i, p) in pages.indexed)
        btn('الصفحة ${number(i + 1)} · ${p.monthAreas.keys.join("، ")}', () {
          pop();
          update(() {
            selectedMonth = null;
            yearIndex = i;
          });
        }, solid: i == yearIndex),
    ]),
  );
  void movePaper(int n, bool annual, List<PlanPaper> pages) {
    final next = (annual ? yearIndex : dayIndex).clamp(0, pages.length - 1) + n;
    if (next >= 0 && next < pages.length) {
      update(() {
        if (annual) {
          yearIndex = next;
          selectedMonth = null;
        } else {
          dayIndex = next;
        }
      });
    } else if (!annual) {
      selectTopic(m.lessons.indexOf(m.lesson) + n, previous: n < 0);
    }
  }

  Widget paperHeading(bool annual) => Row(
    children: [
      if (width >= 380) ...[
        Icon(editing ? Icons.edit_note_outlined : Icons.description_outlined, size: 17, color: accent),
        const SizedBox(width: 5),
      ],
      Expanded(
        child: fit(
          '${editing ? 'محرّر' : 'ورقة'} الخطة ${annual ? 'السنوية' : 'اليومية'}',
          size: width <= 560 ? 14 : 17,
          weight: 7,
        ),
      ),
      if (!editing) ...[
        if (width < 460)
          icon(Icons.center_focus_strong_outlined, 'وضع التركيز', () => focusSwitch(true), fill: soft)
        else
          btn(
            'تركيز',
            () => focusSwitch(true),
            symbol: Icons.center_focus_strong_outlined,
            fill: soft,
            color: accent,
            h: 40,
            pad: 8,
          ),
        const SizedBox(width: 5),
      ],
      btn(
        editing ? 'العودة للورقة' : 'تعديل الخطة',
        () => editMode(!editing),
        symbol: editing ? Icons.visibility_outlined : _edit,
        solid: true,
        size: small ? 11 : 12,
        h: 40,
        pad: small ? 6 : 10,
      ),
    ],
  );
  Widget paperPanel(bool annual) {
    if (editing) {
      return Stack(
        key: paperKey,
        children: [
          annual ? annualEditor() : editor(),
          Positioned.fill(
            child: Flow(
              delegate: _PinnedHeading(scroll, paperKey),
              children: [
                Container(
                  height: 62,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: panel,
                    border: Border(bottom: BorderSide(color: edge)),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: paperHeading(annual),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final pages = annual ? yearPages() : lessonPages(m.lesson);
    final i = (annual ? yearIndex : dayIndex).clamp(0, pages.length - 1), topic = m.lessons.indexOf(m.lesson);
    final p = pages[i];
    final rect = annual && selectedMonth != null ? p.monthAreas[months[selectedMonth!.month - 1]] : null;
    void move(int n) => movePaper(n, annual, pages);
    final caption = annual
        ? 'الصفحة ${number(i + 1)} من ${number(pages.length)}'
        : 'الموضوع ${number(topic + 1)} من ${number(m.lessons.length)}';
    final span = annual ? p.monthAreas.keys.toList() : <String>[];
    final label = annual
        ? (span.isEmpty ? 'بانتظار التوزيع' : '${span.first} – ${span.last}')
        : pages.length == 1
        ? 'الفصل ${[...grades, 'السابع', 'الثامن', 'التاسع', 'العاشر', 'الحادي عشر', 'الثاني عشر'].elementAtOrNull(m.lesson.chapter - 1) ?? number(m.lesson.chapter)}'
        : 'صفحة ${number(i + 1)} من ${number(pages.length)}';
    return KeyedSubtree(
      key: paperKey,
      child: card([
        if (!focusing) ...[
          Padding(padding: const EdgeInsets.fromLTRB(5, 4, 5, 4), child: paperHeading(annual)),
          Divider(color: edge, height: 12),
          if (annual) ...[monthStrip(), Divider(color: edge, height: 13)],
        ],
        swipe(
          move,
          tap(
            Stack(
              children: [
                RepaintBoundary(child: PaperThumbnail(paper: p)),
                if (rect != null)
                  Positioned.fill(
                    child: IgnorePointer(child: CustomPaint(painter: _Highlight(rect))),
                  ),
              ],
            ),
            () => zoom(p, live: true),
            key: Key('inline-${annual ? 1 : 0}'),
            hint: 'تكبير ورقة الخطة',
            border: edge,
            radius: 4,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            icon(
              Icons.chevron_right,
              'السابق',
              i > 0 || (!annual && topic > 0) ? () => move(-1) : null,
              border: edge,
            ),
            Expanded(
              child: tap(
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Column(
                        children: [
                          fit(caption, weight: 7, size: 12),
                          fit(label, size: 10.5, color: muted),
                        ],
                      ),
                    ),
                    Icon(_down, color: accent, size: 15),
                  ],
                ),
                annual ? () => jumpYear(pages) : jumpLesson,
              ),
            ),
            icon(
              Icons.chevron_left,
              'التالي',
              i + 1 < pages.length || (!annual && topic + 1 < m.lessons.length) ? () => move(1) : null,
              border: edge,
            ),
            _space,
            icon(Icons.fullscreen, 'تكبير الورقة', () => zoom(p, live: true), fill: soft),
          ],
        ),
        if (!focusing) ...[const SizedBox(height: 10), designButton(annual)],
      ], padding: width <= 560 ? 6 : 10),
    );
  }

  Future<void> designs(bool annual, {Lesson? courseTopic, bool manual = false}) async {
    String category = 'الكل';
    final cats = ['الكل', 'المفضلة', 'الأخيرة', ..._categories.keys];
    await sheet(
      'تصميم الورقة',
      (refresh) {
        final favorites = List<String>.from(prefs['favorites'] ?? []),
            recent = List<String>.from(prefs['recent'] ?? []);
        final ids = _categories[category]?.split(' ');
        final styles = category == 'الأخيرة'
            ? [for (final id in recent) ...paperStyles.where((s) => s.id == id)]
            : paperStyles
                  .where(
                    (s) => category == 'المفضلة' ? favorites.contains(s.id) : ids?.contains(s.id) ?? true,
                  )
                  .toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final cat in cats) ...[
                      btn(
                        cat,
                        () {
                          category = cat;
                          refresh();
                        },
                        symbol: cat == 'المفضلة'
                            ? Icons.favorite_border
                            : cat == 'الأخيرة'
                            ? Icons.schedule
                            : null,
                        solid: category == cat,
                        size: 12,
                        h: 37,
                        pad: 12,
                      ),
                      _space,
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: txt(
                  '${annual ? 'السنوية' : 'اليومية'} · ${number(styles.length)} من ${number(paperStyles.length)} تصميمًا',
                  color: muted,
                  size: 12,
                ),
              ),
              if (styles.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: txt('لا توجد تصاميم هنا بعد', align: TextAlign.center, color: muted),
                )
              else
                Flexible(
                  child: GridView.builder(
                    key: ValueKey(category),
                    shrinkWrap: true,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: width <= 560
                          ? 2
                          : width <= 680
                          ? 3
                          : 4,
                      crossAxisSpacing: 11,
                      mainAxisSpacing: 11,
                      childAspectRatio: .61,
                    ),
                    itemCount: styles.length,
                    itemBuilder: (_, i) {
                      final design = styles[i],
                          on = m.paper(annual) == design,
                          fav = favorites.contains(design.id);
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: tap(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.asset(
                                        design.thumbnail(!annual),
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.high,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Center(
                                    child: fit(design.name, size: 12, weight: 7, color: on ? accent : ink),
                                  ),
                                ],
                              ),
                              () => tryDesign(annual, design, courseTopic, manual),
                              fill: on ? soft : bg,
                              border: on ? accent : edge,
                              pad: const EdgeInsets.all(7),
                              radius: 15,
                            ),
                          ),
                          Positioned(
                            left: 12,
                            top: 12,
                            child: icon(
                              fav ? Icons.favorite : Icons.favorite_border,
                              fav ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
                              () {
                                if (!favorites.remove(design.id)) favorites.add(design.id);
                                change(() => prefs['favorites'] = favorites);
                                refresh();
                              },
                              size: 36,
                              fill: panel,
                              color: fav ? const Color(0xffd53c5b) : ink,
                            ),
                          ),
                          if (on)
                            Positioned(
                              right: 12,
                              top: 12,
                              child: IgnorePointer(
                                child: CircleAvatar(
                                  radius: 13,
                                  backgroundColor: primary,
                                  child: const Icon(Icons.check, color: _white, size: 16),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
      scrollable: false,
      footer: (_) => SizedBox(
        width: double.infinity,
        child: btn('العودة إلى المعاينة', pop, symbol: Icons.visibility_outlined),
      ),
    );
  }

  Future<void> tryDesign(bool annual, PaperStyle design, Lesson? courseTopic, bool manual) async {
    final pages = annual
        ? yearPages(trial: design)
        : lessonPages(courseTopic ?? m.lesson, trial: design, course: courseTopic != null, manual: manual);
    var applied = false;
    await sheet(
      design.name,
      (_) => list([
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            btn('التصاميم', pop, link: true, symbol: Icons.chevron_right, h: 36),
            btn('تكبير', () => zoom(pages.first), link: true, symbol: Icons.search, h: 36),
          ],
        ),
        for (final p in pages) tap(PaperThumbnail(paper: p), () => zoom(p), hint: 'تكبير الصفحة ${p.page}'),
      ], gap: 6),
      footer: (_) => duo(
        btn(
          'اعتماد التصميم',
          () {
            final recent = List<String>.from(prefs['recent'] ?? [])..remove(design.id);
            change(() {
              prefs['recent'] = [design.id, ...recent.take(11)];
              m.db[annual ? 'annualPaper' : 'dailyPaper'] = design.id;
            });
            applied = true;
            pop();
          },
          solid: true,
          symbol: Icons.check,
          pad: 6,
        ),
        btn('رجوع', pop),
      ),
    );
    if (applied && mounted) pop();
  }

  Future<void> zoom(PlanPaper paper, {bool live = false}) async {
    final annual = page == 1;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (c) => StatefulBuilder(
          builder: (c, refresh) {
            final pages = !live
                ? [paper]
                : annual
                ? yearPages()
                : lessonPages(m.lesson);
            final i = live ? (annual ? yearIndex : dayIndex).clamp(0, pages.length - 1) : 0;
            final n = m.lessons.indexOf(m.lesson);
            void go(int delta) {
              movePaper(delta, annual, pages);
              refresh(() {});
            }

            return Theme(
              data: uiTheme,
              child: Scaffold(
                backgroundColor: bg,
                appBar: AppBar(
                  backgroundColor: panel,
                  foregroundColor: ink,
                  title: fit(
                    !live
                        ? 'معاينة الورقة'
                        : annual
                        ? 'الخطة السنوية'
                        : m.lesson.title,
                    size: 16,
                    weight: 7,
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(c),
                      tooltip: 'إغلاق',
                    ),
                  ],
                  automaticallyImplyLeading: false,
                ),
                body: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 830),
                      child: _ZoomPage(
                        pages[i],
                        key: ValueKey((n, i)),
                        label: !live
                            ? ''
                            : annual || pages.length > 1
                            ? 'الصفحة ${number(i + 1)} / ${number(pages.length)}'
                            : 'الموضوع ${number(n + 1)} / ${number(m.lessons.length)}',
                        previous: live && (i > 0 || (!annual && n > 0)) ? () => go(-1) : null,
                        next: live && (i + 1 < pages.length || (!annual && n + 1 < m.lessons.length))
                            ? () => go(1)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Highlight extends CustomPainter {
  const _Highlight(this.rect);
  final Rect rect;
  @override
  void paint(Canvas c, Size size) {
    final r = Rect.fromLTRB(
      rect.left * size.width,
      rect.top * size.height,
      rect.right * size.width,
      rect.bottom * size.height,
    );
    c.drawRect(r, Paint()..color = const Color(0x1cf7ce45));
    c.drawRect(
      r,
      Paint()
        ..color = const Color(0xb8e8ac33)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_Highlight old) => old.rect != rect;
}

// Calculate the heading transform after layout, when the editor height and viewport
// are final. Flow applies the same transform to pointer events and accessibility.
class _PinnedHeading extends FlowDelegate {
  _PinnedHeading(this.controller, this.key) : super(repaint: controller);
  final ScrollController controller;
  final GlobalKey key;
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth, height: 62);
  @override
  void paintChildren(FlowPaintingContext context) {
    final box = key.currentContext?.findRenderObject();
    double offset = 0;
    if (box is RenderBox && box.attached && box.hasSize) {
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport != null) {
        final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
        offset = (-top).clamp(0, math.max(0, context.size.height - 62));
      }
    }
    context.paintChild(0, transform: Matrix4.translationValues(0, offset, 0));
  }

  @override
  bool shouldRepaint(_PinnedHeading old) => old.key != key || old.controller != controller;
}
