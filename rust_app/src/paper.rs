use super::*;
use chrono::Datelike;
use std::collections::BTreeMap;

fn field(
    c: &mut Canvas,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    txt: &str,
    b: bool,
    ink: &str,
    fill: &str,
    line: &str,
) {
    c.bx(x, y, w, h, 0, fill, line);
    c.mid(x + 4, y + h / 2, w - 8, txt, 10, b, ink);
}
impl App {
    pub(super) fn sheet(&self, design: usize, topic: usize, mode: usize) -> Vec<V> {
        let p = &papers()[design];
        let id = s(&p["id"]);
        let colors = &p["colors"];
        let main = s(&colors[0]);
        let deep = s(&colors[1]);
        let fill = s(&colors[3]);
        let light = s(&colors[4]);
        let line = s(&colors[5]);
        let ink = "#222321";
        let l = self.list[topic];
        let state = self.state();
        let plan = self.plan();
        let g = grade(self.g());
        let full = p["full"] == true;
        let ill = p["illustrated"] == true;
        let annual = self.annual();
        let mut pages = vec![];
        let limit = if full { 786 } else { 817 };
        let header = |index: usize| {
            let mut c = Canvas::new(&V::Null, false);
            c.bx(0, 0, 595, 842, 0, W, "");
            let h = if full {
                86
            } else if ill {
                if annual {
                    80
                } else {
                    58
                }
            } else if annual {
                39
            } else {
                18
            };
            let suf = if annual && p["cover"] == true {
                "cover"
            } else {
                "top"
            };
            c.img(0, 0, 595, h, format!("{id}-{suf}.webp"), "", 0);
            if p["bottom"] == true {
                let h = if full { 53 } else { 21 };
                c.img(0, 842 - h, 595, h, format!("{id}-bottom.webp"), "", 0)
            } else {
                c.bx(0, 839, 595, 3, 0, main, "")
            }
            c.mid(
                11,
                if full { 821 } else { 832 },
                573,
                ar(index),
                9,
                true,
                if full { W } else { main },
            );
            let mut y;
            if annual {
                if !ill && !full {
                    c.bx(0, 39, 595, 66, 0, light, "")
                }
                y = if full {
                    140
                } else if ill {
                    81
                } else {
                    106
                };
                c.mid(
                    86,
                    y - 52,
                    423,
                    "الخطة السنوية لمادة الرياضيات",
                    16,
                    true,
                    deep,
                );
                c.mid(100, y - 25, 395, &g, 13, true, main);
                if !s(&state["teacher"]).is_empty() || !s(&state["school"]).is_empty() {
                    field(
                        &mut c,
                        0,
                        y,
                        595,
                        22,
                        &format!(
                            "المعلّم   /   {}      {}",
                            s(&state["teacher"]),
                            s(&state["school"])
                        ),
                        true,
                        main,
                        light,
                        line,
                    );
                    y += 22
                }
                for (i, (x, w)) in [(527, 68), (431, 96), (328, 103), (0, 328)]
                    .iter()
                    .enumerate()
                {
                    field(
                        &mut c,
                        *x,
                        y,
                        *w,
                        25,
                        ["الشهر", "الأسبوع", "الفصل", "فقرات الخطة"][i],
                        true,
                        W,
                        main,
                        line,
                    )
                }
                y += 25;
            } else {
                let base = if ill { 0 } else { h };
                let a = if ill { 125 } else { 10 };
                let w = 595 - 2 * a;
                c.mid(
                    a,
                    base + 15,
                    w,
                    if index == 1 {
                        "الخطة اليومية لمادة الرياضيات"
                    } else {
                        "الخطة اليومية لمادة الرياضيات  /  تابع"
                    },
                    13,
                    true,
                    deep,
                );
                c.mid(
                    a,
                    base + 37,
                    w,
                    format!("موضوع الدرس  /  {}", s(&l["title"])),
                    14,
                    true,
                    main,
                );
                let style = &plan["edits"][s(&l["id"])]["style"];
                let style = if style.is_string() {
                    s(style)
                } else {
                    s(&book()["content"]["lessons"][s(&l["id"])]["default"])
                };
                let mut meta = vec![
                    s(&book()["content"]["models"][style]).to_string(),
                    s(&l["chapterName"]).to_string(),
                ];
                if index == 1 {
                    meta.push(format!(
                        "المعلم  {}",
                        if s(&state["teacher"]).is_empty() {
                            "ــــــــــ"
                        } else {
                            s(&state["teacher"])
                        }
                    ));
                    meta.push(s(&state["school"]).into());
                    if n(&l["book"]) > 0 {
                        meta.push(format!(
                            "صفحات الكتاب  {}",
                            if l["id"] == "6.1.3" {
                                "١٤ إلى ١٦".into()
                            } else {
                                ar(n(&l["book"]))
                            }
                        ))
                    }
                    if n(&l["record"]) > 0 {
                        meta.push(format!("صفحة السجل  {}", ar(n(&l["record"]))))
                    }
                }
                c.mid(12, base + 64, 571, meta.join("     "), 9, false, main);
                y = base + 76;
            }
            (c, y)
        };
        let (mut c, mut y) = header(1);
        macro_rules! space {
            ($h:expr) => {
                if y + $h > limit {
                    pages.push(V::Array(c.ops));
                    (c, y) = header(pages.len() + 1);
                }
            };
        }
        if annual {
            let cfg = &plan["config"];
            let mut weeks: BTreeMap<String, Vec<String>> = BTreeMap::new();
            let mut k = String::new();
            for i in 0..=370 {
                let d = shift(s(&cfg["start"]), i);
                if d.as_str() > s(&cfg["end"]) {
                    break;
                }
                if i == 0 || wd(&d) == 0 || date(&d).day() == 1 {
                    k = d.clone()
                }
                weeks.entry(k.clone()).or_default().push(d)
            }
            let mut index = 0;
            let mut oldmonth = 0;
            for (k, days) in weeks {
                let m = date(&k).month() as usize;
                if oldmonth != m {
                    index = 0;
                    oldmonth = m
                }
                index += 1;
                let mut subjects = vec![];
                let mut topics = std::collections::HashSet::new();
                let mut chapters = vec![];
                for day in &days {
                    for row in self.table.rows.iter().filter(|r| &r.day == day) {
                        let a = self.list[row.topic];
                        let chap = s(&a["chapterName"]);
                        if !chapters.contains(&chap) {
                            chapters.push(chap)
                        }
                        // Keep both sessions in the schedule but print the lesson once per week.
                        if topics.insert(row.topic) {
                            subjects.push(s(&a["title"]).to_owned())
                        }
                    }
                    if arr(&cfg["days"]).iter().any(|v| n(v) == wd(day)) {
                        for e in &self.table.events {
                            if s(&e["start"]) <= day.as_str() && day.as_str() <= s(&e["end"]) {
                                let v = s(&e["name"]).to_owned();
                                if !subjects.contains(&v) {
                                    subjects.push(v)
                                }
                            }
                        }
                    }
                }
                if subjects.is_empty() {
                    subjects.push("احتياط".to_owned())
                }
                let lines = wrap(&chapters.join(" · "), 17);
                let h = 38
                    .max(subjects.len() as i32 * 16 + 8)
                    .max(lines.len() as i32 * 12 + 8);
                space!(h);
                let bg = if index % 2 == 0 { W } else { light };
                for (x, w) in [(527, 68), (431, 96), (328, 103), (0, 328)] {
                    c.bx(x, y, w, h, 0, if x == 527 { fill } else { bg }, line)
                }
                c.mid(530, y + h / 2, 62, MONTH[m], 11, true, deep);
                c.mid(
                    434,
                    y + h / 2 - 8,
                    90,
                    format!("الأسبوع {}", GR[index.min(6)]),
                    10,
                    true,
                    deep,
                );
                c.mid(
                    434,
                    y + h / 2 + 8,
                    90,
                    format!(
                        "{} – {}",
                        ar(date(&k).day()),
                        fmt(days.last().unwrap(), false)
                    ),
                    9,
                    false,
                    main,
                );
                for (i, v) in lines.iter().enumerate() {
                    c.mid(
                        332,
                        y + h / 2 + 12 * i as i32 - 6 * (lines.len() as i32 - 1),
                        95,
                        v,
                        10,
                        true,
                        deep,
                    )
                }
                for (i, v) in subjects.iter().enumerate() {
                    c.rt(
                        6,
                        y + (h - 16 * subjects.len() as i32) / 2 + 8 + i as i32 * 16,
                        316,
                        v,
                        11,
                        false,
                        ink,
                    )
                }
                y += h;
            }
            let mut pending = std::collections::HashSet::new();
            for r in self
                .table
                .rows
                .iter()
                .filter(|r| r.day.is_empty() && pending.insert(r.topic))
            {
                space!(22);
                field(
                    &mut c,
                    0,
                    y,
                    595,
                    22,
                    &format!("غير مجدولة   /   {}", s(&self.list[r.topic]["title"])),
                    true,
                    deep,
                    light,
                    line,
                );
                y += 22
            }
        } else {
            let rows = parts(plan, l);
            let mut teach = false;
            let mut practice = false;
            for i in 1..=if single(l) { 1 } else { 2 } {
                space!(76);
                let date = self
                    .table
                    .rows
                    .iter()
                    .find(|r| r.topic == topic && r.i == i)
                    .map(|r| r.day.as_str())
                    .unwrap_or("");
                let mut fields = vec![];
                if mode != 1 {
                    fields.push((
                        "اليوم",
                        if mode == 0 && !date.is_empty() {
                            WEEK[wd(date)].to_string()
                        } else {
                            String::new()
                        },
                        82,
                    ));
                    fields.push((
                        "التاريخ",
                        if mode == 0 && !date.is_empty() {
                            fmt(date, true)
                        } else {
                            String::new()
                        },
                        108,
                    ))
                }
                fields.push((
                    "الصف / الشعبة",
                    format!(
                        "{}  /  {}",
                        g,
                        if s(&state["group"]).is_empty() {
                            "ــــ"
                        } else {
                            s(&state["group"])
                        }
                    ),
                    if mode == 1 { 232 } else { 144 },
                ));
                fields.push((
                    "الفصل / الدرس",
                    format!(
                        "{}  /  {}",
                        ar(n(&l["chapter"])),
                        if n(&l["lesson"]) > 0 {
                            ar(n(&l["lesson"]))
                        } else {
                            s(&l["kind"]).into()
                        }
                    ),
                    if mode == 1 { 210 } else { 167 },
                ));
                fields.push((
                    "الحصة",
                    session(i, l).into(),
                    if mode == 1 { 153 } else { 94 },
                ));
                let mut x = 595;
                for (name, val, w) in fields {
                    x -= w;
                    field(&mut c, x, y, w, 19, name, true, deep, fill, line);
                    field(
                        &mut c,
                        x,
                        y + 19,
                        w,
                        19,
                        &val,
                        name == "الحصة",
                        main,
                        W,
                        line,
                    )
                }
                y += 38;
                let mut list: Vec<_> = rows
                    .iter()
                    .filter(|r| r["hidden"] != true && n(&r["s"]) == i)
                    .collect();
                if i == 1
                    && list.len() >= 4
                    && (0..4).all(|j| {
                        list[j]["id"] == PARTS[j]
                            && list[j]["modified"] != true
                            && s(&list[j]["text"]).chars().count() < 62
                            && list[j]["fmt"]["scale"].as_f64().unwrap_or(1.) == 1.
                    })
                {
                    for j in [0, 1] {
                        for a in [0, 1] {
                            let r = list[j + a * 2];
                            field(
                                &mut c,
                                297 - 297 * a as i32,
                                y,
                                298,
                                20,
                                &format!("{}  /  {}", s(&r["title"]), s(&r["text"])),
                                r["fmt"]["bold"] == true,
                                ink,
                                light,
                                line,
                            )
                        }
                        y += 20
                    }
                    list.drain(0..4);
                }
                for r in list {
                    let id = s(&r["id"]);
                    let name = s(&r["title"]);
                    let head = match id {
                        "warm" => (1, name),
                        "assess" => (4, name),
                        "extend" => (5, name),
                        "learn" | "example" | "check" | "talk" | "reteach" | "home" if !teach => {
                            teach = true;
                            (2, "التدريس (الشرح والتفسير)")
                        }
                        _ if !practice
                            && (i == 2
                                || single(l)
                                    && ["review", "recover", "solve", "think"].contains(&id)) =>
                        {
                            practice = true;
                            (3, "التدريب")
                        }
                        _ => (0, ""),
                    };
                    let special = matches!(head.0, 1 | 4 | 5);
                    let fmt = &r["fmt"];
                    let size =
                        (10. * fmt["scale"].as_f64().unwrap_or(1.).clamp(0.9, 1.3)).round() as i32;
                    let width = if special { 573 } else { 465 };
                    let fig = s(&r["figure"]);
                    let dims = &book()["figSizes"][fig];
                    let fw = n(&dims[0]).max(1) as i32;
                    let fh = n(&dims[1]).max(1) as i32;
                    let img_h = (width * fh / fw).min(160).min(fh * 7 / 10).max(1);
                    let img_w = fw * img_h / fh;
                    let lines = if !dims.is_null() {
                        vec![String::new()]
                    } else {
                        wrap(
                            if s(&r["text"]).is_empty() {
                                "……………………"
                            } else {
                                s(&r["text"])
                            },
                            (width * 17 / (size * 10)) as usize,
                        )
                    };
                    for (j, group) in lines.chunks(22).enumerate() {
                        let h = if dims.is_null() {
                            (size + 4) * group.len() as i32 + 5
                        } else {
                            img_h + 6
                        };
                        let show = head.0 > 0 && j == 0;
                        space!(h + if show { 23 } else { 0 });
                        if show {
                            c.bx(0, y + 2, 595, 19, 0, fill, "");
                            c.bx(572, y + 2, 18, 18, 9, main, "");
                            c.mid(572, y + 11, 18, ar(head.0), 10, true, W);
                            c.rt(6, y + 11, 561, head.1, 11, true, main);
                            y += 23
                        }
                        if matches!(id, "ex1" | "ex2" | "example") {
                            c.bx(0, y, 595, h, 0, light, "")
                        }
                        if !special {
                            c.rt(478, y + 10, 106, name, 10, true, main)
                        }
                        if !dims.is_null() {
                            c.img(
                                11 + width - img_w,
                                y + 3,
                                img_w,
                                img_h,
                                format!("{fig}.webp"),
                                "",
                                0,
                            )
                        } else {
                            for (t, v) in group.iter().enumerate() {
                                let t = y + 3 + (size + 4) * t as i32 + (size + 4) / 2;
                                c.txt(
                                    11,
                                    t,
                                    width,
                                    v,
                                    size,
                                    fmt["bold"] == true,
                                    match s(&fmt["color"]) {
                                        "teal" => "#087668",
                                        "navy" => "#1a5483",
                                        "brick" => "#ba543a",
                                        _ => ink,
                                    },
                                    fmt["align"] != "center",
                                );
                                if fmt["underline"] == true {
                                    c.bx(11, t + size / 2 + 1, width, 1, 0, ink, "")
                                }
                            }
                        }
                        y += h
                    }
                }
            }
        }
        pages.push(V::Array(c.ops));
        pages
    }
    pub(super) fn paper_card(&self, c: &mut Canvas, y: i32) -> i32 {
        let year = self.annual();
        let weeks = if year { 53 } else { 0 };
        if self.edit {
            return self.editor(c, y);
        }
        let pages = self.sheet(self.design(), self.at, 0);
        let j = self.leaf.min(pages.len() - 1);
        let h = 697 + weeks;
        c.card(y, h);
        c.icon(
            354,
            y + 30,
            19,
            if year { "year" } else { "note" },
            c.accent,
        );
        c.rt(
            193,
            y + 30,
            144,
            if year {
                "ورقة الخطة السنوية"
            } else {
                "ورقة الخطة اليومية"
            },
            15,
            true,
            c.ink,
        );
        c.btn(24, y + 11, 119, 39, "pen", "تعديل الخطة", 1, "write");
        c.btn(150, y + 11, 38, 39, "focus", "", 2, "focus");
        if year {
            c.ib(353, y + 86, "right", c.muted, "months-", "الأشهر السابقة");
            let first = date(s(&self.plan()["config"]["start"]));
            let m = n(&self.db["ui"]["monthStrip"]);
            for i in 0..3 {
                let month = (first.month0() as usize + m + i) % 12 + 1;
                c.btn(
                    243 - i as i32 * 92,
                    y + 69,
                    87,
                    35,
                    "",
                    MONTH[month],
                    0,
                    format!("tomonth:{month}"),
                )
            }
            c.ib(36, y + 86, "left", c.muted, "months+", "الأشهر التالية")
        }
        let t = y + weeks;
        c.bx(13, t + 60, 364, 507, 0, c.bg, "");
        c.ops.push(json!(["p", 22, t + 70, 345, pages[j]]));
        c.hit(22, t + 70, 345, 488, "magnify", "تكبير");
        let a = t + 589;
        c.ib(345, a, "right", c.accent, "leaf-", "السابق");
        c.ib(105, a, "left", c.accent, "leaf+", "التالي");
        c.ib(47, a, "expand", c.accent, "magnify", "تكبير");
        c.mid(
            127,
            a - 8,
            194,
            if year {
                ar(format!("الصفحة {} من {}", j + 1, pages.len()))
            } else {
                ar(format!("الموضوع {} من {}", self.at + 1, self.list.len()))
            },
            13,
            true,
            c.ink,
        );
        c.mid(
            127,
            a + 11,
            194,
            if year {
                grade(self.g())
            } else {
                format!("الفصل {}", ar(n(&self.lesson()["chapter"])))
            },
            11,
            false,
            c.muted,
        );
        c.hit(
            127,
            a - 23,
            194,
            46,
            if year { "magnify" } else { "jump" },
            "انتقال",
        );
        let p = &papers()[self.design()];
        c.bx(25, t + 620, 340, 62, 14, c.soft, "");
        c.icon(338, t + 651, 26, "palette", c.accent);
        c.rt(78, t + 637, 228, "تصميم الورقة", 12, false, c.muted);
        c.rt(78, t + 660, 228, s(&p["name"]), 14, true, c.ink);
        c.icon(49, t + 651, 19, "left", c.accent);
        c.hit(25, t + 620, 340, 62, "gallery", "تصميم الورقة");
        h
    }
}
