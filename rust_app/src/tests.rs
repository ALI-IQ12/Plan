use super::*;
fn app() -> App {
    App::new("{}", "2026-10-05", false)
}
fn check_assets(ops: &V) {
    for op in arr(ops) {
        match s(&op[0]) {
            "i" => {
                let path = format!("assets/{}", s(&op[5]));
                assert!(std::path::Path::new(&path).is_file(), "Missing {path}");
            }
            "p" => check_assets(&op[4]),
            _ => {}
        }
    }
}
#[test]
fn all_sheets() {
    let mut a = app();
    let mut total = 0;
    for g in 1..=6 {
        a.act("nav:0", "");
        a.act(&format!("grade:{g}"), "");
        for (i, l) in a.list.iter().enumerate() {
            let pages = a.sheet(a.design(), i, 1);
            assert!(!pages.is_empty());
            let mut has_title = false;
            for page in pages {
                check_assets(&page);
                for op in arr(&page) {
                    if op[0] == "t" {
                        let text = s(&op[4]);
                        if text.contains(s(&l["title"])) {
                            has_title = true
                        }
                        assert_ne!(text, "التاريخ");
                        assert_ne!(text, "اليوم");
                    }
                }
            }
            assert!(has_title);
            total += 1
        }
        a.act("nav:1", "");
        a.act(&format!("grade:{g}"), "");
        let pages = a.sheet(a.design(), 0, 0);
        assert!(pages.len() > 1);
        for p in pages {
            check_assets(&p)
        }
    }
    assert_eq!(total, 503)
}
#[test]
fn gallery_and_navigation() {
    let mut a = app();
    assert_eq!(a.lesson()["id"], "6.1.3");
    assert_eq!(a.row(1).day, "2026-10-04");
    for cmd in [
        "grade",
        "grade:1",
        "pick",
        "topicGrade",
        "grade:6",
        "search",
        "chapters",
        "chapter:0",
        "open:3",
        "prefs",
        "mode:1",
        "layout:1",
        "sort:1:0",
        "close",
        "profile",
        "close",
        "settings",
        "propose",
        "apply",
        "event",
        "close",
        "week",
        "close",
        "save",
        "course",
        "sample+",
        "close",
        "write",
        "part:2",
        "partSave",
        "read",
        "magnify",
        "close",
        "gallery",
        "category:3",
        "fav:0",
        "try:2",
        "accept",
        "nav:1",
        "print",
        "close",
        "write",
        "read",
        "nav:2",
        "calmode:1",
        "event",
        "close",
    ] {
        a.act(cmd, "");
        let frame = a.frame();
        for part in ["sheet", "body"] {
            check_assets(&frame[part]["ops"])
        }
    }
    for scope in 0..=1 {
        a.act(&format!("nav:{scope}"), "");
        for i in 0..47 {
            let pages = a.sheet(i, a.at, 0);
            for p in pages {
                check_assets(&p)
            }
        }
    }
}
#[test]
fn update_and_tracking() {
    let mut a = app();
    a.act("profile", "");
    a.act("input:teacher", "اختبار");
    a.act("profileSave", "");
    a.act("write", "");
    a.act("part:5", "");
    a.act("input:text", "مثال جديد");
    a.act("partSave", "");
    a.act("done:6.1.3-1", "");
    let b = App::new(&a.db.to_string(), "2026-10-06", false);
    assert!(b.row(1).done);
    assert_eq!(b.state()["teacher"], "اختبار");
    assert_eq!(parts(b.plan(), b.lesson())[5]["text"], "مثال جديد");
    a.act("undo", "");
    assert_ne!(parts(a.plan(), a.lesson())[5]["text"], "مثال جديد");
    a.act("redo", "");
    assert_eq!(parts(a.plan(), a.lesson())[5]["text"], "مثال جديد");
    let mut legacy = a.state().clone();
    legacy["ui"] =
        json!({"favorites":["river"],"font":"l","order0":["paper","hero"],"hide0.progress":true});
    legacy["annualGrade"] = json!(3);
    let mut m = App::new(&legacy.to_string(), "2026-10-06", false);
    assert_eq!(m.db["ui"]["order"]["day"][0], 2);
    assert_eq!(m.db["ui"]["favorites"][0], "river");
    assert_eq!(m.db["ui"]["hide"]["day3"], true);
    assert!(m.row(1).done);
    m.act("nav:1", "");
    assert_eq!(m.g(), 3);
    assert_eq!(m.state()["teacher"], "اختبار");
}
#[test]
fn page_search_and_scope() {
    let mut a = app();
    a.act("pick", "");
    a.act("query", "ص ١٥");
    assert!(a.matches().contains(&3));
    a.act("grade:2", "");
    a.act("nav:1", "");
    assert_eq!(a.g(), 6);
    a.act("nav:0", "");
    assert_eq!(a.g(), 2);
    a.act("grade:6", "");
    a.act("settings", "");
    a.act("input:end", "2026-09-20");
    a.act("propose", "");
    assert_eq!(a.dialog, "settings");
}

#[test]
fn full_grade_has_a_live_sample() {
    let mut app = app();
    for cmd in [
        "grade:4",
        "save",
        "course",
        "samples",
        "sample:4",
        "flag:manual",
    ] {
        app.act(cmd, "");
    }
    assert_eq!(app.dialog, "course");
    let frame = app.frame();
    let op = arr(&frame["sheet"]["ops"])
        .iter()
        .find(|o| o[0] == "coursePreview")
        .unwrap();
    assert!(arr(&op[5][0]).len() > 30);
    check_assets(&op[5][0]);
    assert!(arr(&op[5][0]).iter().any(|o| o[4] == "التاريخ"));
}

#[test]
fn annual_rows_keep_week_ranges_and_show_only_titles() {
    let mut a = app();
    a.act("nav:1", "");
    for grade in 1..=6 {
        a.act(&format!("grade:{grade}"), "");
        let mut printed = 0;
        let mut dates = 0;
        for page in a.sheet(a.design(), 0, 0) {
            let mut topics = std::collections::HashSet::new();
            for op in arr(&page).iter().filter(|o| o[0] == "t") {
                let text = s(&op[4]);
                if op[1] == 434 && text.contains('–') {
                    dates += 1;
                    topics.clear()
                }
                if op[1] == 6 && op[3] == 316 {
                    if text == "احتياط" || a.table.events.iter().any(|e| e["name"] == text) {
                        continue;
                    }
                    assert!(
                        a.list.iter().any(|l| l["title"] == text),
                        "unexpected label {text}"
                    );
                    assert!(topics.insert(text), "repeated lesson {text}");
                    printed += 1;
                }
            }
        }
        assert!(dates > 25 && printed > 20);
    }
    let mut row = a.table.rows[0].clone();
    row.day.clear();
    a.table.rows = vec![row.clone(), row];
    let pages = a.sheet(a.design(), 0, 0);
    let expected = format!("غير مجدولة   /   {}", s(&a.list[0]["title"]));
    assert_eq!(
        pages
            .iter()
            .flat_map(arr)
            .filter(|o| o[4] == expected)
            .count(),
        1
    );
}

#[test]
fn pickers_only_change_the_open_draft() {
    let mut a = app();
    a.act("settings", "");
    let original = a.params.clone();
    a.act("field:province", "");
    let sheet = a.frame();
    assert_eq!(sheet["key"], "picker");
    assert_eq!(
        arr(&sheet["sheet"]["hits"])
            .iter()
            .filter(|h| s(&h[4]).starts_with("choose:"))
            .count(),
        19
    );
    a.act("choose:2", "");
    assert_eq!(a.params["province"], "البصرة");
    assert_eq!(a.dialog, "settings");
    a.act("field:start", "");
    a.act("monthStep:1", "");
    a.act("dayPick:15", "");
    a.act("back", "");
    assert_eq!(a.params["start"], original["start"]);
    assert_eq!(a.params["province"], "البصرة");
    a.act("input:ref", "2028-01-31");
    a.act("field:ref", "");
    a.act("monthStep:1", "");
    a.act("dayPick:29", "");
    a.act("pickSave", "");
    assert_eq!(a.params["ref"], "2028-02-29");
    a.act("field:ref", "");
    a.act("pickClear", "");
    assert_eq!(a.params["ref"], "");
    a.act("close", "");
    a.act("settings", "");
    assert_eq!(a.params, original);
    a.act("close", "");
    a.act("event", "");
    a.act("types", "");
    a.act("choose:1", "");
    assert_eq!(a.params["type"], "local");
    a.act("field:start", "");
    a.act("monthStep:12", "");
    a.act("dayPick:5", "");
    a.act("pickSave", "");
    assert!(s(&a.params["start"]) <= s(&a.params["end"]));
}

#[test]
fn zoom_is_bound_to_the_current_a4_page() {
    let mut a = app();
    for tab in ["nav:0", "nav:1"] {
        a.act(tab, "");
        a.act("magnify", "");
        let pages = a.sheet(a.design(), a.at, 0);
        for expected in pages {
            let frame = a.frame();
            let ops = arr(&frame["sheet"]["ops"]);
            let page = ops.iter().find(|o| o[0] == "p").unwrap();
            assert_eq!(page[4], expected);
            assert!(arr(&page[4]).iter().filter(|op| op[0] == "t").count() > 10);
            a.act("leaf+", "");
        }
        a.act("close", "");
    }
}
