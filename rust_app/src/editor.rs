use super::*;
impl App {
    pub(super) fn editor(&self, c: &mut Canvas, y: i32) -> i32 {
        let annual = self.annual();
        let list = parts(self.plan(), self.lesson());
        let height = if annual {
            119 + self.table.rows.len() as i32 * 54
        } else {
            224 + list.len() as i32 * 82
        };
        c.card(y, height);
        c.icon(354, y + 30, 20, "edit", c.accent);
        c.rt(
            152,
            y + 30,
            182,
            if annual {
                "محرّر الخطة السنوية"
            } else {
                "محرّر الخطة اليومية"
            },
            15,
            true,
            c.ink,
        );
        c.btn(22, y + 10, 125, 40, "eye", "العودة للورقة", 1, "read");
        if annual {
            c.btn(26, y + 59, 338, 41, "tune", "إعدادات الدوام", 2, "settings");
            for (i, r) in self.table.rows.iter().enumerate() {
                c.btn(
                    25,
                    y + 110 + i as i32 * 54,
                    340,
                    46,
                    "pen",
                    format!(
                        "{}   ·   {}  ·  {}",
                        s(&self.list[r.topic]["title"]),
                        session(r.i, self.list[r.topic]),
                        fmt(&r.day, false)
                    ),
                    if r.done { 2 } else { 0 },
                    format!("when:{}", r.key),
                );
            }
        } else {
            c.ib(344, y + 79, "undo", c.accent, "undo", "تراجع");
            c.ib(302, y + 79, "redo", c.accent, "redo", "إعادة");
            c.mid(134, y + 79, 142, "حُفظ تلقائيًا", 12, false, c.muted);
            c.btn(26, y + 60, 100, 38, "eye", "معاينة", 2, "magnify");
            let y = y + 48;
            let style = &self.plan()["edits"][s(&self.lesson()["id"])]["style"];
            for (i, k) in ["explain", "explore", "verify"].iter().enumerate() {
                c.btn(
                    258 - i as i32 * 117,
                    y + 60,
                    109,
                    40,
                    "",
                    s(&book()["content"]["models"][k]),
                    if style == k
                        || style.is_null()
                            && book()["content"]["lessons"][s(&self.lesson()["id"])]["default"]
                                == *k
                    {
                        1
                    } else {
                        0
                    },
                    format!("style:{k}"),
                )
            }
            c.btn(196, y + 109, 168, 40, "plus", "إضافة فقرة", 2, "add");
            c.btn(26, y + 109, 162, 40, "undo", "استعادة الأصل", 0, "reset");
            for (i, r) in list.iter().enumerate() {
                let t = y + 162 + i as i32 * 82;
                c.bx(23, t, 344, 75, 13, c.soft, "");
                c.rt(142, t + 20, 209, s(&r["title"]), 14, true, c.accent);
                c.rt(
                    32,
                    t + 52,
                    320,
                    s(&r["text"]).chars().take(48).collect::<String>(),
                    12,
                    false,
                    c.ink,
                );
                c.hit(23, t, 344, 75, format!("part:{i}"), s(&r["title"]));
                for (j, (ic, ac)) in [
                    ("up", "up"),
                    ("down", "down"),
                    (if r["hidden"] == true { "hide" } else { "eye" }, "hide"),
                ]
                .iter()
                .enumerate()
                {
                    c.ib(
                        41 + j as i32 * 37,
                        t + 20,
                        ic,
                        c.accent,
                        &format!("{ac}:{i}"),
                        ac,
                    )
                }
            }
        }
        height
    }
}
