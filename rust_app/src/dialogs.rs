use super::*;
impl App {
    pub(super) fn preview_pages(&self, design: usize) -> Vec<V> {
        let p = &self.params;
        if self.dialog == "trial" && p["fromCourse"] == true {
            self.sheet(
                design,
                n(&p["topic"]),
                if p["manual"] == true { 2 } else { 1 },
            )
        } else {
            self.sheet(design, self.at, 0)
        }
    }
    pub(super) fn dialogue(&self, c: &mut Canvas) {
        let plot = self.dialog.as_str();
        let mut y = 74;
        let title = if let Some(picker) = &self.picker {
            picker.render(c, &mut y, &self.today, &self.params)
        } else {
            match plot {
                "grade" | "topicGrade" => {
                    for i in 1..=6 {
                        let chosen = i == self.g();
                        let x = if i % 2 == 1 { 200 } else { 14 };
                        let t = y + ((i as i32 - 1) / 2) * 106;
                        c.bx(
                            x,
                            t,
                            176,
                            96,
                            17,
                            if chosen { c.soft } else { c.bg },
                            if chosen { c.accent } else { c.line },
                        );
                        c.bx(
                            x + 130,
                            t + 11,
                            34,
                            34,
                            11,
                            if chosen { c.base } else { c.card },
                            "",
                        );
                        c.mid(
                            x + 130,
                            t + 28,
                            34,
                            ar(i),
                            17,
                            true,
                            if chosen { GOLD } else { c.accent },
                        );
                        if chosen {
                            c.bx(x + 12, t + 12, 24, 24, 12, c.base, "");
                            c.icon(x + 24, t + 24, 16, "tick", W)
                        }
                        c.rt(
                            x + 8,
                            t + 59,
                            155,
                            grade(i),
                            13,
                            true,
                            if chosen { c.accent } else { c.ink },
                        );
                        c.rt(
                            x + 8,
                            t + 80,
                            155,
                            format!("{} موضوعًا", ar(cat(i).len())),
                            11,
                            false,
                            c.muted,
                        );
                        c.hit(x, t, 176, 96, format!("grade:{i}"), &grade(i))
                    }
                    y += 318;
                    "اختر الصف الدراسي".to_owned()
                }
                _ => self.menu(c, &mut y),
            }
        };
        let icon = match plot {
            _ if self.picker.is_some() => self.picker.as_ref().unwrap().icon(),
            "grade" | "topicGrade" => "cap",
            "pick" | "chapters" | "jump" | "samples" => "book",
            "profile" => "person",
            "gallery" | "trial" => "palette",
            "magnify" => "expand",
            "save" | "course" => "download",
            "print" => "print",
            "part" => "pen",
            "reset" => "warn",
            "about" => "note",
            "prefs" => "tune",
            _ => "cal",
        };
        c.bx(174, 7, 42, 4, 2, c.line, "");
        c.bx(338, 18, 38, 38, 13, c.soft, "");
        c.icon(357, 37, 22, icon, c.accent);
        c.rt(62, 37, 265, title, 16, true, c.ink);
        c.bx(14, 19, 36, 36, 18, c.bg, "");
        c.ib(32, 37, "x", c.muted, "close", "إغلاق");
        c.bx(14, 65, 362, 1, 0, c.line, "");
        c.bg = c.card;
        c.height = y + 12;
    }
    fn menu(&self, c: &mut Canvas, y: &mut i32) -> String {
        let p = &self.params;
        let ui = &self.db["ui"];
        let year = self.annual();
        let plan = self.plan();
        let name = &self.dialog[..];
        macro_rules! line {
            ($k:expr,$t:expr,$mode:expr,$a:expr) => {{
                c.btn(14, *y, 362, 45, $k, $t, $mode, $a);
                *y += 53
            }};
        }
        macro_rules! label {
            ($t:expr) => {{
                c.rt(14, *y + 14, 362, $t, 14, true, c.ink);
                *y += 34
            }};
        }
        macro_rules! help {
            ($t:expr) => {{
                for line in wrap($t, 47) {
                    c.rt(14, *y + 13, 362, line, 12, false, c.muted);
                    *y += 22
                }
                *y += 8
            }};
        }
        macro_rules! options {
            ($list:expr,$active:expr,$cmd:expr) => {{
                let list = $list;
                let w = 368 / list.len() as i32;
                let active = $active;
                for (i, item) in list.iter().enumerate() {
                    c.btn(
                        382 - w * (i + 1) as i32,
                        *y,
                        w - 6,
                        40,
                        "",
                        item,
                        if active == i { 1 } else { 2 },
                        format!("{}:{i}", $cmd),
                    )
                }
                *y += 51
            }};
        }
        macro_rules! field {
            ($label:expr,$key:expr,$icon:expr) => {{
                label!($label);
                let v = s(&p[$key]);
                let hint = match $icon {
                    "down" => "اختر المحافظة",
                    "cal" => "اختر التاريخ",
                    _ => "اضغط للكتابة",
                };
                let text = if v.is_empty() {
                    hint.to_string()
                } else if $icon == "cal" {
                    fmt(v, true)
                } else {
                    v.to_string()
                };
                c.bx(14, *y, 362, 48, 14, c.card, c.line);
                c.bx(332, *y + 7, 34, 34, 11, c.soft, "");
                c.icon(
                    349,
                    *y + 24,
                    18,
                    if $icon == "down" { "pin" } else { $icon },
                    c.accent,
                );
                c.rt(
                    55,
                    *y + 24,
                    266,
                    text,
                    13,
                    !v.is_empty(),
                    if v.is_empty() { c.muted } else { c.ink },
                );
                c.icon(
                    37,
                    *y + 24,
                    16,
                    if $icon == "pen" { "left" } else { "down" },
                    c.accent,
                );
                c.hit(14, *y, 362, 48, format!("field:{}", $key), $label);
                *y += 56;
            }};
        }
        macro_rules! check {
            ($key:expr,$label:expr) => {{
                line!(
                    if p[$key] == true { "check" } else { "ring" },
                    $label,
                    if p[$key] == true { 2 } else { 0 },
                    format!("flag:{}", $key)
                )
            }};
        }
        macro_rules! apply {
            ($t:expr,$a:expr) => {{
                c.btn(168, *y, 208, 45, "tick", $t, 1, $a);
                c.btn(14, *y, 145, 45, "", "إلغاء", 0, "close");
                *y += 55
            }};
        }
        match name {
            "profile" => {
                for (k, t) in [
                    ("teacher", "اسم المعلّم"),
                    ("school", "المدرسة"),
                    ("group", "الشعبة"),
                ] {
                    field!(t, k, "pen")
                }
                help!("تظهر هذه البيانات في معاينة الورقة والطباعة.");
                apply!("حفظ", "profileSave");
                "بيانات المعلّم".into()
            }
            "pick" | "jump" => {
                if name == "pick" {
                    label!("الصف الدراسي");
                    line!("cap", grade(self.g()), 2, "topicGrade")
                }
                line!(
                    "search",
                    if self.query.is_empty() {
                        if name == "jump" {
                            "رقم الموضوع"
                        } else {
                            "ابحث باسم الدرس أو الفصل أو رقم الصفحة"
                        }
                    } else {
                        &self.query
                    },
                    0,
                    "search"
                );
                if name == "pick" {
                    c.btn(
                        135,
                        *y,
                        241,
                        44,
                        "down",
                        if self.chapter == 0 {
                            "جميع الفصول".into()
                        } else {
                            ar(format!("الفصل {}", self.chapter))
                        },
                        0,
                        "chapters",
                    );
                    c.btn(
                        14,
                        *y,
                        113,
                        44,
                        "bookmark",
                        "المحفوظة",
                        if self.filter == 1 { 1 } else { 0 },
                        "onlySaved",
                    );
                    *y += 51
                }
                let ids = self.matches();
                label!(ar(format!(
                    "النتائج · {} من {}",
                    ids.len(),
                    self.list.len()
                )));
                if ids.is_empty() {
                    help!("لا توجد نتائج مطابقة.")
                }
                for j in ids {
                    let l = self.list[j];
                    let marked = arr(&plan["bookmarks"]).contains(&l["id"]);
                    c.bx(
                        14,
                        *y,
                        362,
                        68,
                        12,
                        if j == self.at { c.soft } else { c.card },
                        c.line,
                    );
                    c.bx(334, *y + 16, 33, 35, 10, c.soft, "");
                    c.mid(334, *y + 34, 33, ar(j + 1), 15, true, c.accent);
                    c.rt(68, *y + 21, 252, s(&l["title"]), 14, true, c.ink);
                    c.rt(
                        68,
                        *y + 46,
                        252,
                        format!(
                            "{} · {} {}",
                            s(&l["chapterName"]),
                            s(&l["kind"]),
                            if n(&l["book"]) > 0 {
                                ar(format!("· ص {}", n(&l["book"])))
                            } else {
                                String::new()
                            }
                        ),
                        12,
                        false,
                        c.muted,
                    );
                    c.ib(
                        39,
                        *y + 34,
                        "bookmark",
                        if marked { "#d69513" } else { c.muted },
                        &format!("bookmark:{j}"),
                        "المحفوظة",
                    );
                    c.hit(62, *y, 314, 68, format!("open:{j}"), s(&l["title"]));
                    *y += 74
                }
                if name == "pick" {
                    "اختر موضوع الدرس".into()
                } else {
                    "الانتقال إلى موضوع".into()
                }
            }
            "chapters" => {
                line!(
                    if self.chapter == 0 { "check" } else { "book" },
                    "جميع الفصول",
                    if self.chapter == 0 { 2 } else { 0 },
                    "chapter:0"
                );
                for l in self.list.iter().filter(|l| l["kind"] == "تمهيد") {
                    let chosen = n(&l["chapter"]) == self.chapter;
                    line!(
                        if chosen { "check" } else { "book" },
                        s(&l["chapterName"]),
                        if chosen { 2 } else { 0 },
                        format!("chapter:{}", n(&l["chapter"]))
                    )
                }
                "الفصل".into()
            }
            "prefs" => {
                label!("لون التطبيق");
                for (i, (h, col)) in [
                    ("زمردي", "#067769"),
                    ("أزرق", "#175dc9"),
                    ("بنفسجي", "#70469e"),
                    ("نيلي", "#394f98"),
                ]
                .iter()
                .enumerate()
                {
                    let x = 291 - i as i32 * 92;
                    c.bx(
                        x,
                        *y,
                        85,
                        42,
                        13,
                        col,
                        if ui["hue"] == ["jade", "blue", "plum", "slate"][i] {
                            GOLD
                        } else {
                            ""
                        },
                    );
                    c.mid(x, *y + 21, 85, h, 13, true, W);
                    c.hit(x, *y, 85, 42, format!("hue:{i}"), h)
                }
                *y += 53;
                label!("المظهر");
                options!(
                    ["فاتح", "داكن", "تلقائي"],
                    if ui["mode"] == "dark" {
                        1
                    } else if ui["mode"] == "light" {
                        0
                    } else {
                        2
                    },
                    "mode"
                );
                label!("حجم خط الواجهة");
                options!(
                    ["صغير", "متوسط", "كبير"],
                    match s(&ui["font"]) {
                        "s" => 0,
                        "l" => 2,
                        _ => 1,
                    },
                    "font"
                );
                label!("ترتيب الأقسام وظهورها");
                let section = n(&p["section"]);
                options!(["اليومية", "السنوية", "التقويم"], section, "layout");
                let k = SCOPES[section];
                for v in arr(&ui["order"][k]) {
                    let i = n(v);
                    let hide = ui["hide"][format!("{k}{i}")] == true;
                    c.rt(
                        149,
                        *y + 22,
                        226,
                        SECTIONS[section][i],
                        13,
                        true,
                        if hide { c.muted } else { c.ink },
                    );
                    for (j, ic) in ["up", "down", if hide { "hide" } else { "eye" }]
                        .iter()
                        .enumerate()
                    {
                        if j == 2 && i == if section == 2 { 0 } else { 2 } {
                            continue;
                        }
                        c.ib(
                            118 - j as i32 * 40,
                            *y + 22,
                            ic,
                            c.accent,
                            &format!("sort:{i}:{j}"),
                            ic,
                        )
                    }
                    *y += 44
                }
                line!("auto", "عن التطبيق · Rust", 2, "about");
                c.btn(14, *y, 177, 45, "undo", "استعادة المظهر", 0, "resetUI");
                c.btn(199, *y, 177, 45, "tick", "تمّ", 1, "close");
                *y += 56;
                "تخصيص الواجهة".into()
            }
            "about" => {
                label!("خطتي ٣.١.١");
                help!("تطبيق أندرويد بلغة Rust. تُحفظ خططك وبيانات المعلّم على هذا الجهاز.");
                line!("tick", "تمّ", 1, "close");
                "عن التطبيق".into()
            }
            "save" | "print" => {
                line!("note", "الورقة الحالية", 2, "output:one");
                if year {
                    line!("year", "الخطة السنوية كاملة", 0, "output:all")
                } else {
                    if self.sheet(self.design(), self.at, 0).len() > 1 {
                        line!("list", "الدرس كاملًا", 0, "output:all")
                    }
                    line!("book", "الصف كاملًا بدون يوم وتاريخ", 0, "course")
                }
                if name == "save" {
                    "حفظ PDF".into()
                } else {
                    "طباعة".into()
                }
            }
            "course" => {
                c.bx(14, 74, 362, 70, 14, c.soft, "");
                c.bx(330, 87, 38, 39, 12, c.card, "");
                c.icon(349, 106, 22, "cap", c.accent);
                c.rt(24, 96, 293, grade(self.g()), 15, true, c.ink);
                c.rt(
                    24,
                    121,
                    293,
                    ar(format!(
                        "{} موضوعًا · {} حصة بالترتيب",
                        self.list.len(),
                        self.table.rows.len()
                    )),
                    13,
                    false,
                    c.accent,
                );
                c.bx(355, 162, 17, 17, 4, c.card, c.muted);
                if p["manual"] == true {
                    c.icon(364, 170, 16, "tick", c.accent)
                }
                c.rt(
                    16,
                    171,
                    327,
                    "إظهار خانتَي اليوم والتاريخ فارغتين للكتابة باليد",
                    13,
                    false,
                    c.ink,
                );
                c.hit(
                    14,
                    150,
                    362,
                    40,
                    "flag:manual",
                    "إظهار خانتَي اليوم والتاريخ",
                );
                c.rt(
                    14,
                    205,
                    362,
                    if p["manual"] == true {
                        "لن تُطبع مواعيد الحصص. تبقى مواعيدك محفوظة."
                    } else {
                        "تُطبع الحصص بدون يوم وتاريخ. تبقى مواعيدك محفوظة."
                    },
                    12,
                    false,
                    c.muted,
                );
                c.rt(14, 238, 362, "معاينة موضوع من الملف", 13, false, c.muted);
                let j = n(&p["topic"]);
                let l = self.list[j];
                c.btn(
                    14,
                    258,
                    362,
                    45,
                    "down",
                    format!(
                        "{} · {} — {}",
                        ar(j + 1),
                        s(&l["title"]),
                        s(&l["chapterName"])
                    ),
                    0,
                    "samples",
                );
                c.btn(
                    147,
                    316,
                    229,
                    44,
                    "year",
                    format!("تصميم الورقة · {}", s(&papers()[self.design()]["name"])),
                    0,
                    "gallery",
                );
                c.btn(14, 316, 112, 44, "search", "تكبير", 2, "zoom");
                let pages = self.sheet(self.design(), j, if p["manual"] == true { 2 } else { 1 });
                c.ops
                    .push(json!(["coursePreview", 14, 370, 362, 277, pages]));
                c.bx(14, 650, 362, 1, 0, c.line, "");
                c.btn(211, 663, 165, 45, "download", "حفظ PDF", 0, "output:course");
                c.btn(
                    14,
                    663,
                    189,
                    45,
                    "print",
                    "طباعة الصف كاملًا",
                    1,
                    "output:coursePrint",
                );
                *y = 710;
                "الخطة اليومية للصف كاملًا".into()
            }
            "samples" => {
                for (j, l) in self.list.iter().enumerate() {
                    line!(
                        "book",
                        format!(
                            "{} · {} — {}",
                            ar(j + 1),
                            s(&l["title"]),
                            s(&l["chapterName"])
                        ),
                        if j == n(&p["topic"]) { 2 } else { 0 },
                        format!("sample:{j}")
                    )
                }
                "معاينة موضوع من الملف".into()
            }
            "gallery" => {
                for group in [0..3, 3..7] {
                    let w = 368 / group.len() as i32;
                    for (j, i) in group.enumerate() {
                        c.btn(
                            382 - (j as i32 + 1) * w,
                            *y,
                            w - 6,
                            38,
                            "",
                            GROUPS[i],
                            if self.category == i { 1 } else { 2 },
                            format!("category:{i}"),
                        )
                    }
                    *y += 44
                }
                let ids = self.paper_ids();
                label!(format!(
                    "{}  ·  {} تصميمًا",
                    if year {
                        "السنوية"
                    } else {
                        "اليومية"
                    },
                    ar(ids.len())
                ));
                for (j, i) in ids.iter().enumerate() {
                    let d = &papers()[*i];
                    let id = s(&d["id"]);
                    let x = 261 - (j % 3) as i32 * 123;
                    let t = *y + (j / 3) as i32 * 188;
                    c.bx(
                        x,
                        t,
                        115,
                        180,
                        13,
                        c.soft,
                        if self.design() == *i {
                            c.accent
                        } else {
                            c.line
                        },
                    );
                    c.img(
                        x + 5,
                        t + 6,
                        105,
                        148,
                        format!("{}-{id}.webp", if year { "year" } else { "day" }),
                        "",
                        7,
                    );
                    c.mid(x + 3, t + 166, 109, s(&d["name"]), 11, true, c.ink);
                    c.hit(x, t, 115, 180, format!("try:{i}"), s(&d["name"]));
                    c.bx(x + 3, t + 5, 31, 31, 14, c.card, "");
                    c.ib(
                        x + 18,
                        t + 20,
                        "heart",
                        if arr(&ui["favorites"]).contains(&d["id"]) {
                            "#ef3766"
                        } else {
                            c.muted
                        },
                        &format!("fav:{i}"),
                        "المفضلة",
                    )
                }
                *y += ids.len().div_ceil(3) as i32 * 188;
                if ids.is_empty() {
                    help!("لا توجد تصاميم هنا بعد.")
                }
                "تصميم الورقة".into()
            }
            "trial" | "magnify" => {
                let trial = name == "trial";
                let i = if trial { self.trial } else { self.design() };
                if trial {
                    c.btn(14, *y, 164, 44, "right", "التصاميم", 2, "galleryBack");
                    c.btn(186, *y, 190, 44, "tick", "اعتماد التصميم", 1, "accept");
                    *y += 53
                }
                let pages = self.preview_pages(i);
                let j = self.leaf.min(pages.len() - 1);
                c.ops.push(json!(["p", 6, *y, 378, pages[j]]));
                c.hit(
                    6,
                    *y,
                    378,
                    535,
                    "zoom",
                    &format!("تكبير الصفحة {}", ar(j + 1)),
                );
                *y += 545;
                c.bx(326, *y - 2, 46, 42, 14, c.soft, "");
                c.bx(18, *y - 2, 46, 42, 14, c.soft, "");
                c.icon(349, *y + 19, 20, "right", c.accent);
                c.icon(41, *y + 19, 20, "left", c.accent);
                c.hit(326, *y - 2, 46, 42, "leaf-", "الصفحة السابقة");
                c.hit(18, *y - 2, 46, 42, "leaf+", "الصفحة التالية");
                c.mid(
                    110,
                    *y + 18,
                    170,
                    ar(format!("{} من {}", j + 1, pages.len())),
                    14,
                    true,
                    c.ink,
                );
                *y += 48;
                line!("search", "تكبير", 2, "zoom");
                if trial {
                    s(&papers()[i]["name"]).into()
                } else {
                    NAV[self.scope].into()
                }
            }
            "settings" => {
                help!(&format!(
                    "تخص هذه المواعيد {} فقط. لن تتغيّر مواعيد الخطة {}.",
                    NAV[self.scope],
                    if year {
                        "اليومية"
                    } else {
                        "السنوية"
                    }
                ));
                for (j, (k, t)) in [("start", "بداية الدوام"), ("end", "نهاية الدوام")]
                    .iter()
                    .enumerate()
                {
                    let x = 199 - 185 * j as i32;
                    c.rt(x, *y + 14, 177, t, 13, true, c.ink);
                    c.btn(
                        x,
                        *y + 32,
                        177,
                        45,
                        "cal",
                        fmt(s(&p[k]), true),
                        0,
                        format!("field:{k}"),
                    );
                    c.hits.last_mut().unwrap()[5] = json!(t);
                }
                *y += 88;
                label!("أيام تدريس الرياضيات");
                for i in 0..7 {
                    c.btn(
                        293 - 93 * (i % 4) as i32,
                        *y + 46 * (i / 4) as i32,
                        83,
                        40,
                        "",
                        WEEK[i],
                        if arr(&p["days"]).contains(&json!(i)) {
                            1
                        } else {
                            2
                        },
                        format!("weekday:{i}"),
                    )
                }
                *y += 98;
                field!("المحافظة", "province", "down");
                field!("تاريخ متابعة الإنجاز", "ref", "cal");
                help!(
                    "اترك التاريخ فارغًا لمتابعة التأخير تلقائيًا بتوقيت العراق. لكل صف جدول مستقل."
                );
                check!("clear", "إلغاء قيود التأجيل اليدوي عند التوزيع");
                check!("pair", "السماح بحصتين للدرس نفسه في يوم واحد عند الحاجة");
                help!("للتمهيد والمراجعة واختبار الفصل حصة لكل منها. لباقي الدروس حصتان. تبقى أي حصة لا تتسع لها المدة محفوظة بلا تاريخ.");
                if plan["last"]["config"].is_object() {
                    line!("undo", "التراجع عن آخر توزيع", 0, "revert")
                }
                apply!("مراجعة التوزيع", "propose");
                format!("دوام {}", NAV[self.scope])
            }
            "propose" => {
                let mut copy = plan.clone();
                copy["config"] = p.clone();
                let after = schedule(&self.list, &copy, year);
                let moves: Vec<_> = after
                    .rows
                    .iter()
                    .zip(&self.table.rows)
                    .filter(|(a, b)| a.day != b.day)
                    .collect();
                label!(ar(format!(
                    "{} حصة · {} تغييرات في المواعيد",
                    after.rows.len(),
                    moves.len()
                )));
                if after.missing > 0 {
                    help!(&ar(format!("{} حصة بلا موعد", after.missing)))
                }
                if after.conflicts > 0 {
                    help!("يتعارض الموعد مع حصة منجزة. راجع التواريخ أو ألغ تسجيل الإنجاز أولًا.");
                    line!("right", "رجوع", 2, "settings")
                } else {
                    apply!(
                        if after.missing > 0 {
                            "اعتماد المتاح"
                        } else {
                            "اعتماد التوزيع"
                        },
                        "apply"
                    )
                }
                for (a, b) in moves {
                    label!(s(&self.list[a.topic]["title"]));
                    help!(&format!("{}   ←   {}", full(&b.day), full(&a.day)))
                }
                "مراجعة التوزيع".into()
            }
            "event" => {
                field!("اسم الفترة", "name", "pen");
                let k = KINDS.iter().position(|k| p["type"] == *k).unwrap_or(0);
                label!("النوع");
                line!("down", TYPES[k], 2, "types");
                if k == 1 {
                    field!("المحافظة", "province", "down")
                }
                field!("البداية", "start", "cal");
                field!("النهاية", "end", "cal");
                apply!("مراجعة التوزيع", "eventSave");
                if p["id"].is_string() {
                    line!("trash", "حذف الفترة", 5, "eventDelete");
                    "تعديل الفترة".into()
                } else {
                    "إضافة فترة".into()
                }
            }
            "when" => {
                let r = self.table.rows.iter().find(|r| r.key == p["key"]).unwrap();
                let l = self.list[r.topic];
                label!(s(&l["title"]));
                help!(&full(&r.day));
                if year {
                    line!("tune", "ضبط السنوية", 2, "settings")
                } else {
                    line!("book", "فتح الدرس", 2, format!("open:{}:{}", r.topic, r.i))
                }
                if !r.day.is_empty() {
                    line!(
                        "check",
                        if r.done {
                            "إلغاء الإنجاز"
                        } else {
                            "تمّ التدريس"
                        },
                        1,
                        format!("done:{}", r.key)
                    )
                }
                if r.done {
                    help!("تاريخ هذه الحصة محفوظ. ألغِ تسجيل الإنجاز لتعديل الموعد.")
                } else if r.day.is_empty() {
                    line!("tune", "ضبط أيام الدوام", 0, "settings")
                } else {
                    field!("أقرب موعد مناسب لهذه الحصة", "limit", "cal");
                    help!("يبدأ البحث من التاريخ المختار مع مراعاة ترتيب الدروس وأيام الدوام والعطل والحصص المنجزة.");
                    if plan["config"]["limits"][&r.key].is_string() {
                        line!("undo", "إلغاء قيد التأجيل", 0, "undelay")
                    }
                    line!(
                        "plus",
                        "إضافة عطلة في يوم الحصة",
                        2,
                        format!("block:{}", r.day)
                    );
                    apply!("اقتراح الترحيل", "delay")
                }
                session(r.i, l).into()
            }
            "week" | "date" | "late" => {
                let first = if name == "week" {
                    &self.week
                } else {
                    &self.selected
                };
                if name == "late" {
                    for r in &self.table.rows {
                        if !r.done && (r.day.is_empty() || r.day.as_str() < self.reference()) {
                            line!(
                                "clock",
                                format!(
                                    "{}   ·   {}",
                                    s(&self.list[r.topic]["title"]),
                                    fmt(&r.day, false)
                                ),
                                2,
                                format!("when:{}", r.key)
                            )
                        }
                    }
                    return "حصص متأخرة".into();
                }
                if name == "week" {
                    c.btn(199, *y, 177, 39, "right", "الأسبوع السابق", 2, "week-");
                    c.btn(14, *y, 177, 39, "left", "الأسبوع التالي", 2, "week+");
                    *y += 53
                }
                for i in 0..if name == "week" { 7 } else { 1 } {
                    let day = shift(first, i);
                    label!(full(&day));
                    let mut empty = true;
                    for r in self.table.rows.iter().filter(|r| r.day == day) {
                        empty = false;
                        line!(
                            "book",
                            format!(
                                "{} · {}",
                                s(&self.list[r.topic]["title"]),
                                session(r.i, self.list[r.topic])
                            ),
                            2,
                            format!("when:{}", r.key)
                        )
                    }
                    for e in
                        self.table.events.iter().filter(|e| {
                            s(&e["start"]) <= day.as_str() && day.as_str() <= s(&e["end"])
                        })
                    {
                        empty = false;
                        line!("cal", s(&e["name"]), 0, format!("event:{}", s(&e["id"])))
                    }
                    if empty {
                        help!("لا توجد حصص في هذا اليوم.")
                    }
                }
                line!("plus", "إضافة فترة", 1, format!("block:{first}"));
                if name == "week" {
                    "تفاصيل الأسبوع".into()
                } else {
                    full(first)
                }
            }
            "part" => {
                if p["custom"] == true {
                    field!("عنوان الفقرة الجديدة", "title", "pen")
                } else {
                    label!(s(&p["title"]))
                }
                label!("نص الفقرة");
                for t in wrap(s(&p["text"]), 43) {
                    help!(&t)
                }
                line!("pen", "تعديل النص", 2, "field:text");
                if !single(self.lesson()) {
                    options!(
                        ["الحصة الأولى", "الحصة الثانية"],
                        n(&p["s"]).saturating_sub(1),
                        "session"
                    )
                }
                check!("hidden", "مخفية من الورقة");
                check!("bold", "خط عريض");
                check!("underline", "تسطير");
                check!("center", "توسيط");
                options!(
                    ["تلقائي", "زمردي", "أزرق", "آجري"],
                    ["default", "teal", "navy", "brick"]
                        .iter()
                        .position(|v| p["color"] == *v)
                        .unwrap_or(0),
                    "color"
                );
                label!("حجم نص الفقرة");
                options!(
                    ["صغير", "عادي", "كبير", "أكبر"],
                    [0.9, 1., 1.15, 1.3]
                        .iter()
                        .position(|v| p["scale"] == *v)
                        .unwrap_or(1),
                    "scale"
                );
                apply!("حفظ", "partSave");
                if self.part < parts(plan, self.lesson()).len() {
                    if p["custom"] == true {
                        line!("trash", "حذف الفقرة", 5, "partDelete")
                    } else {
                        line!("undo", "استعادة الأصل", 0, "partReset")
                    }
                }
                "خيارات الفقرة".into()
            }
            "reset" => {
                help!("استعادة النصوص والترتيب الأصلي لهذا الدرس؟");
                apply!("استعادة الأصل", "resetApply");
                "استعادة الأصل".into()
            }
            _ => String::new(),
        }
    }
}
