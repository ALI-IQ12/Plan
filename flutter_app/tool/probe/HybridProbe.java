package iq.school.khattati.probe;

import android.app.Activity;
import android.app.Instrumentation;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.pdf.PdfRenderer;
import android.os.Bundle;
import android.os.ParcelFileDescriptor;
import android.util.Log;
import java.io.File;
import java.io.FileOutputStream;
import java.lang.reflect.Method;
import java.lang.reflect.InvocationTargetException;
import java.nio.file.Files;

/** Runs only against a fresh emulator install, signed with a disposable CI key. */
public final class HybridProbe extends Instrumentation {
    @Override public void onCreate(Bundle args) {
        super.onCreate(args);
        start();
    }

    @Override public void onStart() {
        Bundle result = new Bundle();
        try {
            checkDatabase();
            checkEngine();
            result.putString("hybrid", "passed");
            finish(Activity.RESULT_OK, result);
        } catch (Throwable problem) {
            result.putString("failure", Log.getStackTraceString(problem));
            finish(Activity.RESULT_CANCELED, result);
        }
    }

    private Method method(String name, String method, Class<?>... args) throws Exception {
        Class<?> target = Class.forName("iq.school.khattati.plan." + name, true, getTargetContext().getClassLoader());
        Method m = target.getDeclaredMethod(method, args);
        m.setAccessible(true);
        return m;
    }

    private static void check(boolean valid) {
        if (!valid) throw new AssertionError("Hybrid verification failed");
    }

    private void checkDatabase() throws Exception {
        Object db = method("PlanDatabase", "get", Context.class).invoke(null, getTargetContext());
        Method read = method("PlanDatabase", "read", String.class, String.class);
        Method write = method("PlanDatabase", "write", String.class, String.class);
        String settings = "{\"dark\":false,\"annual\":{\"grade\":6}}";
        StringBuilder text = new StringBuilder("{\"plans\":{\"6\":{\"notes\":\"");
        for (int i=0; i<250000; ++i) text.append("خطتي ");
        String plans = text.append("\"}}}").toString();
        check(settings.equals(read.invoke(db, "settings", settings)));
        check(plans.equals(read.invoke(db, "linked_plans", plans)));
        check(plans.equals(read.invoke(db, "linked_plans", null)));
        try {
            write.invoke(db, "linked_plans", "{}");
            throw new AssertionError("Invalid update accepted");
        } catch (InvocationTargetException rejected) {
            check(rejected.getCause() instanceof IllegalArgumentException);
        }
        check(plans.equals(read.invoke(db, "linked_plans", null)));
        String replacement = "{\"plans\":{}}";
        write.invoke(db, "linked_plans", replacement);
        check(replacement.equals(read.invoke(db, "linked_plans", plans)));
        check(settings.equals(read.invoke(db, "settings", "{}")));
    }

    private void checkEngine() throws Exception {
        String request = "{\"days\":[\"2026-10-01\",\"2026-10-04\",\"2026-10-05\"],\"count\":2}";
        check("[0,2]".equals(method("NativeCore", "schedule", String.class).invoke(null, request)));
        File dir = Files.createTempDirectory(getTargetContext().getCacheDir().toPath(), "probe-").toFile();
        Bitmap page = Bitmap.createBitmap(128, 180, Bitmap.Config.ARGB_8888);
        page.eraseColor(0xff008800);
        try (FileOutputStream out = new FileOutputStream(new File(dir, "0.jpg"))) {
            check(page.compress(Bitmap.CompressFormat.JPEG, 92, out));
        }
        Method make = method("NativeCore", "pdf", String.class, int.class, int.class, int.class);
        check(Boolean.TRUE.equals(make.invoke(null, dir.getAbsolutePath(), 128, 180, 1)));
        try (ParcelFileDescriptor file = ParcelFileDescriptor.open(new File(dir, "course.pdf"), ParcelFileDescriptor.MODE_READ_ONLY);
             PdfRenderer pdf = new PdfRenderer(file); PdfRenderer.Page sheet = pdf.openPage(0)) {
            check(pdf.getPageCount()==1);
            page.eraseColor(0xffffffff);
            sheet.render(page, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT);
            check((page.getPixel(64,90) & 255)<30);
        }
        page.recycle();
    }
}
