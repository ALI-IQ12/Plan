use super::*;
use chrono::Datelike;
fn toggle(v: &mut V, item: V) {
    if !v.is_array() {
        *v = json!([])
    }
    let a = v.as_array_mut().unwrap();
    if a.contains(&item) {
        a.retain(|i| i != &item)
    } else {
        a.push(item)
    }
}
impl App {
    pub(super) fn matches(&self) -> Vec<usize> {
        let q = normalized(&self.query);
        let num = q
            .trim_start_matches("صفحه")
            .trim_start_matches('ص')
            .trim()
            .parse::<usize>()
            .ok();
        self.list
            .iter()
            .enumerate()
            .filter_map(|(i, l)| {
                if self.dialog == "jump" && num.is_some() {
                    return (num == Some(i + 1)).then_some(i);
                }
                if self.filter == 1 && !arr(&self.plan()["bookmarks"]).contains(&l["id"])
                    || self.chapter > 0 && n(&l["chapter"]) != self.chapter
                {
                    return None;
                }
                let hay = normalized(&format!("{} {}", s(&l["title"]), s(&l["chapterName"])));
                let found = if let Some(m) = num {
                    n(&l["book"]) == m || l["id"] == "6.1.3" && (14..=16).contains(&m)
                } else {
                    q.split_whitespace().all(|w| hay.contains(w))
                };
                found.then_some(i)
            })
            .collect()
    }
    pub(super) fn paper_ids(&self) -> Vec<usize> {
        let u = &self.db["ui"];
        if self.category == 2 {
            return arr(&u["recent"])
                .iter()
                .filter_map(|id| papers().iter().position(|p| p["id"] == *id))
                .collect();
        }
        papers()
            .iter()
            .enumerate()
            .filter_map(|(i, p)| {
                match self.category {
                    0 => true,
                    1 => arr(&u["favorites"]).contains(&p["id"]),
                    j => p["category"] == GROUPS[j],
                }
                .then_some(i)
            })
            .collect()
    }
    fn show(&mut self, title: &str) {
        self.dialog = title.into()
    }
    fn close(&mut self) {
        self.dialog.clear()
    }
    fn go(&mut self, i: usize, session: usize) {
        if i >= self.list.len() {
            return;
        }
        let id = self.list[i]["id"].clone();
        self.pm()["lesson"] = id;
        self.pm()["session"] = json!(session);
        self.edit = false;
        self.refresh()
    }
    fn config(&self) -> V {
        let mut c = self.plan()["config"].clone();
        c["ref"] = self.plan()["ref"].clone();
        c
    }
    fn propose(&mut self, c: V) {
        let first = s(&c["start"]);
        let end = s(&c["end"]);
        if first.is_empty()
            || end < first
            || date(end) - date(first) > chrono::Duration::days(370)
            || arr(&c["days"]).is_empty()
        {
            self.notice =
                "راجع بداية الدوام ونهايته واختر يوم تدريس واحدًا على الأقل ضمن عام واحد.".into();
            return;
        }
        self.params = c;
        self.show("propose")
    }
    fn edit_rows(&mut self, rows: Vec<V>) {
        let l = self.lesson();
        let id = s(&l["id"]);
        let mut st = self.plan()["edits"][id]["style"].clone();
        if st.is_null() {
            st = book()["content"]["lessons"][id]["default"].clone()
        }
        self.pm()["edits"][id] = json!({"style":st,"items":rows})
    }
    pub fn act(&mut self, cmd: &str, text: &str) {
        let mut tokens = cmd.split(':');
        let a = tokens.next().unwrap();
        let v = tokens.next().unwrap_or("");
        let i = v.parse::<usize>().unwrap_or(0);
        let z = tokens.next().unwrap_or("0").parse::<usize>().unwrap_or(0);
        let d = self.dialog.clone();
        let k = self.k();
        let l = self.lesson();
        let id = s(&l["id"]);
        if matches!(
            a,
            "up" | "down"
                | "hide"
                | "resetApply"
                | "style"
                | "partSave"
                | "partDelete"
                | "partReset"
                | "undo"
                | "redo"
        ) {
            let before = self.plan()["edits"][id].clone();
            let stacks = self.edits.entry(id.into()).or_default();
            if a == "undo" || a == "redo" {
                let from = usize::from(a == "redo");
                if let Some(item) = stacks[from].pop() {
                    stacks[1 - from].push(before);
                    self.pm()["edits"][id] = item;
                }
                return;
            }
            if stacks[0].len() == 60 {
                stacks[0].remove(0);
            }
            stacks[0].push(before);
            stacks[1].clear();
        }
        match a {
            "" => {}
            "todayChanged" => self.today = text.into(),
            "back" | "close" => match d.as_str() {
                "topicGrade" | "chapters" => self.show("pick"),
                "trial" => self.show("gallery"),
                "gallery" if self.params["fromCourse"] == true => self.show("course"),
                "samples" => self.show("course"),
                "course" => {
                    self.params = V::Null;
                    self.close()
                }
                "" => {
                    if self.edit {
                        self.edit = false
                    } else if self.focus {
                        self.focus = false;
                        self.reset = true
                    } else if self.page != 0 {
                        self.act("nav:0", "")
                    } else {
                        self.effect = json!(["exit"])
                    }
                }
                _ => self.close(),
            },
            "nav" if i < 3 => {
                self.page = i;
                if i < 2 {
                    self.scope = i;
                    self.refresh()
                }
                self.focus = false;
                self.edit = false;
                self.reset = true;
                self.close()
            }
            "switch" => {
                self.scope = i.min(1);
                self.refresh()
            }
            "profile" => {
                self.params = json!({"teacher":self.state()["teacher"],"school":self.state()["school"],"group":self.state()["group"]});
                self.show(a)
            }
            "profileSave" => {
                for name in ["teacher", "school", "group"] {
                    for key in ["day", "annual"] {
                        self.db[key][name] = self.params[name].clone()
                    }
                }
                self.dirty = true;
                self.close()
            }
            "field" => {
                let val = s(&self.params[v]);
                self.effect = match v {
                    "start" | "end" | "limit" | "ref" => {
                        json!(["date", format!("input:{v}"), val, v == "ref"])
                    }
                    "province" => json!([
                        "list",
                        "input:province",
                        [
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
                            "حلبجة"
                        ]
                    ]),
                    _ => json!([
                        "text",
                        format!("input:{v}"),
                        val,
                        match v {
                            "teacher" => "اسم المعلّم",
                            "group" => "الشعبة",
                            "school" => "المدرسة",
                            "name" => "اسم الفترة",
                            "title" => "عنوان الفقرة",
                            _ => "نص الفقرة",
                        },
                        v == "text"
                    ]),
                }
            }
            "input" => {
                self.params[v] = json!(text);
                if d == "event" && v == "start" && text > s(&self.params["end"]) {
                    self.params["end"] = json!(text)
                }
            }
            "flag" => self.params[v] = json!(self.params[v] != true),
            "pick" | "jump" => {
                self.query.clear();
                self.filter = 0;
                self.chapter = 0;
                self.show(a)
            }
            "grade" if v.is_empty() => self.show(a),
            "grade" if (1..=6).contains(&i) => {
                self.db[k]["grade"] = json!(i);
                self.dirty = true;
                self.edit = false;
                self.refresh();
                if d == "topicGrade" {
                    self.act("pick", "")
                } else {
                    self.close();
                    self.reset = true
                }
            }
            "topicGrade" | "chapters" | "week" | "late" | "about" | "reset" | "magnify" => {
                self.show(a)
            }
            "search" => {
                self.effect = json!([
                    "text",
                    "query",
                    self.query,
                    if d == "jump" {
                        "رقم الموضوع"
                    } else {
                        "بحث"
                    },
                    false
                ])
            }
            "query" => self.query = text.into(),
            "chapter" => {
                self.chapter = i;
                self.query.clear();
                self.show("pick")
            }
            "onlySaved" => self.filter = 1 - self.filter,
            "mark" | "bookmark" => {
                let idx = if a == "mark" { self.at } else { i };
                let id = self.list[idx]["id"].clone();
                toggle(&mut self.pm()["bookmarks"], id)
            }
            "open" => {
                self.go(i, z.max(1));
                self.close();
                self.reset = true
            }
            "prev" | "next" => {
                if a == "next" {
                    self.go(self.at + 1, 1)
                } else if self.at > 0 {
                    self.go(self.at - 1, 1)
                }
            }
            "focus" => {
                self.focus = !self.focus;
                self.reset = true
            }
            "write" | "read" => self.edit = a == "write",
            "fold" => {
                self.db["ui"]["fold"] = json!(self.db["ui"]["fold"] != true);
                self.dirty = true
            }
            "switchMode" => {
                let night = Canvas::new(&self.db["ui"], self.dark).night;
                self.db["ui"]["mode"] = json!(if night { "light" } else { "dark" });
                self.dirty = true
            }
            "prefs" => {
                self.params = json!({"section":self.page});
                self.show(a)
            }
            "font" | "mode" | "hue" => {
                let vals: &[&str] = match a {
                    "font" => &["s", "m", "l"],
                    "mode" => &["light", "dark", "auto"],
                    _ => &["jade", "blue", "plum", "slate"],
                };
                self.db["ui"][a] = json!(vals[i]);
                self.dirty = true
            }
            "layout" => self.params["section"] = json!(i),
            "sort" => {
                let k = SCOPES[n(&self.params["section"])];
                let ui = &mut self.db["ui"];
                let list = ui["order"][k].as_array_mut().unwrap();
                let j = list.iter().position(|item| n(item) == i).unwrap();
                if z == 2 {
                    ui["hide"][format!("{k}{i}")] = json!(ui["hide"][format!("{k}{i}")] != true)
                } else if z == 0 && j > 0 {
                    list.swap(j, j - 1)
                } else if z == 1 && j + 1 < list.len() {
                    list.swap(j, j + 1)
                }
                self.dirty = true
            }
            "resetUI" => {
                let mut u = fresh(&V::Null)["ui"].take();
                for k in ["recent", "favorites"] {
                    u[k] = self.db["ui"][k].take()
                }
                self.db["ui"] = u;
                self.dirty = true
            }
            "gallery" | "galleryBack" => {
                if a == "gallery" {
                    self.category = 0
                }
                self.show("gallery")
            }
            "fav" => {
                toggle(&mut self.db["ui"]["favorites"], papers()[i]["id"].clone());
                self.dirty = true
            }
            "try" => {
                self.trial = i;
                self.show("trial")
            }
            "category" => self.category = i,
            "accept" => {
                let id = &papers()[self.trial]["id"];
                let key = if self.annual() {
                    "annualPaper"
                } else {
                    "dailyPaper"
                };
                self.db[k][key] = id.clone();
                let r = self.db["ui"]["recent"].as_array_mut().unwrap();
                r.retain(|v| v != id);
                r.insert(0, id.clone());
                r.truncate(12);
                self.leaf = 0;
                self.dirty = true;
                if self.params["fromCourse"] == true {
                    self.show("course")
                } else {
                    self.close()
                }
                self.notice = "تم اعتماد التصميم".into()
            }
            "zoom" => self.effect = json!(["zoom"]),
            "leaf+" | "leaf-" => {
                let trial = d == "trial";
                let len = self
                    .sheet(if trial { self.trial } else { self.design() }, self.at, 0)
                    .len();
                if a == "leaf+" {
                    if self.leaf + 1 < len {
                        self.leaf += 1
                    } else if !self.annual() && !trial {
                        self.go(self.at + 1, 1)
                    }
                } else if self.leaf > 0 {
                    self.leaf -= 1
                } else if self.at > 0 && !self.annual() && !trial {
                    self.go(self.at - 1, 1);
                    self.leaf = self.sheet(self.design(), self.at, 0).len() - 1
                }
            }
            "save" | "print" => {
                self.params = json!({});
                self.show(a)
            }
            "course" => {
                self.params = json!({"manual":false,"topic":0,"fromCourse":true});
                self.show(a)
            }
            "samples" => self.show("samples"),
            "sample" => {
                self.params["topic"] = json!(i);
                self.show("course")
            }
            "sample-" | "sample+" => {
                let t = n(&self.params["topic"]);
                self.params["topic"] = json!(if a == "sample+" {
                    (t + 1).min(self.list.len() - 1)
                } else {
                    t.saturating_sub(1)
                })
            }
            "output" => {
                let all = v.starts_with("course");
                self.effect = json!([
                    "pdf",
                    d == "print" || v == "coursePrint",
                    if all { self.list.len() } else { 0 },
                    if all {
                        if self.params["manual"] == true {
                            2
                        } else {
                            1
                        }
                    } else {
                        0
                    },
                    if v == "one" { self.leaf as i32 } else { -1 },
                    format!(
                        "Khattati-{}-{}.pdf",
                        if all {
                            "Course"
                        } else if self.annual() {
                            "Annual"
                        } else {
                            "Daily"
                        },
                        if all || self.annual() {
                            self.g().to_string()
                        } else {
                            id.into()
                        }
                    )
                ]);
                self.params = V::Null;
                self.close()
            }
            "week-" | "week+" => self.week = shift(&self.week, if a == "week+" { 7 } else { -7 }),
            "month-" | "month+" => {
                let add = a == "month+";
                self.selected = if self.weekly {
                    shift(&self.selected, if add { 7 } else { -7 })
                } else {
                    let d = date(&self.selected).with_day(1).unwrap();
                    let d = if add {
                        d + chrono::Duration::days(32)
                    } else {
                        d - chrono::Duration::days(1)
                    };
                    d.with_day(1).unwrap().to_string()
                }
            }
            "today" => self.selected = self.reference().into(),
            "calmode" => self.weekly = i == 1,
            "date" => {
                self.selected = v.into();
                self.week = sunday(v);
                let list: Vec<_> = self.table.rows.iter().filter(|r| r.day == v).collect();
                if self.page == 0 && list.len() == 1 {
                    let r = list[0].clone();
                    self.go(r.topic, r.i)
                } else {
                    self.show("date")
                }
            }
            "when" => {
                if let Some(r) = self.table.rows.iter().find(|r| r.key == v) {
                    self.params = json!({"key":v,"limit":shift(&r.day,1)});
                    self.show(a)
                }
            }
            "done" => {
                if let Some(r) = self.table.rows.iter().find(|r| r.key == v).cloned() {
                    if r.day.is_empty() {
                        self.notice = "لا يوجد موعد لهذه الحصة".into();
                        return;
                    }
                    if r.done {
                        self.pm()["done"].as_object_mut().unwrap().remove(v);
                    } else {
                        self.pm()["done"][v] = json!(r.day)
                    }
                    self.refresh();
                    self.close()
                }
            }
            "delay" | "undelay" => {
                let mut cfg = self.config();
                let key = s(&self.params["key"]);
                if a == "delay" {
                    let min = s(&self.params["limit"]);
                    if min < s(&cfg["start"]) || min > s(&cfg["end"]) {
                        self.notice = "اختر موعدًا يقع ضمن السنة الدراسية.".into();
                        return;
                    }
                    cfg["limits"][key] = json!(min)
                } else if let Some(map) = cfg["limits"].as_object_mut() {
                    map.remove(key);
                }
                self.propose(cfg)
            }
            "settings" => {
                self.params = self.config();
                self.show(a)
            }
            "weekday" => toggle(&mut self.params["days"], json!(i)),
            "revert" => self.propose(self.plan()["last"]["config"].clone()),
            "propose" => {
                let mut cfg = self.params.clone();
                if cfg["clear"] == true {
                    cfg["limits"] = json!({});
                    cfg["clear"] = json!(false)
                }
                self.propose(cfg)
            }
            "apply" => {
                let cfg = self.params.clone();
                let mut temp = self.plan().clone();
                temp["config"] = cfg.clone();
                if schedule(&self.list, &temp, self.annual()).conflicts == 0 {
                    let old = self.config();
                    let plan = self.pm();
                    plan["last"] = json!({"config":old});
                    plan["ref"] = cfg["ref"].clone();
                    plan["config"] = cfg;
                    self.refresh();
                    self.close();
                    self.notice = "تم اعتماد التوزيع".into()
                }
            }
            "event" | "block" => {
                let t = if a == "block" { v } else { &self.selected };
                let existing = arr(&self.plan()["config"]["events"])
                    .iter()
                    .find(|e| !v.is_empty() && e["id"] == v);
                self.params=existing.cloned().unwrap_or_else(||json!({"name":"","type":"official","start":t,"end":t,"province":self.plan()["config"]["province"]}));
                self.show("event")
            }
            "types" => self.effect = json!(["list", "type", TYPES]),
            "type" => {
                self.params["type"] =
                    json!(KINDS[TYPES.iter().position(|t| *t == text).unwrap_or(0)])
            }
            "eventSave" | "eventDelete" => {
                let mut cfg = self.config();
                let mut e = self.params.clone();
                if s(&e["end"]) < s(&e["start"]) {
                    self.notice = "راجع بداية الفترة ونهايتها".into();
                    return;
                }
                let rows = cfg["events"].as_array_mut().unwrap();
                rows.retain(|r| r["id"] != e["id"]);
                if a == "eventSave" {
                    if !e["id"].is_string() {
                        let mut j = 0;
                        while rows.iter().any(|v| v["id"] == format!("custom-{j}")) {
                            j += 1
                        }
                        e["id"] = json!(format!("custom-{j}"))
                    }
                    if e["type"] != "local" {
                        e["province"] = V::Null
                    }
                    if s(&e["name"]).trim().is_empty() {
                        e["name"] =
                            json!(TYPES[KINDS.iter().position(|t| e["type"] == *t).unwrap_or(0)])
                    }
                    rows.push(e)
                }
                self.propose(cfg)
            }
            "months+" | "months-" => {
                let t = n(&self.db["ui"]["monthStrip"]);
                self.db["ui"]["monthStrip"] = json!(if a == "months+" {
                    (t + 3) % 12
                } else {
                    (t + 9) % 12
                })
            }
            "tomonth" => {
                let pages = self.sheet(self.design(), self.at, 0);
                if let Some(j) = pages
                    .iter()
                    .position(|v| arr(v).iter().any(|op| op[0] == "t" && op[4] == MONTH[i]))
                {
                    self.leaf = j
                } else {
                    self.notice = "خارج مدة الدوام".into()
                }
            }
            "style" => {
                let saved = &self.plan()["edits"][id];
                let custom = arr(&saved["items"])
                    .iter()
                    .filter(|r| r["custom"] == true)
                    .cloned()
                    .collect::<Vec<_>>();
                let mut temp = json!({"edits":{}});
                temp["edits"][id] = json!({"style":v});
                let mut items = parts(&temp, l);
                for r in &mut items {
                    if let Some(old) = arr(&saved["items"]).iter().find(|old| old["id"] == r["id"])
                    {
                        if old["modified"] == true {
                            *r = old.clone()
                        } else {
                            r["hidden"] = old["hidden"].clone();
                            r["fmt"] = old["fmt"].clone()
                        }
                    }
                }
                items.extend(custom);
                self.pm()["edits"][id] = json!({"style":v,"items":items})
            }
            "resetApply" => {
                if let Some(o) = self.pm()["edits"].as_object_mut() {
                    o.remove(id);
                }
                self.close()
            }
            "up" | "down" | "hide" => {
                let mut rows = parts(self.plan(), l);
                if a == "hide" {
                    rows[i]["hidden"] = json!(rows[i]["hidden"] != true)
                } else if a == "up" && i > 0 {
                    rows.swap(i, i - 1)
                } else if a == "down" && i + 1 < rows.len() {
                    rows.swap(i, i + 1)
                }
                self.edit_rows(rows)
            }
            "add" | "part" => {
                let rows = parts(self.plan(), l);
                self.part = if a == "add" { rows.len() } else { i };
                let mut row=rows.get(self.part).cloned().unwrap_or_else(||json!({"title":"","text":"","custom":true,"id":format!("new{}",rows.len()),"s":1}));
                for key in ["bold", "underline", "scale", "color"] {
                    row[key] = row["fmt"][key].clone()
                }
                row["center"] = json!(row["fmt"]["align"] == "center");
                self.params = row;
                self.show("part")
            }
            "color" => self.params["color"] = json!(["default", "teal", "navy", "brick"][i]),
            "scale" => self.params["scale"] = json!([0.9, 1., 1.15, 1.3][i]),
            "session" => self.params["s"] = json!(i + 1),
            "partSave" | "partDelete" | "partReset" => {
                let mut rows = parts(self.plan(), l);
                let mut row = self.params.clone();
                let j = self.part;
                if a == "partDelete" {
                    rows.remove(j);
                } else if a == "partReset" {
                    let mut tmp = json!({});
                    tmp["edits"][id]["style"] = self.plan()["edits"][id]["style"].clone();
                    if let Some(item) = parts(&tmp, l).into_iter().find(|r| r["id"] == row["id"]) {
                        rows[j] = item
                    }
                } else {
                    if s(&row["title"]).is_empty() {
                        self.notice = "أدخل عنوان الفقرة".into();
                        return;
                    }
                    row["modified"] = json!(true);
                    row["fmt"] = json!({"color":row["color"],"bold":row["bold"],"underline":row["underline"],"scale":row["scale"],"align":if row["center"]==true{"center"}else{"right"}});
                    if j == rows.len() {
                        rows.push(row)
                    } else {
                        if rows[j]["text"] != row["text"] {
                            row["figure"] = V::Null
                        }
                        rows[j] = row
                    }
                }
                self.edit_rows(rows);
                self.close()
            }
            _ => {}
        }
    }
}
