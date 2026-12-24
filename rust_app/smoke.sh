#!/usr/bin/env bash
set -euo pipefail
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
mkdir -p evidence
export ANDROID_AVD_HOME="$RUNNER_TEMP/avd"
mkdir -p "$ANDROID_AVD_HOME"
image='system-images;android-35;google_apis;x86_64'
sdkmanager "platform-tools" emulator "$image"
echo no | avdmanager create avd -f -n khattati -k "$image" -d pixel_6
sed -i -E 's/^hw.lcd.width.*/hw.lcd.width=1170/;s/^hw.lcd.height.*/hw.lcd.height=2532/;s/^hw.lcd.density.*/hw.lcd.density=480/' "$ANDROID_AVD_HOME/khattati.avd/config.ini"
if [[ -c /dev/kvm ]]; then sudo chmod a+rw /dev/kvm; fi
"$ANDROID_HOME/emulator/emulator" -avd khattati -no-window -gpu swangle -feature -Vulkan -noaudio -no-boot-anim -no-snapshot >"$RUNNER_TEMP/avd.log" 2>&1 &
emu=$!
trap 'adb logcat -b crash -d | tail -100; tail -12 "$RUNNER_TEMP/avd.log"; timeout 5 adb emu kill || kill "$emu" || true' EXIT
for attempt in {1..100}; do
    kill -0 "$emu"
    if [[ "$(timeout 6 adb shell getprop sys.boot_completed 2>/dev/null | tr -d "\r")" == 1 ]]; then break; fi
    sleep 3
done
adb shell wm dismiss-keyguard
adb shell svc wifi disable
adb shell svc data disable
adb shell settings put global animator_duration_scale 0
adb shell settings put system font_scale 1.0
app=iq.school.khattati.plan.art251
if [[ -f previous.apk ]]; then adb install --no-incremental previous.apk | grep Success; fi
adb install --no-incremental -r "$1" | grep Success
adb shell am start -W -n "$app/iq.school.khattati.plan.MainActivity"
sleep 4
snap(){
  sleep 0.6
  adb shell pidof "$app"
  adb exec-out screencap -p > "evidence/$1.png"
}
tap(){
 adb shell uiautomator dump /sdcard/window.xml >/dev/null
 adb exec-out cat /sdcard/window.xml > /tmp/window.xml
 python3 - "$1" <<'PY'
import re,sys,subprocess,xml.etree.ElementTree as ET
items=[node.attrib for node in ET.parse('/tmp/window.xml').iter('node')]
for row in items:
 if row.get('content-desc') == sys.argv[1] or (sys.argv[1].startswith("تصميم الورقة") and row.get("content-desc", "").startswith("تصميم الورقة ·")):
  x,y,r,b=map(int,re.findall(r'\d+',row['bounds']))
  print("Tap",sys.argv[1],row["bounds"])
  subprocess.run(['adb','shell','input','tap',str((x+r)//2),str((y+b)//2)],check=True)
  break
else:
 print([row.get('content-desc') for row in items][:22])
 raise SystemExit('Control not found: '+sys.argv[1])
PY
 local result=$?
 sleep 0.7
 return "$result"
}
restart(){
 adb shell am force-stop "$app"
 adb shell am start -W -n "$app/iq.school.khattati.plan.MainActivity"
 sleep 3
}
check_zoom(){
  tap 'تكبير'
  snap "$1-fit"
  tap 'تكبير الورقة'
  snap "$1-plus"
  adb shell input swipe 400 900 750 1300 400
  snap "$1-pan"
  tap 'ملاءمة الورقة'
  tap 'تمّ'
}
snap daily
tap 'بداية الدوام'
snap settings
tap 'المحافظة'
snap provinces
tap 'البصرة'
tap 'بداية الدوام'
snap datepicker
tap 'الشهر التالي'
tap 'إغلاق'
tap 'إغلاق'
tap 'بيانات المعلّم'
snap profile
tap 'اسم المعلّم'
snap input
restart
tap 'اختر الصف الدراسي'
snap grades
adb shell input keyevent 4
sleep 1
tap 'الخطة السنوية'
snap annual
tap 'التقويم العراقي'
snap calendar
tap 'الخطة اليومية'
tap 'تغيير الدرس'
snap lessons
adb shell input keyevent 4
sleep 1
adb shell input swipe 580 2000 580 300 950
sleep 2
snap paper
tap 'تكبير'
snap integers
check_zoom daily
tap 'إغلاق'
snap restored
restart
tap 'تعديل الخطة'
adb shell input swipe 580 2000 580 300 950
sleep 1
snap editor
tap 'التهيئة'
tap 'تعديل النص'
snap paragraph
restart
tap 'الخطة السنوية'
adb shell input swipe 580 2000 580 400 950
sleep 2
snap annualpaper
tap 'تكبير'
snap schedule
check_zoom annual
tap 'الصفحة التالية'
snap schedule2
tap 'تكبير الصفحة ٢'
snap secondPage
restart
tap 'اختر الصف الدراسي'
snap grades
tap 'الصف الرابع الابتدائي'
snap fourth
tap 'تغيير الدرس'
snap topics
adb shell input keyevent 4
sleep 1
tap 'الخطة السنوية'
snap grade4year
tap 'التقويم العراقي'
snap grade4calendar
tap 'الخطة اليومية'
tap 'حفظ الخطة'
snap save
tap 'الصف كاملًا بدون يوم وتاريخ'
snap course
sleep 2
snap coursecheck
adb shell uiautomator dump /sdcard/check.xml >/dev/null
adb exec-out cat /sdcard/check.xml > /tmp/check.xml
grep -q 'معاينة الورقة' /tmp/check.xml
python3 - <<'PY'
import subprocess
image="evidence/coursecheck.png"
# The sheet contains dark text, colored grid and decorative artwork.
import shutil
if not shutil.which("convert"):
 subprocess.run(["sudo","apt-get","update","-qq"],check=True)
 subprocess.run(["sudo","apt-get","install","-y","imagemagick"],check=True)
pixels=subprocess.check_output(["convert",image,"-crop","900x520+135+1440","+repage","-colorspace","Gray","-depth","8","gray:-"])
count=sum(p<178 for p in pixels)
print("Non-white A4 pixels:",count)
assert count>4000
# Check the dimmed background and the restored scroll position after a modal closes.
def screenshot(file, region):
 return subprocess.check_output(["convert","evidence/"+file+".png","-crop",region,"+repage","-colorspace","Gray","-depth","8","gray:-"])
assert len(set(screenshot("grades","980x610+95+200")))>40, "lost underlying screen"
region="960x1520+105+380"
before,after=[screenshot(file,region) for file in ("paper","restored")]
assert sum(abs(v-w)>30 for v,w in zip(before,after))<len(before)*.05, "lost scroll position"
print("Verified dimmed content and restored scroll position")
def paper(file):
 return subprocess.check_output(["convert","evidence/"+file+".png","-crop","960x1220+105+620","+repage","-colorspace","Gray","-depth","8","gray:-"])
for name in ["daily","annual"]:
 fit,plus,pan=[paper(name+"-"+suffix) for suffix in ("fit","plus","pan")]
 for shot in (fit,plus,pan):
  assert sum(value<178 for value in shot)>5000, "blank zoom: "+name
 assert sum(abs(v-w)>30 for v,w in zip(fit,plus))>7500
 assert sum(abs(v-w)>30 for v,w in zip(plus,pan))>7500
 assert sum(abs(v-w)>30 for v,w in zip(fit,paper("secondPage")))>7500, "page 2 did not open"
 print("Verified "+name+" page content, scale and pan")
PY
# The course dialog always exposes the active design, independent of scroll velocity.
tap 'تصميم الورقة · هندسة ورسوم'
snap designs
adb shell input keyevent 4
sleep 1
tap 'حفظ PDF'
adb exec-out screencap -p > evidence/progress.png
for i in {1..90}; do
    if adb shell dumpsys window | grep 'mCurrentFocus' | grep -iq documentsui;then break;fi
    sleep 2
done
snap prepared
adb shell dumpsys window | grep 'mCurrentFocus' | grep -i documentsui
adb shell input keyevent 4
sleep 1
adb shell pidof "$app"

adb shell am start -W -a android.settings.APPLICATION_DETAILS_SETTINGS -d "package:$app"
sleep 2
adb exec-out screencap -p > evidence/installed.png
adb shell input keyevent HOME
sleep 2
adb shell input swipe 550 2230 550 300 420
sleep 2
adb exec-out screencap -p > evidence/launcher.png
adb shell input swipe 550 2080 550 440 450
sleep 2
adb exec-out screencap -p > evidence/launcher2.png
