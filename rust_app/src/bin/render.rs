use khattati::App;
fn main() {
    let s =
        std::fs::read_to_string(std::env::args().nth(1).unwrap_or_default()).unwrap_or_default();
    let mut a = App::new(&s, "2026-10-05", false);
    for cmd in std::env::args().skip(2) {
        a.act(&cmd, "")
    }
    println!("{}", a.frame())
}
