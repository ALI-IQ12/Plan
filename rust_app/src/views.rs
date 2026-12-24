use super::*;
use chrono::Datelike;
impl App {
    pub(super) fn layout(&self, c: &mut Canvas) {
        let ui = &self.db["ui"];
        let st = self.state();
        let plan = self.plan();
        let cfg = &plan["config"];
        let mut y = 119;
        if !self.focus {
            c.bx(0, 0, 390, 107, 0, c.base, "");
            c.img(0, 0, 390, 107, format!("{}-head.png", c.hue), "", 0);
            c.img(347, 12, 31, 31, "logo.png", "", 0);
            c.rt(262, 26, 78, "خطتي", 23, true, W);
            c.ib(204, 27, "tune", W, "prefs", "تخصيص الواجهة");
            c.ib(
                164,
                27,
                if c.night { "sun" } else { "moon" },
                W,
                "switchMode",
                "تبديل المظهر",
            );
            c.bx(12, 8, 130, 38, 12, "#14ffffff", "#5cffffff");
            c.icon(124, 27, 18, "person", W);
            c.icon(28, 27, 14, "down", W);
            c.mid(
                39,
                27,
                72,
                if s(&st["teacher"]).is_empty() {
                    "بيانات المعلّم"
                } else {
                    s(&st["teacher"])
                },
                12,
                false,
                W,
            );
            c.hit(12, 8, 130, 38, "profile", "بيانات المعلّم");
            for j in 0..3 {
                let x = 256 - j as i32 * 122;
                let on = j == self.page;
                let col = if !on {
                    W
                } else if c.night {
                    c.accent
                } else {
                    ["#32479c", "#0968a6", "#6741b2"][j]
                };
                if on {
                    c.bx(x, 56, 122, 66, 16, c.bg, "");
                    c.bx(x - 1, 104, 124, 6, 0, c.bg, "")
                }
                c.icon(x + 61, 71, 19, &format!("tab{j}"), col);
                if on {
                    c.bx(x + 61, 66, 3, 6, 1, GOLD, "")
                }
                c.mid(x, 93, 122, NAV[j], 12, on, col);
                c.hit(x, 56, 122, 51, format!("nav:{j}"), NAV[j]);
            }
            if self.page != 0 {
                self.hero(c, y);
                y += if self.page == 1 { 175 } else { 202 }
            }
        } else {
            c.btn(12, 8, 93, 40, "right", "رجوع", 2, "focus");
            c.btn(113, 8, 126, 40, "download", "حفظ", 1, "save");
            c.btn(247, 8, 131, 40, "print", "طباعة", 1, "print");
            y = 60
        }
        let k = SCOPES[self.page];
        let count = self.table.rows.iter().filter(|r| r.done).count();
        let full_count = self.table.rows.len();
        for v in arr(&ui["order"][k]) {
            let i = n(v);
            if self.focus && i != 2 || !self.focus && ui["hide"][format!("{k}{i}")] == true {
                continue;
            }
            let title = SECTIONS[self.page][i];
            match (self.page, i) {
                (0, 0) => {
                    self.hero(c, y);
                    y += 254
                }
                (0, 1) => y += self.times(c, y) + 12,
                (1, 0) => {
                    c.card(y, 80);
                    let completed = (0..self.list.len())
                        .filter(|&j| {
                            self.table
                                .rows
                                .iter()
                                .filter(|r| r.topic == j)
                                .all(|r| r.done)
                        })
                        .count();
                    let partial = (0..self.list.len())
                        .filter(|&j| {
                            !single(self.list[j])
                                && self
                                    .table
                                    .rows
                                    .iter()
                                    .filter(|r| r.topic == j && r.done)
                                    .count()
                                    == 1
                        })
                        .count();
                    for (j, (a, b)) in [
                        (self.list.len(), "موضوعًا"),
                        (completed, "مكتملة"),
                        (partial, "قيد التدريس"),
                        (self.table.free, "أيام احتياط"),
                    ]
                    .iter()
                    .enumerate()
                    {
                        let x = 283 - j as i32 * 88;
                        if j > 0 {
                            c.bx(x + 87, y + 16, 1, 48, 0, c.line, "")
                        }
                        c.mid(x, y + 28, 86, ar(a), 20, true, c.accent);
                        c.mid(x, y + 54, 86, b, 12, false, c.muted)
                    }
                    y += 92
                }
                (1, 1) => {
                    let rev: Vec<_> = self
                        .table
                        .events
                        .iter()
                        .filter(|e| e["type"] == "review")
                        .collect();
                    let h = 63 + rev.len() as i32 * 48;
                    c.card(y, h);
                    c.title(y + 28, "cal", "أسبوع المراجعة قبل الامتحانات");
                    for (j, r) in rev.iter().enumerate() {
                        let t = y + 52 + j as i32 * 48;
                        c.bx(26, t, 338, 42, 12, c.soft, "");
                        c.rt(170, t + 21, 181, s(&r["name"]), 13, true, c.accent);
                        c.mid(
                            56,
                            t + 21,
                            108,
                            format!(
                                "{} – {}",
                                ar(date(s(&r["start"])).day()),
                                fmt(s(&r["end"]), false)
                            ),
                            12,
                            false,
                            c.accent,
                        );
                        c.icon(45, t + 21, 18, "pen", c.accent);
                        c.hit(
                            26,
                            t,
                            338,
                            42,
                            format!("event:{}", s(&r["id"])),
                            s(&r["name"]),
                        )
                    }
                    y += h + 12
                }
                (2, 0) | (0, 4) => y += self.calendar(c, y) + 12,
                (2, 1) => {
                    let ev: Vec<_> = self
                        .table
                        .events
                        .iter()
                        .filter(|e| e["type"] != "review")
                        .collect();
                    c.card(y, 68 + ev.len() as i32 * 52);
                    c.title(y + 30, "cal", title);
                    c.btn(24, y + 10, 94, 40, "plus", "إضافة", 2, "event");
                    y += 56;
                    for e in ev {
                        c.btn(
                            24,
                            y,
                            342,
                            46,
                            "pen",
                            format!(
                                "{}    ·    {} – {}",
                                s(&e["name"]),
                                fmt(s(&e["start"]), false),
                                fmt(s(&e["end"]), false)
                            ),
                            2,
                            format!("event:{}", s(&e["id"])),
                        );
                        y += 52
                    }
                    y += 24
                }
                (2, 2) | (1, 5) => {
                    c.card(y, 192);
                    c.title(y + 29, "tune", title);
                    for (j, (a, b)) in [
                        ("بداية الدوام", full(s(&cfg["start"]))),
                        ("نهاية الدوام", full(s(&cfg["end"]))),
                        ("المحافظة", s(&cfg["province"]).into()),
                    ]
                    .iter()
                    .enumerate()
                    {
                        c.rt(232, y + 62 + j as i32 * 26, 126, a, 13, false, c.muted);
                        c.rt(26, y + 62 + j as i32 * 26, 199, b, 13, true, c.ink)
                    }
                    c.btn(
                        26,
                        y + 135,
                        338,
                        42,
                        "edit",
                        "تعديل إعدادات الدوام",
                        2,
                        "settings",
                    );
                    y += 204
                }
                (_, 2) => y += self.paper_card(c, y) + 12,
                (1, 3) => {
                    let max = self
                        .list
                        .iter()
                        .map(|l| n(&l["chapter"]))
                        .max()
                        .unwrap_or(1);
                    c.card(y, 65 + max as i32 * 52);
                    c.title(y + 30, "book", title);
                    y += 56;
                    for h in 1..=max {
                        let rows: Vec<_> = self
                            .table
                            .rows
                            .iter()
                            .filter(|r| n(&self.list[r.topic]["chapter"]) == h)
                            .collect();
                        if rows.is_empty() {
                            continue;
                        }
                        let done = rows.iter().filter(|r| r.done).count();
                        c.rt(
                            100,
                            y + 13,
                            259,
                            s(&self.list[rows[0].topic]["chapterName"]),
                            13,
                            true,
                            c.ink,
                        );
                        c.mid(
                            28,
                            y + 13,
                            72,
                            ar(format!("{done} / {}", rows.len())),
                            12,
                            false,
                            c.accent,
                        );
                        c.bx(26, y + 31, 338, 6, 3, c.soft, "");
                        c.bx(
                            364 - (338 * done / rows.len()) as i32,
                            y + 31,
                            (338 * done / rows.len()) as i32,
                            6,
                            3,
                            c.base,
                            "",
                        );
                        c.hit(26, y, 338, 48, format!("chapter:{h}"), "الفصل");
                        y += 52
                    }
                    y += 21
                }
                (0, 3) | (1, 4) => {
                    c.card(y, 87);
                    c.bx(302, y + 15, 57, 57, 29, c.soft, c.line);
                    c.mid(
                        302,
                        y + 44,
                        57,
                        ar(format!("{}٪", (100 * count + full_count / 2) / full_count)),
                        14,
                        true,
                        c.accent,
                    );
                    c.rt(138, y + 31, 151, title, 15, true, c.ink);
                    c.rt(
                        138,
                        y + 56,
                        151,
                        ar(format!("{count} من {full_count} حصة")),
                        13,
                        false,
                        c.muted,
                    );
                    c.btn(26, y + 23, 94, 41, "cal", "التقويم", 2, "nav:2");
                    y += 99
                }
                _ => {
                    let late: Vec<_> = self
                        .table
                        .rows
                        .iter()
                        .filter(|r| {
                            !r.done && (r.day.is_empty() || r.day.as_str() < self.reference())
                        })
                        .collect();
                    if late.is_empty() {
                        continue;
                    }
                    c.card(y, 66 + late.len().min(3) as i32 * 49);
                    c.title(y + 29, "clock", title);
                    c.btn(24, y + 9, 89, 37, "list", ar(late.len()), 2, "late");
                    y += 53;
                    for r in late.iter().take(3) {
                        c.btn(
                            24,
                            y,
                            342,
                            43,
                            "cal",
                            format!(
                                "{}  ·  {}",
                                s(&self.list[r.topic]["title"]),
                                fmt(&r.day, false)
                            ),
                            2,
                            format!("when:{}", r.key),
                        );
                        y += 49
                    }
                    y += 25
                }
            }
        }
        c.height = y + 22
    }
    fn hero(&self, c: &mut Canvas, y: i32) {
        let day = self.page == 0;
        let annual = self.page == 1;
        let h = if day { 193 } else { 114 };
        let l = self.lesson();
        c.card(y, h + if self.page == 2 { 76 } else { 49 });
        c.img(
            12,
            y,
            366,
            h,
            format!("{}-{}.png", c.hue, if day { "art" } else { "grid" }),
            "",
            19,
        );
        let t = y + if day { 13 } else { 63 };
        c.bx(153, t, 211, 36, 12, "#24ffffff", "#60ffffff");
        c.icon(345, t + 18, 19, "cap", GOLD);
        c.mid(182, t + 18, 150, grade(self.g()), 12, true, W);
        c.icon(171, t + 18, 16, "down", W);
        c.hit(153, t, 211, 36, "grade", "اختر الصف الدراسي");
        if day {
            let marked = arr(&self.plan()["bookmarks"]).contains(&l["id"]);
            c.bx(26, y + 14, 35, 35, 12, "#1cffffff", "#67ffffff");
            c.ib(
                43,
                y + 31,
                "bookmark",
                if marked { GOLD } else { W },
                "mark",
                "حفظ في المفضلة",
            );
            let title = s(&l["title"]);
            let long = title.chars().count() > 22;
            if long {
                let words = wrap(title, 23);
                for (i, t) in words.iter().take(2).enumerate() {
                    c.rt(139, y + 62 + 24 * i as i32, 225, t, 17, true, W)
                }
            } else {
                c.rt(141, y + 79, 223, title, 21, true, W)
            }
            let r = if l["kind"] == "درس" {
                format!("الدرس {}", ar(n(&l["lesson"])))
            } else {
                s(&l["kind"]).into()
            };
            let page = if l["id"] == "6.1.3" {
                " · ص ١٤ – ١٦".into()
            } else if n(&l["book"]) > 0 {
                format!(" · ص {}", ar(n(&l["book"])))
            } else {
                String::new()
            };
            c.rt(
                140,
                y + 109,
                224,
                format!("{} • {r}{page}", s(&l["chapterName"])),
                11,
                false,
                W,
            );
            c.btn(231, y + 137, 133, 41, "search", "تغيير الدرس", 3, "pick");
            c.bx(26, y + 137, 130, 41, 13, "#19ffffff", "#52ffffff");
            c.ib(137, y + 157, "right", W, "prev", "الموضوع السابق");
            c.ib(45, y + 157, "left", W, "next", "الموضوع التالي");
            c.mid(
                63,
                y + 157,
                56,
                ar(format!("{} من {}", self.at + 1, self.list.len())),
                13,
                true,
                W,
            );
            c.hit(64, y + 137, 54, 41, "jump", "الانتقال إلى موضوع");
            let w = (366 * (self.at + 1) / self.list.len()) as i32;
            c.bx(378 - w, y + 190, w, 3, 0, GOLD, "");
        } else {
            c.rt(112, y + 30, 252, NAV[self.page], 22, true, W);
            c.btn(26, y + 13, 35, 36, "tune", "", 4, "settings");
            if annual {
                c.btn(68, y + 13, 35, 36, "expand", "", 4, "magnify");
                let cfg = &self.plan()["config"];
                c.mid(
                    20,
                    t + 18,
                    100,
                    ar(format!(
                        "{} – {}",
                        date(s(&cfg["start"])).year(),
                        date(s(&cfg["end"])).year()
                    )),
                    12,
                    false,
                    W,
                )
            } else {
                c.btn(26, t, 108, 37, "plus", "إضافة فترة", 3, "event");
                c.bx(22, y + 124, 346, 55, 12, c.card, c.line);
                for i in 0..2 {
                    c.btn(
                        198 - 170 * i as i32,
                        y + 130,
                        164,
                        43,
                        if i == 0 { "book" } else { "year" },
                        if i == 0 {
                            "مواعيد اليومية"
                        } else {
                            "مواعيد السنوية"
                        },
                        if self.scope == i { 2 } else { 0 },
                        format!("switch:{i}"),
                    )
                }
                return;
            }
        }
        let b = y + h + 24;
        for (x, text, icon, a) in [
            (200, "حفظ الخطة", "download", "save"),
            (17, "طباعة الخطة", "print", "print"),
        ] {
            c.icon(x + 136, b, 18, icon, c.accent);
            c.mid(x + 39, b, 86, text, 13, true, c.accent);
            c.icon(x + 29, b, 15, "down", c.accent);
            c.hit(x, b - 23, 174, 46, a, text)
        }
        c.bx(195, b - 9, 1, 19, 0, c.line, "")
    }
    fn times(&self, c: &mut Canvas, y: i32) -> i32 {
        let folded = self.db["ui"]["fold"] == true;
        let h = if folded { 93 } else { 279 };
        c.card(y, h);
        c.title(y + 29, "cal", "مواعيد الدرس");
        c.btn(61, y + 13, 83, 32, "list", "الأسبوع", 2, "week");
        c.ib(
            41,
            y + 29,
            if folded { "down" } else { "up" },
            c.accent,
            "fold",
            "مواعيد الدرس",
        );
        if !folded {
            let t = &self.week;
            let end = shift(t, 6);
            let range = format!(
                "{} – {}",
                if date(t).month() == date(&end).month() {
                    ar(date(t).day())
                } else {
                    fmt(t, false)
                },
                fmt(&end, true)
            );
            c.ib(346, y + 61, "right", c.muted, "week-", "الأسبوع السابق");
            c.mid(65, y + 61, 260, range, 12, false, c.muted);
            c.hit(90, y + 46, 210, 30, "week", "الأسبوع");
            c.ib(44, y + 61, "left", c.muted, "week+", "الأسبوع التالي");
            for (i, label) in ["أحد", "اثنين", "ثلاثاء", "أربعاء", "خميس", "جمعة", "سبت"]
                .iter()
                .enumerate()
            {
                let day = shift(t, i as i64);
                let x = 319 - i as i32 * 49;
                let active = self.selected == day;
                let r = self.table.rows.iter().find(|r| r.day == day);
                let fg = if active {
                    W
                } else if r.is_some() {
                    c.ink
                } else {
                    c.muted
                };
                c.bx(
                    x,
                    y + 79,
                    45,
                    55,
                    12,
                    if active { c.base } else { c.soft },
                    "",
                );
                c.mid(x, y + 92, 45, label, 11, false, fg);
                c.mid(x, y + 111, 45, ar(date(&day).day()), 14, true, fg);
                if let Some(r) = r {
                    c.bx(
                        x + 20,
                        y + 123,
                        5,
                        5,
                        3,
                        if r.done {
                            "#16b484"
                        } else if active {
                            GOLD
                        } else {
                            c.accent
                        },
                        "",
                    )
                }
                c.hit(x, y + 79, 45, 55, format!("date:{day}"), label)
            }
            let l = self.lesson();
            for i in 1..=if single(l) { 1 } else { 2 } {
                let r = self.row(i);
                let (x, w) = if single(l) {
                    (26, 338)
                } else if i == 1 {
                    (199, 165)
                } else {
                    (26, 165)
                };
                let (status, bg, fg) = if r.done {
                    ("منجزة", "#e1f7ed", "#08644d")
                } else if r.day == self.reference() {
                    ("اليوم", "#fff5d3", "#905606")
                } else if r.day.is_empty() || r.day.as_str() < self.reference() {
                    (
                        if r.day.is_empty() {
                            "بلا موعد"
                        } else {
                            "متأخرة"
                        },
                        "#feeced",
                        "#a12a48",
                    )
                } else {
                    ("مجدولة", c.soft, c.accent)
                };
                c.bx(x, y + 144, w, 85, 12, if c.night { c.soft } else { bg }, "");
                let fg = if c.night { c.accent } else { fg };
                c.rt(x + 57, y + 160, w - 66, session(i, l), 12, true, c.ink);
                c.mid(x + 5, y + 160, 44, status, 10, true, fg);
                c.bx(x + 49, y + 158, 5, 5, 3, fg, "");
                c.rt(
                    x + 10,
                    y + 180,
                    w - 20,
                    if r.day.is_empty() {
                        status.into()
                    } else {
                        format!("{}، {}", WEEK[wd(&r.day)], fmt(&r.day, false))
                    },
                    11,
                    false,
                    fg,
                );
                c.hit(x, y + 144, w, 52, format!("when:{}", r.key), session(i, l));
                c.bx(x + 10, y + 196, w - 20, 1, 0, "#200d1831", "");
                let label = if r.done {
                    "إلغاء الإنجاز"
                } else {
                    "تسجيل الإنجاز"
                };
                c.mid(x + 8, y + 212, w - 36, label, 11, false, fg);
                c.icon(x + w / 2 + 45, y + 212, 15, "check", fg);
                c.hit(x, y + 196, w, 33, format!("done:{}", r.key), label)
            }
        }
        c.icon(354, y + h - 26, 17, "tune", c.accent);
        c.rt(211, y + h - 26, 126, "بداية الدوام", 12, false, c.muted);
        c.mid(
            48,
            y + h - 26,
            137,
            full(s(&self.plan()["config"]["start"])),
            11,
            false,
            c.ink,
        );
        c.icon(34, y + h - 26, 15, "left", c.accent);
        c.hit(26, y + h - 45, 338, 40, "settings", "بداية الدوام");
        h
    }
}
pub fn wrap(t: &str, max: usize) -> Vec<String> {
    let mut out = vec![];
    for line in t.lines() {
        let mut buf = String::new();
        for word in line.split_whitespace() {
            if !buf.is_empty() && buf.chars().count() + 1 + word.chars().count() > max {
                out.push(std::mem::take(&mut buf))
            }
            if !buf.is_empty() {
                buf.push(' ')
            }
            buf.push_str(word)
        }
        out.push(buf)
    }
    out
}
