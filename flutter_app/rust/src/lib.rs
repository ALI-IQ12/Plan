//! Shared by Flutter (C ABI) and the Android offline editor (JNI).
mod pdf;

use jni::{
    objects::{JClass, JString},
    sys::{jboolean, jint, jstring},
    JNIEnv,
};
use serde_json::Value;
use std::ffi::{c_char, CStr, CString};
use std::path::Path;
use std::ptr;

// The clients supply the ordered teaching days after their local calendar exclusions.
// Return indexes, not rewritten dates. The caller can show and reject conflicts
// when a holiday covers a locked lesson or the term is too short.
fn allocate(req: &Value) -> Option<Vec<i32>> {
    let days: Vec<String> = serde_json::from_value(req.get("days")?.clone()).ok()?;
    let count = usize::try_from(req.get("count")?.as_u64()?).ok()?;
    if !(1..=1024).contains(&count) || days.len() > 372 || days.windows(2).any(|w| w[0] >= w[1]) {
        return None;
    }
    let constraints = |key: &str| -> Option<Vec<String>> {
        match req.get(key) {
            None => Some(vec![String::new(); count]),
            Some(v) => serde_json::from_value::<Vec<String>>(v.clone())
                .ok()
                .filter(|a| a.len() == count),
        }
    };
    let locks = constraints("locked")?;
    let limits = constraints("limits")?;
    let sequential = req.get("sequential").and_then(Value::as_bool).unwrap_or(false);
    let mut latest = vec![days.len(); count];
    let mut bound = days.len();
    // Reserve room for the sessions preceding each locked date.
    for i in (0..count).rev() {
        bound = bound.saturating_sub(1);
        if !locks[i].is_empty() {
            if let Ok(pos) = days.binary_search(&locks[i]) {
                bound = bound.min(pos);
            }
        }
        latest[i] = bound;
    }
    let mut cursor = 0;
    let mut slots = Vec::with_capacity(count);
    for i in 0..count {
        let target = if sequential { 0 } else { i * days.len().saturating_sub(1) / (count - 1).max(1) };
        cursor = cursor.max(latest[i].min(target));
        let minimum = if locks[i].is_empty() {
            &limits[i]
        } else {
            &locks[i]
        };
        while cursor < days.len() && days[cursor] < *minimum {
            cursor += 1;
        }
        slots.push(if cursor < days.len() {
            cursor as i32
        } else {
            -1
        });
        cursor += 1;
    }
    Some(slots)
}

fn schedule(json: &str) -> Option<String> {
    let req: Value = serde_json::from_str(json).ok()?;
    serde_json::to_string(&allocate(&req)?).ok()
}

/// # Safety
/// Input is a UTF-8, NUL-terminated request valid for this call. Release the
/// returned allocation once with kh_free. Null indicates an invalid request.
#[no_mangle]
pub unsafe extern "C" fn kh_schedule(input: *const c_char) -> *mut c_char {
    if input.is_null() {
        return ptr::null_mut();
    }
    std::panic::catch_unwind(|| {
        let output = schedule(CStr::from_ptr(input).to_str().ok()?)?;
        Some(CString::new(output).ok()?.into_raw())
    })
    .ok()
    .flatten()
    .unwrap_or(ptr::null_mut())
}
/// # Safety
/// Only accepts null or an outstanding result from kh_schedule.
#[no_mangle]
pub unsafe extern "C" fn kh_free(input: *mut c_char) {
    if !input.is_null() {
        drop(CString::from_raw(input))
    }
}
/// # Safety
/// Path is an app-created cache directory encoded as a UTF-8 C string.
#[no_mangle]
pub unsafe extern "C" fn kh_pdf(path: *const c_char, width: i32, height: i32, count: i32) -> i32 {
    if path.is_null() {
        return 0;
    }
    std::panic::catch_unwind(|| {
        let Ok(dir) = CStr::from_ptr(path).to_str() else {
            return 0;
        };
        i32::from(pdf::build(Path::new(dir), width, height, count).is_ok())
    })
    .unwrap_or(0)
}

#[no_mangle]
pub extern "system" fn Java_iq_school_khattati_plan_NativeCore_schedule(
    mut env: JNIEnv,
    _class: JClass,
    input: JString,
) -> jstring {
    let Ok(json) = env.get_string(&input) else {
        return ptr::null_mut();
    };
    let json: String = json.into();
    schedule(&json)
        .and_then(|s| env.new_string(s).ok())
        .map(|s| s.into_raw())
        .unwrap_or(ptr::null_mut())
}
#[no_mangle]
pub extern "system" fn Java_iq_school_khattati_plan_NativeCore_pdf(
    mut env: JNIEnv,
    _class: JClass,
    input: JString,
    width: jint,
    height: jint,
    count: jint,
) -> jboolean {
    let Ok(dir) = env.get_string(&input) else {
        return 0;
    };
    let path: String = dir.into();
    u8::from(pdf::build(Path::new(&path), width, height, count).is_ok())
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;
    #[test]
    fn placement() {
        let mut req = json!({"count":4,"days":["01","02","03","04","05","06","07"]});
        assert_eq!(allocate(&req).unwrap(), [0, 2, 4, 6]);
        req["sequential"] = json!(true);
        assert_eq!(allocate(&req).unwrap(), [0, 1, 2, 3]);
        req["sequential"] = json!(false);
        req["locked"] = json!(["", "", "03", ""]);
        assert_eq!(allocate(&req).unwrap(), [0, 1, 2, 6]);
        req["limits"] = json!(["", "", "07", "08"]);
        assert_eq!(allocate(&req).unwrap(), [0, 1, 2, -1]);
    }
    #[test]
    fn bounds() {
        assert_eq!(allocate(&json!({"days":[],"count":2})).unwrap(), [-1, -1]);
        assert_eq!(allocate(&json!({"days":["x"],"count":1})).unwrap(), [0]);
        assert!(allocate(&json!({"days":["02","01"],"count":2})).is_none());
        assert!(allocate(&json!({"days":["01"],"count":3,"locked":[]})).is_none());
        assert!(schedule("{}").is_none());
    }
}
