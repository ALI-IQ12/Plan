# The editor calls Java via WebView and Rust resolves these names through JNI.
-keep class iq.school.khattati.plan.NativeCore { *; }
-keepclassmembers class iq.school.khattati.plan.PlannerBridge {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class iq.school.khattati.plan.PlanDatabase { *; }
