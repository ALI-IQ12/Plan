use chrono::{Datelike, Duration, NaiveDate};
use serde_json::{json, Value as V};
use std::sync::OnceLock;
pub const GR: [&str; 7] = ["", "الأول", "الثاني", "الثالث", "الرابع", "الخامس", "السادس"];
pub const WEEK: [&str; 7] = [
    "الأحد",
    "الاثنين",
    "الثلاثاء",
    "الأربعاء",
    "الخميس",
    "الجمعة",
    "السبت",
];
pub const MONTH: [&str; 13] = [
    "",
    "كانون الثاني",
    "شباط",
    "آذار",
    "نيسان",
    "أيار",
    "حزيران",
    "تموز",
    "آب",
    "أيلول",
    "تشرين الأول",
    "تشرين الثاني",
    "كانون الأول",
];
pub const PARTS: [&str; 19] = [
    "goal",
    "idea",
    "materials",
    "words",
    "warm",
    "ex1",
    "ex2",
    "learn",
    "example",
    "check",
    "talk",
    "reteach",
    "home",
    "review",
    "recover",
    "solve",
    "think",
    "assess",
    "extend",
];
pub const SCOPES: [&str; 3] = ["day", "annual", "calendar"];
pub const NAV: [&str; 3] = ["الخطة اليومية", "الخطة السنوية", "التقويم العراقي"];
pub const GROUPS: [&str; 7] = [
    "الكل",
    "المفضلة",
    "الأخيرة",
    "رسمية",
    "عصرية",
    "زخرفية",
    "بسيطة",
];
pub const SECTIONS: [&[&str]; 3] = [
    &[
        "بطاقة الدرس",
        "مواعيد الدرس",
        "ورقة الخطة",
        "إنجاز المنهج",
        "التقويم المصغّر",
        "الحصص المتأخرة",
    ],
    &[
        "إحصائيات الخطة",
        "أسبوع المراجعة",
        "ورقة الخطة",
        "إنجاز الفصول",
        "إنجاز المنهج",
        "إعدادات الدوام",
        "الحصص المتأخرة",
    ],
    &["التقويم", "العطل والامتحانات", "إعدادات الدوام"],
];
pub fn book() -> &'static V {
    static DATA: OnceLock<V> = OnceLock::new();
    DATA.get_or_init(|| serde_json::from_str(include_str!("book.json")).unwrap())
}
pub fn s(v: &V) -> &str {
    v.as_str().unwrap_or_default()
}
pub fn arr(v: &V) -> &[V] {
    v.as_array().map(Vec::as_slice).unwrap_or(&[])
}
pub fn n(v: &V) -> usize {
    v.as_u64().unwrap_or(0) as usize
}
pub fn ar(t: impl ToString) -> String {
    t.to_string()
        .chars()
        .map(|c| {
            if c.is_ascii_digit() {
                char::from_u32(c as u32 + 1584).unwrap()
            } else {
                c
            }
        })
        .collect()
}
pub fn normalized(t: &str) -> String {
    t.chars()
        .filter_map(|c| match c {
            'أ' | 'إ' | 'آ' | 'ٱ' => Some('ا'),
            'ى' => Some('ي'),
            'ة' => Some('ه'),
            'ـ' | '\u{64b}'..='\u{65f}' | '\u{670}' => None,
            '٠'..='٩' | '۰'..='۹' => char::from_u32(48 + (c as u32 & 15)),
            _ => Some(c),
        })
        .collect()
}
pub fn date(t: &str) -> NaiveDate {
    t.parse()
        .unwrap_or(NaiveDate::from_ymd_opt(2026, 9, 27).unwrap())
}
pub fn shift(t: &str, i: i64) -> String {
    (date(t) + Duration::days(i)).to_string()
}
pub fn wd(t: &str) -> usize {
    date(t).weekday().num_days_from_sunday() as usize
}
pub fn sunday(t: &str) -> String {
    shift(t, -(wd(t) as i64))
}
pub fn month(t: &str) -> String {
    let d = date(t);
    format!("{} {}", MONTH[d.month() as usize], ar(d.year()))
}
pub fn fmt(t: &str, year: bool) -> String {
    if t.is_empty() {
        return "غير مجدولة".into();
    }
    let d = date(t);
    format!(
        "{} {}",
        ar(d.day()),
        if year {
            month(t)
        } else {
            MONTH[d.month() as usize].to_string()
        }
    )
}
pub fn full(t: &str) -> String {
    if t.is_empty() {
        fmt(t, false)
    } else {
        format!("{}، {}", WEEK[wd(t)], fmt(t, true))
    }
}
pub fn grade(g: usize) -> String {
    format!("الصف {} الابتدائي", GR[g])
}
pub fn cat(g: usize) -> Vec<&'static V> {
    arr(&book()["catalog"])
        .iter()
        .filter(|v| n(&v["grade"]) == g)
        .collect()
}
pub fn papers() -> &'static [V] {
    arr(&book()["papers"])
}
pub fn single(l: &V) -> bool {
    matches!(s(&l["kind"]), "تمهيد" | "مراجعة الفصل" | "اختبار الفصل")
}
pub fn session(i: usize, l: &V) -> &'static str {
    if single(l) {
        "حصة واحدة"
    } else if i == 1 {
        "الحصة الأولى"
    } else {
        "الحصة الثانية"
    }
}
pub fn key(l: &V, i: usize) -> String {
    format!("{}-{i}", s(&l["id"]))
}
pub fn init_plan(scope: &str, g: usize) -> V {
    json!({"lesson":cat(g)[0]["id"],"done":{},"config":book()[scope],"edits":{},"bookmarks":[],"session":1})
}
pub fn parts(plan: &V, l: &V) -> Vec<V> {
    let id = s(&l["id"]);
    let c = &book()["content"];
    let source = &c["lessons"][id];
    let pool = &c["strings"];
    let saved = &plan["edits"][id];
    let style = s(&saved["style"]);
    let raw = arr(&source[if source[style].is_array() {
        style
    } else {
        s(&source["default"])
    }]);
    let base:Vec<V>=raw.iter().enumerate().map(|(i,a)|json!({"id":PARTS[i],"s":if i<13||single(l){1}else{2},"text":pool[n(&a[1])],"title":pool[n(&a[0])],"figure":a.get(2).map(|v|&pool[n(v)]),"fmt":{}})).collect();
    if arr(&saved["items"]).is_empty() {
        return base;
    }
    arr(&saved["items"])
        .iter()
        .filter_map(|item| {
            let mut row = base
                .iter()
                .find(|r| r["id"] == item["id"])
                .cloned()
                .unwrap_or(json!({"s":1,"fmt":{}}));
            if let Some(fmt) = saved["fmt"].get(s(&item["id"])) {
                row["fmt"] = fmt.clone();
                if fmt["line"] == true {
                    row["fmt"]["underline"] = json!(true)
                }
            }
            if item["text"].is_string() && item["text"] != row["text"] {
                row["modified"] = json!(true);
                row["figure"] = V::Null
            }
            for (k, v) in item.as_object()? {
                if !v.is_null() {
                    row[k] = v.clone()
                }
            }
            if row["title"].is_null() {
                None
            } else {
                Some(row)
            }
        })
        .collect()
}
pub fn fresh(old: &V) -> V {
    let mut db = json!({"ui":{"hue":"slate","mode":if old["dark"]==true{"dark"}else{"light"},"order":{},"hide":{},"favorites":[],"recent":[]}});
    let prefs = &old["ui"];
    for key in ["hue", "mode", "font"] {
        if prefs[key].is_string() {
            db["ui"][key] = prefs[key].clone()
        }
    }
    for key in ["favorites", "recent"] {
        if prefs[key].is_array() {
            db["ui"][key] = prefs[key].clone()
        }
    }
    db["ui"]["fold"] = json!(prefs["foldDates"] == true);
    let layouts: [&[&str]; 3] = [
        &["hero", "times", "paper", "progress", "mini", "late"],
        &[
            "stats", "review", "paper", "track", "progress", "details", "late",
        ],
        &["calendar", "events", "details"],
    ];
    for (section, k) in SCOPES.into_iter().enumerate() {
        let names = layouts[section];
        let mut order = vec![];
        for value in arr(&prefs[format!("order{section}")]) {
            if let Some(i) = names.iter().position(|key| *key == s(value)) {
                if !order.contains(&i) {
                    order.push(i)
                }
            }
        }
        for (i, key) in names.iter().enumerate() {
            if !order.contains(&i) {
                order.push(i)
            }
            if !matches!(*key, "calendar" | "paper")
                && prefs[format!("hide{section}.{key}")] == true
            {
                db["ui"]["hide"][format!("{k}{i}")] = json!(true);
            }
        }
        db["ui"]["order"][k] = json!(order);
        if k == "calendar" {
            continue;
        }
        let annual = k == "annual";
        let g = n(&old[if annual { "annualGrade" } else { "grade" }]);
        let g = if (1..=6).contains(&g) { g } else { 6 };
        let plans = &old[if annual && old["annualPlans"].is_object() {
            "annualPlans"
        } else {
            "plans"
        }];
        db[k] = json!({"plans":if plans.is_object(){plans.clone()}else{json!({})},"grade":g,"dailyPaper":"compass","annualPaper":"river"});
        for name in ["teacher", "school", "group", "dailyPaper", "annualPaper"] {
            if old[name].is_string() {
                db[k][name] = old[name].clone()
            }
        }
        if old["plans"].is_null() && k == "day" {
            let mut p = init_plan(k, g);
            p["lesson"] = json!("6.1.3");
            db[k]["plans"]["6"] = p
        }
    }
    db
}
#[derive(Clone, Debug)]
pub struct Row {
    pub topic: usize,
    pub i: usize,
    pub day: String,
    pub key: String,
    pub done: bool,
}
#[derive(Clone, Default)]
pub struct Schedule {
    pub events: Vec<V>,
    pub rows: Vec<Row>,
    pub free: usize,
    pub missing: usize,
    pub conflicts: usize,
}
pub fn schedule(list: &[&V], p: &V, annual: bool) -> Schedule {
    let c = &p["config"];
    let start = s(&c["start"]);
    let stop = s(&c["end"]);
    let done = &p["done"];
    let mut ev: Vec<V> = arr(&c["events"])
        .iter()
        .filter(|e| s(&e["province"]).is_empty() || e["province"] == c["province"])
        .cloned()
        .collect();
    ev.sort_by_key(|e| s(&e["start"]).to_owned());
    let mut end = stop.to_owned();
    for (kind, label) in [
        ("midterm", "مراجعة نصف السنة"),
        ("final", "مراجعة نهاية السنة"),
    ] {
        if let Some(e) = ev.iter().find(|e| e["type"] == kind) {
            let t = s(&e["start"]);
            let first = shift(t, -7);
            if kind == "final" {
                end = shift(&first, -1)
            }
            ev.push(
                json!({"name":label,"start":first,"end":shift(t,-1),"type":"review","id":e["id"]}),
            )
        }
    }
    let days: Vec<String> = (0..=370)
        .map(|i| shift(start, i))
        .take_while(|d| d <= &end && d.as_str() <= stop)
        .filter(|d| {
            arr(&c["days"]).iter().any(|v| n(v) == wd(d))
                && !ev
                    .iter()
                    .any(|e| s(&e["start"]) <= d.as_str() && d.as_str() <= s(&e["end"]))
        })
        .collect();
    let mut rows = vec![];
    let mut pair = vec![];
    let mut candidates = vec![];
    for (j, l) in list.iter().enumerate() {
        let a = key(l, 1);
        let b = key(l, 2);
        if !single(l) {
            if !s(&done[&a]).is_empty() && done[&a] == done[&b] {
                pair.push(j)
            } else if done[&a].is_null() && done[&b].is_null() && c["limits"][&b].is_null() {
                candidates.push(j)
            }
        }
        for i in 1..=if single(l) { 1 } else { 2 } {
            let key = key(l, i);
            rows.push(Row {
                topic: j,
                i,
                day: String::new(),
                done: !s(&done[&key]).is_empty(),
                key,
            });
        }
    }
    if c["pair"] == true {
        let need = (rows.len() - pair.len())
            .saturating_sub(days.len())
            .min(candidates.len());
        for i in 0..need {
            pair.push(candidates[(2 * i + 1) * candidates.len() / (2 * need)])
        }
    }
    let mut groups: Vec<Vec<usize>> = vec![];
    for (j, r) in rows.iter().enumerate() {
        if r.i == 2 && pair.contains(&r.topic) {
            groups.last_mut().unwrap().push(j)
        } else {
            groups.push(vec![j])
        }
    }
    let mut bound = days.len();
    let mut latest = vec![0; groups.len()];
    for (i, g) in groups.iter().enumerate().rev() {
        bound = bound.saturating_sub(1);
        for j in g {
            if let Some(k) = days.iter().position(|d| d == s(&done[&rows[*j].key])) {
                bound = bound.min(k)
            }
        }
        latest[i] = bound
    }
    let (mut cursor, mut missing, mut used, mut conflicts) = (0, 0, 0, 0);
    for (i, g) in groups.iter().enumerate() {
        if annual {
            cursor = cursor.max(
                latest[i]
                    .min(i * days.len().saturating_sub(1) / groups.len().saturating_sub(1).max(1)),
            )
        }
        for j in g {
            let r = &rows[*j];
            let min = s(if r.done {
                &done[&r.key]
            } else {
                &c["limits"][&r.key]
            });
            while cursor < days.len() && days[cursor].as_str() < min {
                cursor += 1
            }
        }
        if cursor < days.len() {
            used += 1
        }
        for j in g {
            let r = &mut rows[*j];
            r.day = days.get(cursor).cloned().unwrap_or_default();
            if r.day.is_empty() {
                missing += 1
            }
            if r.done && done[&r.key] != r.day {
                conflicts += 1
            }
        }
        cursor += 1;
    }
    Schedule {
        events: ev,
        rows,
        free: days.len() - used,
        missing,
        conflicts,
    }
}

pub const KINDS: [&str; 7] = [
    "official", "local", "midterm", "final", "exam", "recess", "other",
];
pub const TYPES: [&str; 7] = [
    "عطلة رسمية",
    "عطلة محلية",
    "امتحانات نصف السنة",
    "امتحانات نهاية السنة",
    "امتحانات أخرى",
    "إجازة مدرسية",
    "توقف الدوام",
];
