use super::*;
use jni::{
    objects::{JClass, JString},
    sys::{jboolean, jint, jstring},
    JNIEnv,
};
use std::sync::Mutex;
static APP: Mutex<Option<App>> = Mutex::new(None);
fn input(env: &mut JNIEnv, x: &JString) -> String {
    env.get_string(x).map(|s| s.into()).unwrap_or_default()
}
fn output(env: &mut JNIEnv, st: String) -> jstring {
    env.new_string(st)
        .map(|s| s.into_raw())
        .unwrap_or(std::ptr::null_mut())
}
#[no_mangle]
pub extern "system" fn Java_iq_school_khattati_plan_MainActivity_start(
    mut env: JNIEnv,
    _: JClass,
    data: JString,
    day: JString,
    dark: jboolean,
) {
    let (saved, today) = (input(&mut env, &data), input(&mut env, &day));
    let a = App::new(&saved, &today, dark != 0);
    *APP.lock().unwrap() = Some(a);
}
#[no_mangle]
pub extern "system" fn Java_iq_school_khattati_plan_MainActivity_dispatch(
    mut env: JNIEnv,
    _: JClass,
    action: JString,
    value: JString,
) -> jstring {
    let (a, v) = (input(&mut env, &action), input(&mut env, &value));
    let mut lock = APP.lock().unwrap();
    let app = lock.as_mut().unwrap();
    app.act(&a, &v);
    let mut result = app.frame();
    if app.dirty {
        result["save"] = json!(app.db.to_string());
        app.dirty = false
    }
    output(&mut env, result.to_string())
}
#[no_mangle]
pub extern "system" fn Java_iq_school_khattati_plan_MainActivity_sheets(
    mut env: JNIEnv,
    _: JClass,
    topic: jint,
    mode: jint,
) -> jstring {
    let lock = APP.lock().unwrap();
    let a = lock.as_ref().unwrap();
    let pages = a.sheet(
        a.design(),
        if topic < 0 { a.at } else { topic as usize },
        mode as usize,
    );
    output(&mut env, V::Array(pages).to_string())
}
#[no_mangle]
pub extern "system" fn Java_iq_school_khattati_plan_MainActivity_pdf(
    mut env: JNIEnv,
    _: JClass,
    path: JString,
    count: jint,
) -> jboolean {
    let dir = input(&mut env, &path);
    pdf::build(std::path::Path::new(&dir), 1190, 1684, count).is_ok() as jboolean
}
