use super::*;
use chrono::Datelike;
impl App {
    pub(super) fn calendar(&self, c: &mut Canvas, y: i32) -> i32 {
        let main = self.page == 2;
        let weekly = main && self.weekly;
        let d = date(&self.selected);
        let first = d.with_day(1).unwrap().to_string();
        let offset = wd(&first) as i32;
        let mut num = 31;
        while d.with_day(num).is_none() {
            num -= 1
        }
        let weeks = if weekly {
            1
        } else {
            (num as i32 + offset + 6) / 7
        };
        let h = if main {
            264 + 47 * weeks
        } else {
            154 + 47 * weeks
        };
        c.card(y, h);
        if main {
            c.bx(26, y + 13, 338, 47, 12, c.bg, "");
            for (j, (name, ic)) in [("شهري", "cal"), ("أسبوعي", "list")].iter().enumerate()
            {
                c.btn(
                    198 - j as i32 * 168,
                    y + 17,
                    163,
                    40,
                    ic,
                    name,
                    if (j == 1) == weekly { 0 } else { 2 },
                    format!("calmode:{j}"),
                )
            }
        } else {
            c.title(y + 30, "cal", "التقويم المصغّر");
            c.ib(45, y + 30, "plus", c.accent, "event", "إضافة فترة")
        }
        c.ib(350, y + 94, "right", c.muted, "month-", "السابق");
        c.rt(
            121,
            y + 94,
            210,
            if weekly {
                format!(
                    "{} – {}",
                    fmt(&sunday(&self.selected), false),
                    fmt(&shift(&sunday(&self.selected), 6), true)
                )
            } else {
                month(&self.selected)
            },
            14,
            true,
            c.ink,
        );
        c.ib(106, y + 94, "left", c.muted, "month+", "التالي");
        c.btn(
            22,
            y + 76,
            66,
            36,
            "clock",
            if main { "اليوم" } else { "التقويم" },
            0,
            if main { "today" } else { "nav:2" },
        );
        for i in 0..7 {
            c.mid(
                317 - i * 48,
                y + 134,
                46,
                WEEK[i as usize],
                10,
                false,
                c.muted,
            )
        }
        for j in 0..if weekly { 7 } else { num as i32 } {
            let day = if weekly {
                shift(&sunday(&self.selected), j as i64)
            } else {
                shift(&first, j as i64)
            };
            let idx = if weekly { j } else { j + offset };
            let x = 317 - idx % 7 * 48;
            let t = y + 153 + idx / 7 * 47;
            let eg = self
                .table
                .events
                .iter()
                .find(|e| s(&e["start"]) <= day.as_str() && day.as_str() <= s(&e["end"]));
            let rows: Vec<_> = self.table.rows.iter().filter(|r| r.day == day).collect();
            let (bg, fg) = if c.night {
                (c.soft, c.accent)
            } else if let Some(e) = eg {
                match s(&e["type"]) {
                    "review" => ("#fff4db", "#c77717"),
                    "final" | "midterm" | "exam" => ("#e3f6ff", "#046e9d"),
                    _ => ("#ffecef", "#b7234c"),
                }
            } else if rows.is_empty() {
                (c.bg, c.muted)
            } else if rows.iter().all(|r| r.done) {
                ("#e3f7ef", "#15755b")
            } else if day.as_str() < self.reference() {
                ("#fff0de", "#ab4b22")
            } else {
                (c.soft, c.accent)
            };
            c.bx(
                x,
                t,
                44,
                43,
                10,
                bg,
                if day == self.selected {
                    c.accent
                } else if day == self.reference() {
                    GOLD
                } else {
                    ""
                },
            );
            let amount = rows.len() + usize::from(eg.is_some());
            c.mid(
                x,
                t + if amount == 0 { 21 } else { 15 },
                44,
                ar(date(&day).day()),
                14,
                true,
                fg,
            );
            if amount > 0 {
                c.bx(x + 13, t + 25, 18, 15, 8, c.card, "");
                c.mid(x + 13, t + 32, 18, ar(amount), 10, true, fg)
            }
            c.hit(x, t, 44, 43, format!("date:{day}"), &full(&day))
        }
        if main {
            let b = y + 160 + weeks * 47;
            for (i, (name, col)) in [
                ("منجزة", "#058066"),
                ("متأخرة", "#ce5b2a"),
                ("عطلة", "#ba374d"),
                ("امتحان", "#1375ae"),
                ("مراجعة", "#c88d00"),
                ("اليوم", "#f1b240"),
            ]
            .iter()
            .enumerate()
            {
                let x = 309 - i as i32 * 55;
                c.bx(x + 44, b + 8, 7, 7, 4, col, "");
                c.mid(x, b + 12, 44, name, 10, false, c.ink)
            }
            c.mid(
                26,
                b + 50,
                338,
                "اضغط على يوم لعرض تفاصيله. يشير الرقم الصغير إلى عدد",
                12,
                false,
                c.muted,
            );
            c.mid(
                26,
                b + 72,
                338,
                "الحصص والفترات في اليوم.",
                12,
                false,
                c.muted,
            )
        }
        h
    }
}
