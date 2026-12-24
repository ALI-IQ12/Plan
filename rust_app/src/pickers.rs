use super::*;
use chrono::{Datelike, Months, NaiveDate};

const PROVINCES: [&str; 19] = [
    "بغداد",
    "الأنبار",
    "البصرة",
    "النجف",
    "المثنى",
    "القادسية",
    "بابل",
    "ذي قار",
    "ديالى",
    "صلاح الدين",
    "كربلاء",
    "كركوك",
    "ميسان",
    "نينوى",
    "واسط",
    "أربيل",
    "دهوك",
    "السليمانية",
    "حلبجة",
];

// A second sheet edits the draft in the underlying dialog. Back cancels just this sheet.
pub(super) struct Picker {
    key: String,
    month: NaiveDate,
    chosen: NaiveDate,
}
impl App {
    pub(super) fn pick_field(&mut self, key: &str) {
        let chosen = s(&self.params[key])
            .parse::<NaiveDate>()
            .unwrap_or_else(|_| date(&self.today));
        self.picker = Some(Picker {
            key: key.into(),
            month: chosen.with_day(1).unwrap(),
            chosen,
        })
    }
    pub(super) fn pick_action(&mut self, a: &str, v: &str) {
        let mut p = self.picker.take().unwrap();
        match a {
            "back" | "close" => return,
            "choose" => {
                let items = if p.key == "province" {
                    &PROVINCES[..]
                } else {
                    &TYPES[..]
                };
                if let Some(item) = v.parse::<usize>().ok().and_then(|i| items.get(i)) {
                    self.act(
                        if p.key == "province" {
                            "input:province"
                        } else {
                            "type"
                        },
                        item,
                    );
                    return;
                }
            }
            "monthStep" => {
                if let Ok(step) = v.parse::<i32>() {
                    let m = Months::new(step.unsigned_abs());
                    let d = if step > 0 {
                        p.month.checked_add_months(m)
                    } else {
                        p.month.checked_sub_months(m)
                    };
                    if let Some(d) = d.filter(|d| (1..=9999).contains(&d.year())) {
                        p.month = d
                    }
                }
            }
            "dayPick" => {
                if let Some(day) = v.parse::<u32>().ok().and_then(|i| p.month.with_day(i)) {
                    p.chosen = day
                }
            }
            "pickToday" => {
                p.chosen = date(&self.today);
                p.month = p.chosen.with_day(1).unwrap()
            }
            "pickClear" if p.key == "ref" => {
                self.act("input:ref", "");
                return;
            }
            "pickSave" => {
                self.act(&format!("input:{}", p.key), &p.chosen.to_string());
                return;
            }
            _ => {}
        }
        self.picker = Some(p);
    }
}
impl Picker {
    pub(super) fn icon(&self) -> &'static str {
        match self.key.as_str() {
            "province" => "pin",
            "type" => "list",
            _ => "cal",
        }
    }
    pub(super) fn render(&self, c: &mut Canvas, y: &mut i32, today: &str, p: &V) -> String {
        let province = self.key == "province";
        if province || self.key == "type" {
            let items = if province { &PROVINCES[..] } else { &TYPES[..] };
            let w = if province { 177 } else { 362 };
            for (i, item) in items.iter().enumerate() {
                let active = if province {
                    p["province"] == *item
                } else {
                    p["type"] == KINDS[i]
                };
                let x = if province && i % 2 == 0 { 199 } else { 14 };
                let t = *y + (if province { i / 2 } else { i }) as i32 * 53;
                c.bx(
                    x,
                    t,
                    w,
                    46,
                    14,
                    if active { c.soft } else { c.card },
                    if active { c.accent } else { c.line },
                );
                c.rt(
                    x + 43,
                    t + 23,
                    w - 57,
                    item,
                    14,
                    active,
                    if active { c.accent } else { c.ink },
                );
                if active {
                    c.bx(x + 12, t + 13, 20, 20, 10, c.base, "");
                    c.icon(x + 22, t + 23, 14, "tick", W)
                } else {
                    c.icon(x + 22, t + 23, 17, "ring", c.muted)
                }
                c.hit(x, t, w, 46, format!("choose:{i}"), item)
            }
            *y += 53
                * (if province {
                    items.len().div_ceil(2)
                } else {
                    items.len()
                }) as i32;
            return if province {
                "اختر المحافظة"
            } else {
                "نوع الفترة"
            }
            .into();
        }
        let key = self.key.as_str();
        c.bx(14, *y, 362, 48, 14, c.soft, "");
        c.rt(
            135,
            *y + 24,
            226,
            full(&self.chosen.to_string()),
            13,
            true,
            c.accent,
        );
        c.btn(22, *y + 5, 91, 38, "cal", "اليوم", 0, "pickToday");
        *y += 58;
        for (x, k, step, label) in [
            (290, "right", -1, "الشهر السابق"),
            (100, "left", 1, "الشهر التالي"),
            (246, "right", -12, "السنة السابقة"),
            (144, "left", 12, "السنة التالية"),
        ] {
            let is_year = matches!(step, 12 | -12);
            let cx = x;
            let cy = *y + 20 + if is_year { 44 } else { 0 };
            c.bx(cx - 18, cy - 18, 36, 36, 12, c.bg, "");
            c.ib(cx, cy, k, c.accent, &format!("monthStep:{step}"), label)
        }
        c.mid(
            126,
            *y + 20,
            138,
            MONTH[self.month.month() as usize],
            16,
            true,
            c.ink,
        );
        c.mid(165, *y + 64, 60, ar(self.month.year()), 14, true, c.accent);
        *y += 92;
        for (i, day) in WEEK.iter().enumerate() {
            c.mid(325 - 52 * i as i32, *y + 13, 48, day, 10, true, c.muted)
        }
        *y += 32;
        let offset = self.month.weekday().num_days_from_sunday() as i32;
        for i in 1..=31 {
            let Some(d) = self.month.with_day(i) else {
                break;
            };
            let index = offset + i as i32 - 1;
            let x = 326 - 52 * (index % 7);
            let t = *y + 44 * (index / 7);
            let active = d == self.chosen;
            let now = d.to_string() == today;
            if active || now {
                c.bx(
                    x + 3,
                    t + 2,
                    40,
                    40,
                    14,
                    if active { c.base } else { c.soft },
                    if active { "" } else { c.accent },
                )
            }
            c.mid(
                x,
                t + 22,
                46,
                ar(i),
                14,
                active || now,
                if active {
                    W
                } else if now {
                    c.accent
                } else {
                    c.ink
                },
            );
            c.hit(x, t, 46, 44, format!("dayPick:{i}"), &full(&d.to_string()))
        }
        *y += 270;
        if key == "ref" {
            c.btn(14, *y, 106, 46, "", "مسح", 2, "pickClear")
        }
        c.btn(
            if key == "ref" { 128 } else { 14 },
            *y,
            if key == "ref" { 248 } else { 362 },
            46,
            "tick",
            "اعتماد التاريخ",
            1,
            "pickSave",
        );
        *y += 50;
        match key {
            "ref" => "تاريخ متابعة الإنجاز",
            "start" => "تاريخ البداية",
            "end" => "تاريخ النهاية",
            _ => "اختر الموعد",
        }
        .into()
    }
}
