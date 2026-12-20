package iq.school.khattati.plan;

import android.print.PrintAttributes;
import android.print.PrintManager;
import android.util.Base64;
import android.webkit.JavascriptInterface;
import android.widget.Toast;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.file.Files;

/** Only bundled, origin-restricted editor pages have access. There are no
 * caller-controlled file paths, SQL statements, intents or network operations. */
final class PlannerBridge {
    private final PlannerActivity activity;
    private final PlanDatabase db;
    private File job;
    private int count;
    private int width, height;

    PlannerBridge(PlannerActivity activity) {
        this.activity=activity;
        db=PlanDatabase.get(activity);
    }

    @JavascriptInterface public String restore(String old) {
        try {
            String data = db.read(PlanDatabase.LINKED,old);
            return data==null ? "" : data;
        } catch (RuntimeException e) { return "error"; }
    }
    @JavascriptInterface public boolean save(String state) {
        if (state==null || state.length()>16*1024*1024) return false;
        try { db.write(PlanDatabase.LINKED,state); return true; }
        catch (RuntimeException e) { return false; }
    }
    @JavascriptInterface public String allocate(String request) {
        return request!=null && request.length()<65536 ? NativeCore.schedule(request) : null;
    }
    @JavascriptInterface public synchronized boolean begin(int w, int h) {
        cancel();
        if (w<1 || h<1 || w>4096 || h>5000) return false;
        try {
            job=Files.createTempDirectory(activity.getCacheDir().toPath(),"khattati-linked-").toFile();
            count=0;
            width=w;
            height=h;
            return true;
        } catch (IOException e) { return false; }
    }
    @JavascriptInterface public synchronized boolean append(String base64) {
        if (job==null || count>=4096 || base64==null || base64.length()>12*1024*1024) return false;
        try (FileOutputStream out=new FileOutputStream(new File(job,count+".jpg"))) {
            out.write(Base64.decode(base64,Base64.DEFAULT));
            count++;
            return true;
        } catch (IOException | IllegalArgumentException e) { return false; }
    }
    @JavascriptInterface public synchronized boolean finish() {
        if(job==null || !NativeCore.pdf(job.getAbsolutePath(),width,height,count)) return false;
        final File dir=job;
        final int pages=count;
        job=null;
        activity.runOnUiThread(()->{
            try {
                if (activity.isFinishing() || activity.isDestroyed()) { clear(dir);return; }
                PrintManager pm=activity.getSystemService(PrintManager.class);
                pm.print("خطتي", new FilePrintAdapter(new File(dir,"course.pdf"),pages,()->clear(dir)),
                    new PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build());
            } catch (RuntimeException ex) {
                clear(dir);
                Toast.makeText(activity,"تعذّر فتح نافذة الطباعة",Toast.LENGTH_LONG).show();
            }
        });
        return true;
    }
    @JavascriptInterface public synchronized void cancel() {
        if (job!=null) clear(job);
        job=null;
    }
    private static void clear(File dir) {
        File[] files=dir.listFiles();
        if(files!=null) for(File file:files) file.delete();
        dir.delete();
    }
}
