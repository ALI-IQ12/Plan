part of 'workspace.dart';

class _History {
  final undo = <Json?>[], redo = <Json?>[];
  String? field;
  DateTime last = DateTime(0);
}

extension _Editing on _WorkspaceState {
  _History get history => histories.putIfAbsent(m.lesson.id, _History.new);
  Json? snapshot() {
    final value = m.edits[m.lesson.id];
    return value == null ? null : clone(value);
  }

  void recordEdit({String? field}) {
    final h = history, now = DateTime.now();
    if (field == null || field != h.field || now.difference(h.last).inMilliseconds > 650) {
      h.undo.add(snapshot());
      if (h.undo.length > 60) h.undo.removeAt(0);
    }
    h.redo.clear();
    h.field = field;
    h.last = now;
  }

  Future<void> saveEdit() async {
    final id = ++editTicket;
    saving.value = 'جارٍ الحفظ…';
    try {
      await m.save();
      if (mounted && editTicket == id) saving.value = 'حُفظ تلقائيًا';
    } catch (_) {
      if (mounted && editTicket == id) saving.value = 'تعذّر الحفظ';
    }
  }

  void writeParts(List<Part> parts, {String? field, Json? formats}) {
    recordEdit(field: field);
    update(() {
      m.saveParts(parts);
      if (formats != null) m.edits[m.lesson.id]['fmt'] = formats;
      if (field == null && formats == null) editRevision++;
    });
    saveEdit();
  }

  void restore(bool undo) {
    final h = history, source = undo ? h.undo : h.redo;
    if (source.isEmpty) return;
    (undo ? h.redo : h.undo).add(snapshot());
    h.field = null;
    final value = source.removeLast();
    update(() {
      if (value == null) {
        m.edits.remove(m.lesson.id);
      } else {
        m.edits[m.lesson.id] = value;
      }
      editRevision++;
    });
    saveEdit();
  }

  String partKey(Part p) => '${m.lesson.id}#${p.id}';
  Widget editingBar(List<Part> items) {
    final visible = items.where((p) => !p.hidden && (m.session == 0 || m.session == p.session)).map(partKey);
    final any = visible.any(expandedParts.contains);
    return list([
      Row(
        children: [
          icon(
            Icons.undo,
            'تراجع',
            history.undo.isEmpty ? null : () => restore(true),
            size: 36,
            border: edge,
            color: muted,
          ),
          const SizedBox(width: 4),
          icon(
            Icons.redo,
            'إعادة',
            history.redo.isEmpty ? null : () => restore(false),
            size: 36,
            border: edge,
            color: muted,
          ),
          Expanded(
            child: Center(
              child: ValueListenableBuilder<String>(
                valueListenable: saving,
                builder: (_, state, child) => FittedBox(
                  child: Row(
                    children: [
                      if (state == 'حُفظ تلقائيًا') Icon(Icons.check, size: 16, color: accent),
                      txt(
                        state,
                        color: state == 'تعذّر الحفظ' ? Colors.deepOrange : accent,
                        size: 11,
                        weight: 5,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          btn(
            'معاينة',
            () => preview(false),
            symbol: Icons.visibility_outlined,
            h: 36,
            pad: 9,
            size: 12,
            color: accent,
            fill: soft,
          ),
        ],
      ),
      if (!manage)
        Align(
          alignment: Alignment.centerRight,
          child: btn(
            any ? 'طيّ الكل' : 'توسيع الكل',
            () => update(() {
              if (any) {
                expandedParts.removeAll(visible);
              } else {
                expandedParts.addAll(visible);
              }
            }),
            symbol: any ? Icons.unfold_less : Icons.format_list_bulleted,
            link: true,
            h: 32,
            size: 12,
          ),
        ),
    ], gap: 5);
  }

  Widget richPart(List<Part> all, Part p, IconData glyph, Color tone) {
    final key = partKey(p), open = expandedParts.contains(key);
    final fmt = readMap(m.formats[p.id]);
    final format = ParagraphLook(fmt);
    final color = format.color == null
        ? ink
        : dark
        ? Color.lerp(format.color, _white, .53)!
        : format.color;
    void set(String prop, dynamic value) => writeParts(
      all,
      formats: {
        ...m.formats,
        p.id: {...fmt, prop: value},
      },
    );
    void fold() => update(() {
      if (!expandedParts.remove(key)) expandedParts.add(key);
      history.field = null;
    });
    Widget tool(IconData symbol, String label, bool on, VoidCallback press) => icon(
      symbol,
      label,
      press,
      size: 34,
      glyph: 18,
      color: on ? accent : muted,
      fill: on ? soft : null,
      border: on ? accent.withValues(alpha: .24) : null,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        key: ValueKey(key),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: panel,
          border: Border.all(color: open ? accent.withValues(alpha: .32) : edge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: tap(
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: tone.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(glyph, size: 19, color: dark ? Color.lerp(tone, _white, .45) : tone),
                        ),
                        _space,
                        Expanded(child: txt(entryTitle(p.item), size: 14, weight: 7)),
                        Icon(open ? Icons.keyboard_arrow_up : _down, size: 18, color: muted),
                      ],
                    ),
                    fold,
                    key: Key('fold-${p.id}'),
                  ),
                ),
                icon(
                  Icons.more_horiz,
                  'تعديل ${p.item.label}',
                  () => editPart(all, p),
                  size: 36,
                  color: muted,
                ),
              ],
            ),
            if (!open)
              tap(
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    p.item.text.isEmpty ? '…' : p.item.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: format.align,
                    style: style(
                      12.5,
                      color: color?.withValues(alpha: .77),
                      weight: format.bold ? 7 : 4,
                    ).copyWith(decoration: format.decoration),
                  ),
                ),
                fold,
              )
            else ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Wrap(
                  spacing: 3,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    tool(Icons.format_bold, 'غامق', format.bold, () => set('bold', !format.bold)),
                    tool(
                      Icons.format_underlined,
                      'تسطير',
                      fmt['line'] == true,
                      () => set('line', fmt['line'] != true),
                    ),
                    tool(
                      Icons.format_align_right,
                      'محاذاة إلى اليمين',
                      fmt['align'] != 'center',
                      () => set('align', 'right'),
                    ),
                    tool(
                      Icons.format_align_center,
                      'توسيط',
                      fmt['align'] == 'center',
                      () => set('align', 'center'),
                    ),
                    Container(
                      width: 82,
                      height: 35,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(8)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<double>(
                          isExpanded: true,
                          value: format.scale,
                          dropdownColor: panel,
                          items: [
                            for (final (n, name) in [
                              (.9, 'صغير'),
                              (1.0, 'عادي'),
                              (1.15, 'كبير'),
                              (1.3, 'أكبر'),
                            ])
                              DropdownMenuItem(value: n, child: fit(name, size: 12)),
                          ],
                          onChanged: (n) => set('scale', n),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (id, label, c) in [
                          ('default', 'تلقائي', 0xff52626e),
                          ('teal', 'زمردي', 0xff07806f),
                          ('navy', 'أزرق', 0xff2b6fba),
                          ('brick', 'آجري', 0xffba543a),
                        ])
                          tap(
                            SizedBox.square(
                              dimension: 32,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: (fmt['color'] ?? 'default') == id ? accent : Colors.transparent,
                                    ),
                                  ),
                                  child: CircleAvatar(radius: 9, backgroundColor: Color(c)),
                                ),
                              ),
                            ),
                            () => set('color', id),
                            hint: label,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: ValueKey('text-$key-$editRevision'),
                initialValue: p.item.text,
                minLines: 3,
                maxLines: 10,
                maxLength: 6000,
                textAlign: format.align,
                style: style(
                  14.7 * format.scale,
                  color: color,
                  weight: format.bold ? 7 : 4,
                  height: 1.95,
                ).copyWith(decoration: format.decoration),
                decoration: const InputDecoration(counterText: '', contentPadding: EdgeInsets.all(10)),
                onChanged: (text) {
                  final next = List<Part>.of(all);
                  next[all.indexOf(p)] = (
                    id: p.id,
                    session: p.session,
                    hidden: p.hidden,
                    custom: p.custom,
                    item: entry(p.item.label, text, page: p.item.page),
                  );
                  writeParts(next, field: p.id);
                },
              ),
              if (p.item.figure != null) Image.asset(p.item.figure!.asset),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  btn(
                    'خيارات الفقرة',
                    () => editPart(all, p),
                    symbol: Icons.tune,
                    h: 36,
                    link: true,
                    size: 12,
                  ),
                  btn('طيّ', fold, symbol: Icons.keyboard_arrow_up, h: 36, link: true, size: 12),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
