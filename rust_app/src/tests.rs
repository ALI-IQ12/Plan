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
