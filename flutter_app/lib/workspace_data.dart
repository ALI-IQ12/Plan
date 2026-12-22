import 'dart:convert';
import 'package:flutter/services.dart';
import 'daily_sheet.dart';
import 'native_engine.dart';
import 'plans.dart';

typedef Json = Map<String, dynamic>;
Json clone(Json data) => jsonDecode(jsonEncode(data)) as Json;
DateTime get iraqToday => readDate(dateKey(DateTime.now().toUtc().add(const Duration(hours: 3))))!;
DateTime shift(DateTime d, int days) => d.add(Duration(days: days));
String sessionLabel(int n) => n == 1 ? 'الحصة الأولى' : 'الحصة الثانية';
const eventNames = {
  'official': 'عطلة رسمية',
  'local': 'عطلة محلية',
  'midterm': 'امتحانات نصف السنة',
  'final': 'امتحانات نهاية السنة',
  'exam': 'امتحانات أخرى',
  'recess': 'إجازة',
};
const provinces = [
  'بغداد',
  'الأنبار',
  'البصرة',
  'بابل',
  'دهوك',
  'أربيل',
  'السليمانية',
  'ديالى',
  'ذي قار',
  'كربلاء',
  'كركوك',
  'المثنى',
  'ميسان',
  'النجف',
  'نينوى',
  'القادسية',
  'صلاح الدين',
  'واسط',
  'حلبجة',
];
const fixedHolidays = {
  '01-01': 'رأس السنة الميلادية',
  '01-06': 'عيد الجيش العراقي',
  '03-21': 'عيد نوروز',
  '05-01': 'عيد العمال',
  '07-14': 'ذكرى ثورة ١٤ تموز',
  '10-03': 'اليوم الوطني العراقي',
  '12-10': 'يوم النصر',
  '12-25': 'عيد الميلاد المجيد',
};
List<Json> holidays(DateTime start, DateTime end) {
  final result = <Json>[];
  for (var d = start; !d.isAfter(end) && d.difference(start).inDays < 372; d = shift(d, 1)) {
    final key = dateKey(d), label = fixedHolidays[key.substring(5)];
    if (label != null)
      result.add({'id': 'h$key', 'start': key, 'end': key, 'type': 'official', 'name': label});
  }
  return result;
}

String normalize(String s) => s
    .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) => (m[0]!.codeUnitAt(0) & 15).toString())
    .replaceAll(RegExp(r'[\u064b-\u065f\u0670ـ]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .trim();
bool matchesLesson(Lesson l, String query) {
  final q = normalize(query);
  if (q.isEmpty) return true;
  final match = RegExp(r'^(?:ص(?:فحه)?\s*\.?\s*)?(\d+)$').firstMatch(q);
  if (match != null) {
    final n = int.tryParse(match[1]!) ?? 0;
    return l.book > 0 && n >= l.book && n <= (l.id == '6.1.3' ? 16 : l.book);
  }
  final text = normalize('${l.title} ${l.chapterName}');
  return q.split(RegExp(r'\s+')).every(text.contains);
}

class Period {
  Period(this.lesson, this.session, this.date, this.taught);
  final Lesson lesson;
  final int session;
  final DateTime? date;
  final bool taught;
  String get key => '${lesson.id}-$session';
  String get label => lesson.singleSession ? 'حصة واحدة' : sessionLabel(session);
  bool late(DateTime day) => !taught && date != null && date!.isBefore(day);
}

class Schedule {
  Schedule(this.config, List<Lesson> lessons, Json done) {
    if (end.isBefore(start) || end.difference(start).inDays > 370 || weekdaysOn.isEmpty) {
      throw const FormatException('راجع تاريخَي الدوام واختر أيام تدريس ضمن عام واحد.');
    }
    final events = (config['events'] as List)
        .whereType<Json>()
        .where((e) => e['province'] == null || e['province'] == '' || e['province'] == config['province'])
        .toList();
    for (final event in events) {
      final range = SchoolBreak.fromJson(event);
      final from = range.start, to = range.end;
      if (from == null || to == null || to.isBefore(start) || shift(from, -7).isAfter(end)) continue;
      final kind = range.examKind;
      if (kind != null) {
        if (!exams.containsKey(kind) || from.isBefore(readDate(exams[kind]!['start'])!)) exams[kind] = event;
        if (kind == 'final' && (finalEnd == null || to.isAfter(finalEnd!))) finalEnd = to;
      }
      for (var d = from.isBefore(start) ? start : from; !d.isAfter(to) && !d.isAfter(end); d = shift(d, 1)) {
        (blocked[d] ??= []).add(event);
      }
    }
    for (var d = start; !d.isAfter(last); d = shift(d, 1)) {
      if (!weekdaysOn.contains(d.weekday % 7) || blocked.containsKey(d)) continue;
      bool excluded = false;
      for (final e in exams.entries) {
        final diff = readDate(e.value['start'])!.difference(d).inDays;
        if (diff > 0 && diff <= 7) {
          blocked[d] = [
            {
              ...e.value,
              'name': e.key == 'final' ? 'مراجعة نهاية السنة' : 'مراجعة نصف السنة',
              'type': 'review',
            },
          ];
          (reviews[e.key] ??= []).add(d);
          excluded = true;
          break;
        }
        if (e.key == 'final' && diff <= 0) excluded = true;
      }
      if (!excluded) days.add(d);
    }
    final limits = readMap(config['limits']);
    final pinned = (config['pinned'] as List? ?? []).whereType<String>().toSet();
    final pairs = <String>{};
    final candidates = <String>[];
    final count = lessons.fold(0, (n, l) => n + l.sessions.length);
    for (final l in lessons.where((l) => !l.singleSession)) {
      final id = l.id, first = done['$id-1'], second = done['$id-2'];
      if (first != null || second != null) {
        if (first == second ||
            (pinned.contains(id) && (first == null || second == null) && limits['$id-2'] == null)) {
          pairs.add(id);
        }
      } else if (limits['$id-2'] == null) {
        candidates.add(id);
      }
    }
    // Preserve accepted double periods when the teacher marks one complete.
    if (config['pair'] == true) {
      final need = (count - days.length - pairs.length).clamp(0, candidates.length);
      final reused = candidates.where(pinned.contains).take(need).toList();
      pairs.addAll(reused);
      candidates.removeWhere(pairs.contains);
      final remaining = need - reused.length;
      for (var i = 0; i < remaining; i++) {
        pairs.add(candidates[((i + .5) * candidates.length / remaining).floor()]);
      }
    }
    final groups = <List<({Lesson lesson, int session, String key})>>[];
    for (final l in lessons) {
      for (final n in l.sessions) {
        if (n == 1 || !pairs.contains(l.id)) groups.add([]);
        groups.last.add((lesson: l, session: n, key: '${l.id}-$n'));
      }
    }
    final slots = NativeEngine.allocate(
      days.map(dateKey).toList(),
      [for (final group in groups) group.map((r) => done[r.key]).whereType<String>().firstOrNull ?? ''],
      [
        for (final group in groups)
          group
              .map((r) => limits[r.key])
              .whereType<String>()
              .fold<String>('', (a, b) => a.compareTo(b) > 0 ? a : b),
      ],
      sequential: config['scope'] == 'day',
    );
    for (final (i, group) in groups.indexed) {
      final d = slots[i] < 0 ? null : days[slots[i]];
      for (final item in group) {
        final row = Period(item.lesson, item.session, d, done[item.key] != null);
        rows.add(row);
        byKey[row.key] = row;
        if (d != null) {
          byDay.putIfAbsent(d, () => row);
          (onDay[d] ??= []).add(row);
          if (group.length == 2) paired.add(item.lesson.id);
        } else {
          missing++;
        }
        if (row.taught && (d == null || dateKey(d) != done[row.key])) conflicts.add(row);
      }
    }
  }
  final paired = <String>{};
  final onDay = <DateTime, List<Period>>{};
  final Json config;
  late final DateTime start = readDate(config['start'])!, end = readDate(config['end'])!;
  late final Set<int> weekdaysOn = (config['days'] as List).cast<int>().toSet();
  DateTime? finalEnd;
  DateTime get last => finalEnd != null && finalEnd!.isBefore(end) ? finalEnd! : end;
  final days = <DateTime>[], rows = <Period>[], conflicts = <Period>[];
  final byDay = <DateTime, Period>{},
      byKey = <String, Period>{},
      blocked = <DateTime, List<Json>>{},
      exams = <String, Json>{},
      reviews = <String, List<DateTime>>{};
  int missing = 0;
  Period? focus(DateTime ref) =>
      byDay[ref] ??
      rows.where((r) => !r.taught && r.date != null && r.date!.isAfter(ref)).firstOrNull ??
      rows.where((r) => !r.taught && r.date != null).firstOrNull;
  AnnualPlan annual(int grade, String teacher) {
    final monthsMap = <DateTime, List<PlanWeek>>{};
    for (var d = start; !d.isAfter(last); d = shift(d, 1)) {
      final weeks = monthsMap.putIfAbsent(DateTime.utc(d.year, d.month), () => []);
      if (weeks.isEmpty || d.weekday == 7) weeks.add(PlanWeek(d));
      final w = weeks.last;
      w.last = d;
      if (!weekdaysOn.contains(d.weekday % 7)) continue;
      if (days.contains(d)) w.days++;
      for (final e in blocked[d] ?? <Json>[]) {
        w.breaks.add(e['name']);
      }
      for (final r in onDay[d] ?? <Period>[]) {
        w.items.add((date: d, lesson: r.lesson));
        w.sessions[d] = '${r.label}  /  ';
      }
    }
    return AnnualPlan(
      grade,
      start,
      last,
      monthsMap,
      days.length,
      rows.map((r) => r.lesson.id).toSet().length,
      config['sample'] == true,
      teacher: teacher,
      pending: rows.where((r) => r.date == null).map((r) => r.lesson).toSet().toList(),
    );
  }
}

const sectionIds = [
  'goal',
  'idea',
  'materials',
  'words',
  'warm',
  'ex1',
  'ex2',
  'learn',
  'example',
  'check',
  'talk',
  'reteach',
  'home',
  'review',
  'recover',
  'solve',
  'think',
  'assess',
  'extend',
];
typedef Part = ({String id, int session, Entry item, bool hidden, bool custom});

class WorkspaceData {
  final Catalog catalog;
  final Json db, legacy;
  late Json plan;
  late Schedule schedule;
  bool annualScope = false;
  String get scope => annualScope ? 'annual' : 'day';
  String get scopeName => annualScope ? 'السنوية' : 'اليومية';
  String get _gradeKey => annualScope ? 'annualGrade' : 'grade';
  String get _plansKey => annualScope ? 'annualPlans' : 'plans';
  int get grade => db[_gradeKey];
  late List<Lesson> lessons;
  void activate(bool annual) {
    if (annual == annualScope) return;
    annualScope = annual;
    changeGrade(grade);
  }

  Lesson get lesson => catalog.byId[plan['lesson']] ?? lessons.first;
  int get session => lesson.singleSession ? 1 : plan['session'] ?? 1;
  set session(int n) => plan['session'] = n;
  Json get config => plan['config'];
  Json get done => plan['done'];
  Json get edits => plan['edits'];
  List get bookmarks => plan['bookmarks'];
  DateTime get today => readDate(plan['ref']) ?? iraqToday;
  PaperStyle paper(bool year) => paperStyles.firstWhere(
    (s) => s.id == db[year ? 'annualPaper' : 'dailyPaper'],
    orElse: () => paperStyles[year ? 2 : 1],
  );
  Period slot(Lesson l, int i) => schedule.byKey['${l.id}-$i']!;
  WorkspaceData(this.catalog, this.db, [this.legacy = const {}]) {
    final daily = readMap(legacy['daily']), annual = readMap(legacy['annual']);
    db['grade'] ??= catalog.byId[daily['id']]?.grade ?? 6;
    db['plans'] ??= <String, dynamic>{};
    db['annualGrade'] ??= db['grade'];
    // Snapshot the old shared schedule only once, before either scope is edited.
    db['annualPlans'] ??= clone(readMap(db['plans']));
    db['dailyPaper'] ??= daily['paperStyle'] ?? 'jade';
    db['annualPaper'] ??= annual['paperStyle'] ?? 'river';
    db['teacher'] ??= daily['teacher'] ?? '';
    db['school'] ??= '';
    db['group'] ??= daily['group'] ?? '';
    db['dark'] ??= legacy['dark'] ?? false;
    changeGrade(grade);
  }
  static Future<WorkspaceData> load() async {
    final catalog = await Catalog.load();
    Future<Json> read(String name) async {
      try {
        final data = await PlanStore.channel.invokeMethod<String>(name);
        return data == null ? <String, dynamic>{} : jsonDecode(data) as Json;
      } on MissingPluginException {
        return {};
      }
    }

    return WorkspaceData(catalog, await read('readWorkspace'), await read('read'));
  }

  Json newPlan() {
    final year = iraqToday.year - (iraqToday.month < 8 ? 1 : 0);
    final annual = AnnualSettings(readMap(legacy['annual']));
    final imported =
        annualScope &&
        annual.grade == grade &&
        annual.start != null &&
        annual.end != null &&
        !annual.end!.isBefore(annual.start!) &&
        annual.end!.difference(annual.start!).inDays <= 370 &&
        annual.days.isNotEmpty;
    final september = DateTime.utc(year, 9, 27);
    final start = imported ? annual.start! : shift(september, 7 - september.weekday);
    final end = imported ? annual.end! : DateTime.utc(year + 1, 6, 30);
    final prior = readMap(legacy['daily'])['id'];
    final events = imported
        ? [
            for (final (i, b) in annual.breaks.indexed)
              if (b.start != null && b.end != null) {...b.toJson(), 'id': 'import$i', 'name': b.label},
          ]
        : holidays(start, end);
    return {
      'lesson': lessons.any((l) => l.id == prior) ? prior : lessons.first.id,
      'done': <String, dynamic>{},
      'edits': <String, dynamic>{},
      'config': <String, dynamic>{
        'start': dateKey(start),
        'end': dateKey(end),
        'days': imported ? annual.days.toList() : [0, 1, 2, 3, 4],
        'events': events,
        'limits': <String, dynamic>{},
        'sample': !imported,
        'province': 'بغداد',
      },
    };
  }

  void changeGrade(int g) {
    db[_gradeKey] = g;
    lessons = [...catalog.inGrade(g)]..sort((a, b) => a.record.compareTo(b.record));
    plan = db[_plansKey]['$g'] ??= newPlan();
    plan['ref'] ??= db['ref'] ?? '';
    config['scope'] = scope;
    if (plan['chapterPeriods'] != 1) {
      // Collapse the old second day without losing written work or the old completion record.
      final limits = readMap(config['limits']);
      for (final l in lessons.where((l) => l.singleSession)) {
        final a = '${l.id}-1', b = '${l.id}-2';
        for (final (key, values) in [('done', done), ('limits', limits)]) {
          if (values[b] == null) continue;
          (plan['previousPeriods'] ??= <String, dynamic>{})['$key:$b'] = values[b];
          values[a] ??= values[b];
          values.remove(b);
        }
      }
      config['limits'] = limits;
      plan['chapterPeriods'] = 1;
    }
    plan['bookmarks'] ??= <String>[];
    schedule = Schedule(config, lessons, done);
  }

  Future<void> _pending = Future.value();
  Future<void> save() {
    final data = jsonEncode(db);
    final write = _pending.then((_) async {
      try {
        await PlanStore.channel.invokeMethod<void>('writeWorkspace', data);
      } on MissingPluginException {
        return;
      }
    });
    _pending = write.catchError((Object _) {});
    return write;
  }

  DailySheet sheet(Lesson l, {bool course = false}) {
    final config =
        DailySettings(catalog, {
            'id': l.id,
            'teacher': db['teacher'],
            'group': db['group'],
            'paperStyle': paper(false).id,
            'margins': readMap(legacy['daily'])['margins'],
          })
          ..date = course ? null : slot(l, 1).date
          ..secondDate = course || l.singleSession ? null : slot(l, 2).date;
    final chosen = readMap(edits[l.id])['style'] ?? readMap(legacy['daily'])['style'];
    final style =
        DailyStyle.values.where((s) => s.name == chosen).firstOrNull ??
        DailyStyle.values[(catalog.inGrade(l.grade).indexOf(l) - 1) % 3];
    final sheet = DailySheet(l, style, config, catalog);
    if (db['school'].isNotEmpty) sheet.metadata.add(entry('المدرسة', db['school']));
    return sheet;
  }

  List<Part> originals(DailySheet sheet) {
    final items = [...sheet.foundations, ...sheet.warmUp, ...sheet.teaching, ...sheet.practice];
    return [
      for (final (i, item) in items.indexed)
        (
          id: sectionIds[i],
          session: sheet.lesson.singleSession || i < 13 ? 1 : 2,
          item: item,
          hidden: false,
          custom: false,
        ),
    ];
  }

  List<Part> parts(DailySheet sheet) {
    final source = originals(sheet);
    final items = readMap(edits[sheet.lesson.id])['items'] as List?;
    if (items == null) return source;
    final result = <Part>[];
    for (final state in items.whereType<Json>()) {
      final original = source.where((p) => p.id == state['id']).firstOrNull;
      if (original == null && state['custom'] != true) continue;
      final item = original?.item ?? entry(state['title'] ?? '', state['text'] ?? '');
      result.add((
        id: state['id'] as String,
        session: !sheet.lesson.singleSession && state['s'] == 2 ? 2 : 1,
        hidden: state['hidden'] == true,
        custom: original == null,
        item: state['text'] == null || state['text'] == item.text
            ? item
            : entry(item.label, state['text'], page: item.page),
      ));
    }
    return result;
  }

  Json get formats => readMap(readMap(edits[lesson.id])['fmt']);
  void saveParts(List<Part> parts) {
    final current = sheet(lesson);
    final src = originals(current);
    edits[lesson.id] = {
      'style': current.style.name,
      if (formats.isNotEmpty) 'fmt': formats,
      'items': [
        for (final part in parts)
          <String, dynamic>{
            'id': part.id,
            's': part.session,
            'hidden': part.hidden,
            if (part.custom) ...{'custom': true, 'title': part.item.label},
            if (part.custom || src.firstWhere((p) => p.id == part.id).item.text != part.item.text)
              'text': part.item.text,
          },
      ],
    };
  }
}
