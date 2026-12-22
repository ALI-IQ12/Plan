part of 'paper_layout.dart';

const _monthW = 68.0, _weekW = 59.0, _chapterW = 92.0;
final _matterW = a4.width - _monthW - _weekW - _chapterW;

// One row per chapter within a week. Two periods of the same topic in that
// week share a title. Dates stay in the schedule and never enter the labels.
class _AnnualRow {
  _AnnualRow(this.month, this.week, this.index, this.chapter);
  final String month, week, chapter;
  final int index;
  final Map<String, String> topics = {};
  final List<String> events = [];
  late String text;
  late double height;
  double get width => _matterW + (chapter.isEmpty ? _chapterW : 0);
}

List<_AnnualRow> _annualRows(AnnualPlan plan) {
  final rows = <_AnnualRow>[];
  var index = 0;
  void add(String month, String week, Iterable<Lesson> lessons, Iterable<String> events, int days) {
    final parts = <_AnnualRow>[];
    for (final lesson in lessons) {
      if (parts.isEmpty || parts.last.chapter != lesson.chapterName) {
        parts.add(_AnnualRow(month, week, index, lesson.chapterName));
      }
      parts.last.topics[lesson.id] = lesson.title;
    }
    if (parts.isEmpty) parts.add(_AnnualRow(month, week, index, ''));
    parts.last.events.addAll(events);
    if (parts.last.topics.isEmpty && parts.last.events.isEmpty) {
      parts.last.events.add(days > 0 ? 'أيام احتياط للتعويض' : 'خارج أيام الدوام');
    }
    rows.addAll(parts);
    index++;
  }

  for (final month in plan.months.entries) {
    for (final (i, w) in month.value.indexed) {
      add(months[month.key.month - 1], grades[i], w.items.map((e) => e.lesson), w.breaks, w.days);
    }
  }
  for (var i = 0; i < plan.pending.length; i += 6) {
    add('بانتظار التوزيع', 'معلّق', plan.pending.skip(i).take(6), [], 0);
  }
  return rows;
}

typedef _Span = ({int start, int end, String label});
Iterable<_Span> _spans(
  List<_AnnualRow> rows,
  Object Function(_AnnualRow) key,
  String Function(_AnnualRow) label,
) sync* {
  for (int i = 0; i < rows.length;) {
    int end = i + 1;
    while (end < rows.length && key(rows[end]) == key(rows[i])) {
      end++;
    }
    yield (start: i, end: end, label: label(rows[i]));
    i = end;
  }
}

Iterable<_Span> _monthsOf(List<_AnnualRow> rows) => _spans(rows, (r) => r.month, (r) => r.month);
Iterable<_Span> _chaptersOf(List<_AnnualRow> rows) => _spans(rows, (r) => r.chapter, (r) => r.chapter);
Iterable<_Span> _weeksOf(List<_AnnualRow> rows) => _spans(rows, (r) => r.index, (r) => r.week);

class _AnnualFit {
  final Map<(String, double), double> measured = {};
  final double available;
  _AnnualFit(this.available);
  List<double> heights(List<_AnnualRow> rows) {
    final sizes = [for (final r in rows) r.height];
    void ensure(Iterable<_Span> spans, double width) {
      for (final a in spans) {
        if (a.label.isEmpty) continue;
        final min = measured.putIfAbsent((
          a.label,
          width,
        ), () => _height(a.label, width - 8, size: 10, bold: true) + 4);
        double extra = min;
        for (int j = a.start; j < a.end; j++) {
          extra -= sizes[j];
        }
        if (extra > 0) {
          for (int j = a.start; j < a.end; j++) {
            sizes[j] += extra / (a.end - a.start);
          }
        }
      }
    }

    ensure(_chaptersOf(rows), _chapterW);
    ensure(_monthsOf(rows), _monthW);
    return sizes;
  }

  double total(List<_AnnualRow> rows) => heights(rows).fold(0.0, (a, b) => a + b);

  // Keep weeks together. A month boundary wins a close tie between splits.
  List<List<_AnnualRow>> paginate(List<_AnnualRow> rows) {
    if (total(rows) <= available) return [rows];
    final cuts = [for (final a in _weeksOf(rows)) a.end];
    var cost = double.infinity;
    int? cut;
    for (final i in cuts.take(cuts.length - 1)) {
      final left = total(rows.sublist(0, i));
      if (left > available) break;
      final right = total(rows.sublist(i));
      if (right > available) continue;
      final score = (left - right).abs() + (rows[i - 1].month == rows[i].month ? 140 : 0);
      if (score < cost) {
        cost = score;
        cut = i;
      }
    }
    if (cut != null) return [rows.sublist(0, cut), rows.sublist(cut)];
    final pages = <List<_AnnualRow>>[];
    var start = 0, prev = 0;
    for (final i in cuts) {
      if (prev > start && total(rows.sublist(start, i)) > available) {
        pages.add(rows.sublist(start, prev));
        start = prev;
      }
      prev = i;
    }
    pages.add(rows.sublist(start));
    return pages;
  }
}

List<PlanPaper> _annualPages(AnnualPlan plan, PaperStyle style, _PaperArea area, bool firstOnly) {
  final title = _combine([
    _annualCover(gradeName(plan.grade), style),
    if (plan.teacher.isNotEmpty)
      _grid(
        [_cell('المعلّم   /   ${plan.teacher}', a4.width, Color(style.light), bold: true)],
        line: Color(style.line),
        color: Color(style.main),
      ),
    _grid(
      [
        for (final (caption, width) in [
          ('الشهر', _monthW),
          ('الأسبوع', _weekW),
          ('الفصل', _chapterW),
          ('فقرات الخطة', _matterW),
        ])
          _cell(caption, width, Color(style.main), bold: true),
      ],
      color: Colors.white,
      line: Color(style.main),
      minimum: 25,
    ),
  ]);
  final rows = _annualRows(plan);
  final fit = _AnnualFit(area.layoutHeight - title.height - _bottom(style) - 3);
  late List<List<_AnnualRow>> pages;
  var font = 11.2;
  for (final size in [11.2, 10.7, 10.2, 9.7, 9.2]) {
    font = size;
    for (final row in rows) {
      row.text = [...row.topics.values, ...row.events].join('  •  ');
      row.height = _height(row.text, row.width - 12, size: font, bold: row.topics.isEmpty) + 4;
    }
    pages = fit.paginate(rows);
    if (pages.length < 2 ||
        (pages.length == 2 && (pages.first.last.month != pages.last.first.month || size <= 10.7)))
      break;
  }
  final result = <PlanPaper>[];
  for (final (i, parts) in pages.indexed) {
    if (firstOnly && i > 0) break;
    final areas = <String, Rect>{};
    final body = _annualBody(parts, style, font, fit, (month, top, bottom) {
      double y(double v) => (area.bounds.top + (title.height + v) * area.scale) / a4.height;
      areas[month] = Rect.fromLTRB(
        area.bounds.left / a4.width,
        y(top),
        area.bounds.right / a4.width,
        y(bottom),
      );
    });
    result.add(
      PlanPaper._(
        'الخطة السنوية',
        [title, body],
        i + 1,
        style,
        area,
        {for (final r in parts) ...r.topics.keys},
        areas,
      ),
    );
  }
  return result;
}

_Band _annualBody(
  List<_AnnualRow> rows,
  PaperStyle style,
  double font,
  _AnnualFit fit,
  void Function(String, double, double) bounds,
) {
  final heights = fit.heights(rows);
  final weeks = _weeksOf(rows).toList();
  final extra = ((fit.available - fit.total(rows)) / weeks.length).clamp(0.0, 18.0);
  for (final w in weeks) {
    for (int i = w.start; i < w.end; i++) {
      heights[i] += extra / (w.end - w.start);
    }
  }
  final y = [0.0];
  for (final v in heights) {
    y.add(y.last + v);
  }
  for (final span in _monthsOf(rows)) {
    bounds(span.label, y[span.start], y[span.end]);
  }
  Color shade(int i) => rows[i].index.isEven ? Colors.white : Color(style.light);
  return _Band(y.last, (canvas, top) {
    void cell(
      int start,
      int end,
      double x,
      double width,
      Color bg,
      String label,
      Color fg, {
      bool bold = true,
      bool topic = false,
    }) {
      final box = Rect.fromLTWH(x, top + y[start], width, y[end] - y[start]);
      _fill(canvas, box, bg);
      canvas.drawRect(
        box,
        Paint()
          ..color = Color(style.line)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .55,
      );
      final padding = topic ? 6.0 : 4.0;
      final textWidth = width - padding * 2;
      final painter = _text(label, topic ? font : 10, bold, fg, topic ? TextAlign.right : TextAlign.center)
        ..layout(minWidth: textWidth, maxWidth: textWidth);
      painter.paint(canvas, Offset(x + padding, box.center.dy - painter.height / 2));
      painter.dispose();
    }

    for (final (i, r) in rows.indexed) {
      cell(
        i,
        i + 1,
        0,
        r.width,
        shade(i),
        r.text,
        r.topics.isEmpty ? Color(style.main) : _ink,
        bold: r.topics.isEmpty,
        topic: true,
      );
    }
    for (final w in weeks) {
      cell(
        w.start,
        w.end,
        _matterW + _chapterW,
        _weekW,
        shade(w.start),
        w.label,
        Color(style.deep),
        bold: false,
      );
    }
    for (final a in _monthsOf(rows)) {
      cell(a.start, a.end, a4.width - _monthW, _monthW, Color(style.fill), a.label, Color(style.deep));
    }
    for (final a in _chaptersOf(rows)) {
      if (a.label.isNotEmpty)
        cell(a.start, a.end, _matterW, _chapterW, Colors.white, a.label, Color(style.main));
    }
  });
}
