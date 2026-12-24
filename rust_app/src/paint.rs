use crate::model::s;
use serde_json::{json, Value as V};
pub const W: &str = "#ffffff";
pub const GOLD: &str = "#ffda70";
pub const NAVY: &str = "#1a264d";
pub struct Canvas {
    pub ops: Vec<V>,
    pub hits: Vec<V>,
    pub height: i32,
    pub bg: &'static str,
    pub card: &'static str,
    pub ink: &'static str,
    pub accent: &'static str,
    pub base: &'static str,
    pub line: &'static str,
    pub soft: &'static str,
    pub muted: &'static str,
    pub night: bool,
    pub hue: &'static str,
    pub factor: f64,
}
impl Canvas {
    pub fn new(ui: &V, dark: bool) -> Self {
        let night = ui["mode"] == "dark" || ui["mode"] == "auto" && dark;
        let (hue, base, tint, soft) = match s(&ui["hue"]) {
            "jade" => ("jade", "#067769", "#81dfcb", "#e2f5f2"),
            "plum" => ("plum", "#70469e", "#d9baff", "#f4ebfa"),
            "blue" => ("blue", "#175dc9", "#97caff", "#e5efff"),
            _ => ("slate", "#394f98", "#c3cbff", "#f0f1fb"),
        };
        let (bg, card, ink, accent, line, soft, muted) = if night {
            (
                "#101e29", "#1d303d", "#f0f6fc", tint, "#344857", "#293d54", "#b6c6da",
            )
        } else {
            ("#f1f6f6", W, "#10264c", base, "#dbe3eb", soft, "#516680")
        };
        Self {
            ops: vec![],
            hits: vec![],
            height: 0,
            bg,
            card,
            ink,
            accent,
            base,
            line,
            soft,
            muted,
            night,
            hue,
            factor: match s(&ui["font"]) {
                "s" => 0.89,
                "l" => 1.13,
                _ => 1.0,
            },
        }
    }
    pub fn finish(self) -> V {
        json!({"ops":self.ops,"hits":self.hits,"h":self.height,"bg":self.bg})
    }
    pub fn hit(&mut self, x: i32, y: i32, w: i32, h: i32, a: impl AsRef<str>, name: &str) {
        self.hits.push(json!([x, y, w, h, a.as_ref(), name]))
    }
    pub fn bx(&mut self, x: i32, y: i32, w: i32, h: i32, r: i32, bg: &str, border: &str) {
        self.ops.push(json!(["b", x, y, w, h, r, bg, border]))
    }
    pub fn txt(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        st: impl AsRef<str>,
        sz: i32,
        b: bool,
        col: &str,
        right: bool,
    ) {
        self.ops.push(json!([
            "t",
            x,
            y,
            w,
            st.as_ref(),
            sz as f64 * self.factor,
            b,
            col,
            right
        ]))
    }
    pub fn mid(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        st: impl AsRef<str>,
        sz: i32,
        b: bool,
        col: &str,
    ) {
        self.txt(x, y, w, st, sz, b, col, false)
    }
    pub fn rt(&mut self, x: i32, y: i32, w: i32, st: impl AsRef<str>, sz: i32, b: bool, col: &str) {
        self.txt(x, y, w, st, sz, b, col, true)
    }
    pub fn img(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        h: i32,
        path: impl AsRef<str>,
        tint: &str,
        r: i32,
    ) {
        self.ops
            .push(json!(["i", x, y, w, h, path.as_ref(), tint, r]))
    }
    pub fn icon(&mut self, x: i32, y: i32, sz: i32, k: &str, col: &str) {
        if k == "ring" {
            self.bx(x - 8, y - 8, 16, 16, 8, col, "");
            self.bx(x - 6, y - 6, 12, 12, 6, self.card, "");
            return;
        }
        self.img(x - sz / 2, y - sz / 2, sz, sz, format!("i/{k}.png"), col, 0)
    }
    pub fn ib(&mut self, x: i32, y: i32, k: &str, col: &str, action: &str, label: &str) {
        self.icon(x, y, 20, k, col);
        self.hit(x - 19, y - 19, 38, 38, action, label)
    }
    pub fn card(&mut self, y: i32, h: i32) {
        self.bx(12, y + 3, 366, h, 19, "#090c2545", "");
        self.bx(12, y, 366, h, 19, self.card, self.line)
    }
    pub fn title(&mut self, y: i32, k: &str, st: &str) {
        self.icon(354, y, 20, k, self.accent);
        self.rt(115, y, 222, st, 16, true, self.ink)
    }
    pub fn btn(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        h: i32,
        k: &str,
        st: impl AsRef<str>,
        mode: u8,
        a: impl AsRef<str>,
    ) {
        let (bg, fg, edge) = match mode {
            1 => (self.base, W, ""),
            2 => (self.soft, self.accent, ""),
            3 => (GOLD, NAVY, ""),
            4 => ("#22ffffff", W, "#56ffffff"),
            5 => (self.card, "#b43250", self.line),
            _ => (self.card, self.ink, self.line),
        };
        let st = st.as_ref();
        self.bx(x, y, w, h, 12, bg, edge);
        if !k.is_empty() {
            self.icon(
                if st.is_empty() { x + w / 2 } else { x + w - 20 },
                y + h / 2,
                18,
                k,
                fg,
            )
        }
        self.mid(
            x + 7,
            y + h / 2,
            w - if k.is_empty() { 14 } else { 37 },
            st,
            if w < 145 { 12 } else { 13 },
            mode > 0,
            fg,
        );
        self.hit(x, y, w, h, a, st)
    }
}
