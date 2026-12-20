import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'paper_margins.dart';

import 'plan_pdf.dart';
import 'plans.dart';

class PaperTools extends StatefulWidget {
  const PaperTools({
    super.key,
    required this.grade,
    required this.topicCount,
    required this.annual,
    required this.margins,
    required this.onMargins,
    required this.buildPdf,
    this.buildCollection,
    this.onPreview,
    this.caption,
  });

  final int grade, topicCount;
  final bool annual;
  final PaperMargins margins;
  final ValueChanged<PaperMargins> onMargins;
  final Future<Uint8List> Function() buildPdf;
  final Future<bool> Function(String filename, PaperProgress progress, CollectionOptions options)?
  buildCollection;
  final VoidCallback? onPreview;
  final String? caption;

  @override
  State<PaperTools> createState() => _PaperToolsState();
}

class _PaperToolsState extends State<PaperTools> {
  bool busy = false, cancelled = false;
  double? fraction;
  String? activity;

  String get kind => widget.annual ? 'Annual' : 'Daily';

  Future<void> work(String label, Future<void> Function() perform) async {
    if (busy) return;
    setState(() {
      busy = true;
      cancelled = false;
      fraction = null;
      activity = label;
    });
    try {
      await perform();
    } on CourseCancelled {
      if (mounted) notice('أُلغي التصدير');
    } on FormatException catch (error) {
      if (mounted) notice(error.message.toString());
    } catch (_) {
      if (mounted) notice('تعذّر تجهيز ملف PDF. أعد المحاولة.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void notice(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> printPaper({bool share = false}) {
    final filename = 'Khattati-$kind.pdf';
    final build = widget.buildPdf;
    return work('جارٍ تجهيز الورقة', () async {
      final pdf = await build();
      if (!mounted) return;
      if (share) {
        await Printing.sharePdf(bytes: pdf, filename: filename);
      } else {
        await Printing.layoutPdf(
          name: filename,
          format: PlanPdf.fullA4,
          dynamicLayout: false,
          onLayout: (_) => pdf,
        );
      }
    });
  }

  Future<void> updateMargins() async {
    final value = await choosePaperMargins(context, widget.margins);
    if (mounted && value != null) widget.onMargins(value);
  }

  Future<void> exportCollection({bool printCourse = false}) async {
    if (busy) return;
    final grade = widget.grade;
    final count = widget.topicCount;
    final filename = 'Khattati-$kind-Math-Grade-$grade.pdf';
    final build = widget.buildCollection;
    var dateFields = !printCourse;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          scrollable: true,
          title: Text(
            widget.annual
                ? 'تحميل الخطة السنوية كاملة'
                : printCourse
                ? 'طباعة الصف كاملًا'
                : 'تحميل خطة المادة كاملة',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الرياضيات / ${gradeName(grade)}\n${number(count)} موضوعًا بالترتيب في ملف PDF واحد.'),
              if (!widget.annual) ...[
                CheckboxListTile(
                  value: dateFields,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('إظهار خانتَي اليوم والتاريخ للكتابة باليد'),
                  onChanged: (value) => refresh(() => dateFields = value ?? false),
                ),
                Text(
                  dateFields
                      ? 'تبقى خانات اليوم والتاريخ فارغة للحصتين. لن تتغيّر تواريخ الدرس الحالي.'
                      : 'تُطبع الحصتان بدون يوم وتاريخ. تبقى مواعيدك محفوظة.',
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: Icon(printCourse ? Icons.print_outlined : Icons.download_outlined),
              label: Text(printCourse ? 'طباعة' : 'حفظ PDF'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || accepted != true) return;
    await work('جارٍ تجهيز خطة المادة كاملة', () async {
      if (build == null) {
        final bytes = await widget.buildPdf();
        if (!mounted) return;
        try {
          if (await PlanPdf.saveFile(bytes, filename) && mounted) notice('تم حفظ الخطة السنوية.');
        } on MissingPluginException {
          await Printing.sharePdf(bytes: bytes, filename: filename);
        }
        return;
      }
      final saved = await build(filename, (ready, total) {
        if (!mounted || cancelled) throw const CourseCancelled();
        setState(() {
          fraction = ready < total ? ready / total : null;
          activity = ready < total
              ? 'تجهيز الصفحة ${number(ready + 1)} من ${number(total)}'
              : 'جارٍ التحقق من صفحات الملف وحفظه';
        });
      }, (print: printCourse, dateFields: dateFields));
      if (mounted && saved && !printCourse) notice('تم حفظ ملف خطة المادة كاملة.');
    });
  }

  Future<void> saveSingle() => work('جارٍ تجهيز الملف', () async {
    final name = 'Khattati-$kind-Grade-${widget.grade}.pdf';
    final bytes = await widget.buildPdf();
    if (!mounted) return;
    try {
      if (await PlanPdf.saveFile(bytes, name) && mounted) notice('تم حفظ الملف');
    } on MissingPluginException {
      await Printing.sharePdf(bytes: bytes, filename: name);
    }
  });

  Future<void> actions({bool exporting = false}) async {
    if (busy) return;
    final selection = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) {
        final colors = Theme.of(sheet).colorScheme;
        Widget option(int id, IconData icon, String title, [String? info]) => ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colors.primary),
          ),
          title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          subtitle: info == null ? null : Text(info, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_left_rounded),
          onTap: () => Navigator.pop(sheet, id),
        );
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(15, 0, 15, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  exporting ? 'تصدير PDF' : 'خيارات الورقة',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                ),
                const SizedBox(height: 15),
                if (exporting) ...[
                  if (!widget.annual)
                    option(1, Icons.description_outlined, 'حفظ الخطة المعروضة', 'مع تواريخ الحصص المحددة'),
                  option(
                    2,
                    Icons.file_download_outlined,
                    widget.annual ? 'تحميل الخطة السنوية كاملة' : 'تحميل خطة المادة كاملة',
                    '${number(widget.topicCount)} موضوعًا في ملف PDF واحد',
                  ),
                ] else ...[
                  option(3, Icons.print_outlined, 'طباعة'),
                  if (!widget.annual && widget.buildCollection != null)
                    option(
                      6,
                      Icons.library_books_outlined,
                      'طباعة الصف كاملًا',
                      '${number(widget.topicCount)} موضوعًا بدون يوم وتاريخ',
                    ),
                  option(4, Icons.share_outlined, 'مشاركة PDF'),
                  if (widget.onPreview != null) option(5, Icons.fit_screen_outlined, 'الهوامش'),
                  if (widget.annual) option(1, Icons.save_alt, 'حفظ الخطة المعروضة'),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    switch (selection) {
      case 1:
        await saveSingle();
      case 2:
        await exportCollection();
      case 3:
        await printPaper();
      case 4:
        await printPaper(share: true);
      case 5:
        await updateMargins();
      case 6:
        await exportCollection(printCourse: true);
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.onPreview;
    final colors = Theme.of(context).colorScheme;
    Widget button(IconData icon, String label) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 19),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
    const insets = EdgeInsets.symmetric(horizontal: 9);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.caption != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(widget.caption!, style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
          ),
        if (busy) ...[
          Row(
            children: [
              Expanded(
                child: Text(activity!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              if (fraction != null)
                TextButton(
                  onPressed: cancelled ? null : () => setState(() => cancelled = true),
                  child: const Text('إلغاء'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: fraction, borderRadius: BorderRadius.circular(8), minHeight: 6),
        ] else
          SizedBox(
            height: 50,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 6,
                  child: FilledButton(
                    style: FilledButton.styleFrom(padding: insets),
                    onPressed: () => actions(exporting: true),
                    child: button(Icons.file_download_outlined, 'تصدير PDF'),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  flex: 5,
                  child: OutlinedButton(
                    key: const Key('paper-preview-or-share'),
                    style: OutlinedButton.styleFrom(padding: insets),
                    onPressed: preview ?? updateMargins,
                    child: preview == null
                        ? button(Icons.fit_screen_outlined, 'الهوامش')
                        : button(Icons.visibility_outlined, 'معاينة'),
                  ),
                ),
                const SizedBox(width: 9),
                IconButton.outlined(
                  onPressed: actions,
                  tooltip: 'المزيد من الخيارات',
                  style: IconButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    side: BorderSide(color: colors.outlineVariant),
                    minimumSize: const Size(49, 49),
                  ),
                  icon: const Icon(Icons.more_horiz_rounded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
