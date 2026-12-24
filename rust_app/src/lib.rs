use model::*;
use paint::*;
use serde_json::{json, Value as V};
mod actions;
mod bridge;
mod dialogs;
mod model;
mod paint;
mod paper;
mod pdf;
mod pickers;
mod views;
pub struct App {
    db: V,
    today: String,
    dark: bool,
    page: usize,
    scope: usize,
    list: Vec<&'static V>,
    at: usize,
    table: Schedule,
    selected: String,
    week: String,
    weekly: bool,
    dialog: String,
    query: String,
    filter: usize,
    chapter: usize,
    category: usize,
    trial: usize,
    leaf: usize,
    edit: bool,
    focus: bool,
    part: usize,
    edits: std::collections::HashMap<String, [Vec<V>; 2]>,
    picker: Option<pickers::Picker>,
    params: V,
    effect: V,
    dirty: bool,
    notice: String,
    reset: bool,
}
impl App {
    pub fn new(saved: &str, today: &str, dark: bool) -> Self {
        let data: V = serde_json::from_str(saved).unwrap_or_default();
        let db = if data["ui"]["order"].is_object() && data["day"]["plans"].is_object() {
            data
        } else {
            fresh(&data)
        };
        let mut a = Self {
            db,
            today: today.into(),
            dark,
            page: 0,
            scope: 0,
            list: vec![],
            at: 0,
            table: Schedule::default(),
            selected: String::new(),
            week: String::new(),
            weekly: false,
            dialog: String::new(),
            query: String::new(),
            filter: 0,
            chapter: 0,
            category: 0,
            trial: 0,
            leaf: 0,
            edit: false,
            focus: false,
            part: 0,
            edits: Default::default(),
            picker: None,
            params: V::Null,
            effect: V::Null,
            dirty: false,
            notice: String::new(),
            reset: true,
        };
        a.refresh();
        a
    }
    fn k(&self) -> &'static str {
        SCOPES[self.scope]
    }
    fn state(&self) -> &V {
        &self.db[self.k()]
    }
    fn g(&self) -> usize {
        n(&self.state()["grade"]).clamp(1, 6)
    }
    fn plan(&self) -> &V {
        &self.state()["plans"][self.g().to_string()]
    }
    fn pm(&mut self) -> &mut V {
        let k = self.k();
        let g = self.g().to_string();
        self.dirty = true;
        &mut self.db[k]["plans"][g]
    }
    fn lesson(&self) -> &'static V {
        self.list[self.at]
    }
    fn row(&self, i: usize) -> &Row {
        self.table
            .rows
            .iter()
            .find(|r| r.topic == self.at && r.i == i)
            .unwrap_or(&self.table.rows[0])
    }
    fn annual(&self) -> bool {
        self.scope == 1
    }
    fn reference(&self) -> &str {
        let v = s(&self.plan()["ref"]);
        if v.is_empty() {
            &self.today
        } else {
            v
        }
    }
    fn design(&self) -> usize {
        papers()
            .iter()
            .position(|p| {
                p["id"]
                    == self.state()[if self.annual() {
                        "annualPaper"
                    } else {
                        "dailyPaper"
                    }]
            })
            .unwrap_or(2)
    }
    fn refresh(&mut self) {
        let k = self.k();
        let g = self.g();
        self.list = cat(g);
        if !self.plan()["config"].is_object() {
            *self.pm() = init_plan(k, g)
        }
        if !self.plan()["bookmarks"].is_array() {
            self.pm()["bookmarks"] = json!([])
        }
        self.at = self
            .list
            .iter()
            .position(|l| l["id"] == self.plan()["lesson"])
            .unwrap_or(0);
        self.table = schedule(&self.list, self.plan(), self.annual());
        let r = self.row(if self.plan()["session"] == 2 && !single(self.lesson()) {
            2
        } else {
            1
        });
        self.selected = if r.day.is_empty() {
            s(&self.plan()["config"]["start"]).into()
        } else {
            r.day.clone()
        };
        self.week = sunday(&self.selected);
        self.leaf = 0
    }
    pub fn frame(&mut self) -> V {
        let mut c = Canvas::new(&self.db["ui"], self.dark);
        self.layout(&mut c);
        let mut d = Canvas::new(&self.db["ui"], self.dark);
        if !self.dialog.is_empty() {
            self.dialogue(&mut d)
        }
        let palette = json!({"base":c.base,"muted":c.muted,"accent":c.accent,"line":c.line,"ink":c.ink,"card":c.card,"bg":c.bg,"soft":c.soft,"factor":c.factor,"night":c.night});
        let key = if self.picker.is_some() {
            "picker"
        } else {
            &self.dialog
        };
        let out = json!({"palette":palette,"body":c.finish(),"sheet":d.finish(),"effect":self.effect,"notice":self.notice,"reset":self.reset,"dark":self.db["ui"]["mode"]=="dark","key":key});
        self.notice.clear();
        self.reset = false;
        self.effect = V::Null;
        out
    }
}

mod calendar;
use views::wrap;
mod editor;
#[cfg(test)]
mod tests;
