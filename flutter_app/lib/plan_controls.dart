import 'package:flutter/material.dart';

import 'plans.dart';

class PlanPair extends StatelessWidget {
  const PlanPair({
    super.key,
    required this.first,
    required this.second,
    this.firstFlex = 1,
    this.secondFlex = 1,
  });
  final Widget first, second;
  final int firstFlex, secondFlex;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(flex: firstFlex, child: first),
      const SizedBox(width: 8),
      Expanded(flex: secondFlex, child: second),
    ],
  );
}

class PlanPicker<T extends Object> extends StatelessWidget {
  const PlanPicker({
    super.key,
    required this.label,
    required this.value,
    required this.values,
    required this.icon,
    required this.onChanged,
    this.displayValue,
    this.allValues,
    this.notes,
    this.searchable = false,
  });

  final String label;
  final T value;
  final Map<T, String> values;
  final IconData icon;
  final ValueChanged<T> onChanged;
  final String? displayValue;
  final bool searchable;
  final Map<T, String>? allValues, notes;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 5),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 47),
          backgroundColor: Theme.of(context).colorScheme.surface,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        onPressed: () async {
          final selection = await showModalBottomSheet<T>(
            context: context,
            useSafeArea: true,
            isScrollControlled: true,
            showDragHandle: true,
            backgroundColor: Theme.of(context).colorScheme.surface,
            builder: (_) => _ChoiceSheet<T>(
              icon: icon,
              label: label,
              value: value,
              values: values,
              allValues: allValues,
              notes: notes,
              searchable: searchable,
            ),
          );
          if (selection != null && context.mounted) onChanged(selection);
        },
        child: Row(
          children: [
            Icon(icon, size: 17, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                displayValue ?? values[value] ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 5),
            Icon(Icons.keyboard_arrow_down, size: 17, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    ],
  );
}

class _ChoiceSheet<T extends Object> extends StatefulWidget {
  final IconData icon;
  const _ChoiceSheet({
    required this.icon,
    required this.label,
    required this.value,
    required this.values,
    this.allValues,
    this.notes,
    required this.searchable,
  });
  final String label;
  final T value;
  final Map<T, String> values;
  final bool searchable;
  final Map<T, String>? allValues, notes;

  @override
  State<_ChoiceSheet<T>> createState() => _ChoiceSheetState<T>();
}

class _ChoiceSheetState<T extends Object> extends State<_ChoiceSheet<T>> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    String normalize(String v) =>
        number(v).replaceAll(RegExp('[أآإ]'), 'ا').replaceAll(RegExp('[ً-ْـ]'), '').replaceAll('ة', 'ه');
    final entries = query.isEmpty ? widget.values : widget.allValues ?? widget.values;
    final ordered = entries.keys.toList();
    final visible = entries.entries
        .where(
          (item) => normalize(
            '${item.value} ${widget.notes?[item.key] ?? ''} ${ordered.indexOf(item.key) + 1}',
          ).contains(normalize(query)),
        )
        .toList();
    final ime = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: ime),
      child: FractionallySizedBox(
        heightFactor: widget.searchable
            ? .85
            : ((180.0 + widget.values.length * 70) /
                      (MediaQuery.sizeOf(context).height - ime).clamp(1.0, double.infinity))
                  .clamp(.42, .95),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(widget.icon, color: colors.primary, size: 21),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'اختر ${widget.label}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'إغلاق',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, size: 21),
                    ),
                  ],
                ),
              ),
              if (widget.searchable)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                  child: TextField(
                    onChanged: (value) => setState(() => query = value.trim()),
                    decoration: InputDecoration(
                      fillColor: Theme.of(context).scaffoldBackgroundColor,
                      hintText: widget.allValues != null ? 'ابحث في جميع فصول الصف' : 'ابحث عن فصل',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
              Expanded(
                child: visible.isEmpty
                    ? const Center(child: Text('لا توجد نتائج مطابقة.'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 3, 12, 18),
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 5),
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          final selected = item.key == widget.value;
                          return Material(
                            color: selected ? colors.primaryContainer : colors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              selected: selected,
                              selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
                              selectedColor: Theme.of(context).colorScheme.onPrimaryContainer,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              title: Text(
                                item.value,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              subtitle: widget.notes == null
                                  ? null
                                  : Text(widget.notes![item.key] ?? '', style: const TextStyle(fontSize: 11)),
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: selected
                                    ? colors.primary
                                    : Theme.of(context).scaffoldBackgroundColor,
                                foregroundColor: selected ? colors.onPrimary : colors.onSurfaceVariant,
                                child: Text(
                                  number(ordered.indexOf(item.key) + 1),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              trailing: selected
                                  ? Icon(Icons.check_circle_rounded, size: 21, color: colors.primary)
                                  : Icon(Icons.circle_outlined, size: 19, color: colors.outlineVariant),
                              onTap: () => Navigator.pop(context, item.key),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlanDateCard extends StatelessWidget {
  const PlanDateCard({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.clearable = false,
  });
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool clearable;

  Future<void> pick(BuildContext context) async {
    final date = value;
    final initial = date != null && date.year >= 1900 && date.year <= 2199
        ? DateTime(date.year, date.month, date.day)
        : DateTime.now();
    final selection = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2199, 12, 31),
    );
    if (selection != null && context.mounted) {
      onChanged(DateTime.utc(selection.year, selection.month, selection.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 23,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colors.onSurfaceVariant),
                ),
              ),
              if (clearable && value != null)
                Semantics(
                  button: true,
                  label: 'مسح $label',
                  child: InkWell(
                    onTap: () => onChanged(null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Icon(Icons.close, size: 16, color: colors.onSurfaceVariant),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        OutlinedButton(
          onPressed: () => pick(context),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 49),
            padding: const EdgeInsets.symmetric(horizontal: 9),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_month_outlined, size: 18, color: colors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  alignment: AlignmentDirectional.centerStart,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value == null ? 'اختيار التاريخ' : fullDate(value!),
                    style: TextStyle(color: colors.onSurface, fontSize: 12.5, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
