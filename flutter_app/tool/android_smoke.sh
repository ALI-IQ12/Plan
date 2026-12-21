#!/usr/bin/env bash
set -euo pipefail
apk="${1:?Provide the signed release APK}"
package="${2:-iq.school.khattati.plan.art251}"
activity="$package/iq.school.khattati.plan.MainActivity"
app_dir="$(cd "$(dirname "$0")/.." && pwd)"
evidence="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/khattati-smoke"
mkdir -p "$evidence"

diagnostics() {
  timeout 10 adb exec-out screencap -p > "$evidence/failure.png" || true
  timeout 5 adb shell dumpsys window windows > "$evidence/windows.txt" || true
  timeout 5 adb logcat -d -s AndroidRuntime flutter ActivityTaskManager > "$evidence/logcat.txt" || true
  tail -n 35 "$evidence/logcat.txt" || true
}
trap 'if [[ $? != 0 ]]; then diagnostics; fi' EXIT

if [[ "$apk" != --installed ]]; then
  adb shell input keyevent KEYCODE_WAKEUP
  adb shell wm dismiss-keyguard
  adb shell svc wifi disable
  adb shell svc data disable
  adb install --no-incremental -r "$apk"
fi
adb logcat -c
adb shell am start -W -S -n "$activity" | tee "$evidence/start.txt"
grep -F 'Status: ok' "$evidence/start.txt"
pid="$(timeout 5 adb shell pidof "$package" | tr -d '\r')"
test -n "$pid"

same_process() {
  [[ "$(timeout 5 adb shell pidof "$package" | tr -d '\r')" == "$pid" ]]
}

cd "$app_dir"
if [[ -x "${RUNNER_TEMP:-}/tab-probe" && -n "${RUNNER_TEMP:-}" ]]; then
  cp "$RUNNER_TEMP/tab-probe" "$evidence/tab-probe"
else
  dart compile exe tool/tab_probe.dart -o "$evidence/tab-probe"
fi
check_tab() {
  local tab="$1" next="$2" snapshot="$evidence/$3.png" point
  for attempt in {1..12}; do
    same_process || return 1
    if timeout 15 adb exec-out screencap -p > "$snapshot" &&
       point="$("$evidence/tab-probe" "$snapshot" "$tab" "$next")"; then
      read -r x y <<< "$point"
      echo "Android: $tab → $next ($x, $y)"
      timeout 10 adb shell input tap "$x" "$y"
      sleep 2
      return 0
    fi
    sleep 2
  done
  echo "Could not confirm the $tab tab in $snapshot" >&2
  return 1
}
check_tab daily annual daily
check_tab annual calendar annual
check_tab calendar daily calendar
check_tab daily save returned
same_process
timeout 15 adb exec-out screencap -p > "$evidence/scope.png"
echo 'All three Flutter screens responded offline in the same process.'
