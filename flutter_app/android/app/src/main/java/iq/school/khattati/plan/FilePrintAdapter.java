package iq.school.khattati.plan;

import android.os.Bundle;
import android.os.CancellationSignal;
import android.os.ParcelFileDescriptor;
import android.print.PageRange;
import android.print.PrintAttributes;
import android.print.PrintDocumentAdapter;
import android.print.PrintDocumentInfo;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** Streams the immutable Rust PDF to the Android spooler without decoding
 * the complete grade into WebView bitmaps. The spooler handles page selection. */
final class FilePrintAdapter extends PrintDocumentAdapter {
    private final File pdf;
    private final int count;
    private final Runnable cleanup;
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    FilePrintAdapter(File pdf, int count, Runnable cleanup) {
        this.pdf=pdf;
        this.count=count;
        this.cleanup=cleanup;
    }
    @Override public void onLayout(PrintAttributes old, PrintAttributes current, CancellationSignal signal,
                                   LayoutResultCallback callback, Bundle extras) {
        if (signal.isCanceled()) { callback.onLayoutCancelled(); return; }
        callback.onLayoutFinished(new PrintDocumentInfo.Builder("Khattati.pdf")
            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).setPageCount(count).build(), false);
    }
    @Override public void onWrite(PageRange[] ranges, ParcelFileDescriptor dest,
                                  CancellationSignal signal, WriteResultCallback callback) {
        worker.execute(() -> {
            try (FileInputStream in = new FileInputStream(pdf);
                 ParcelFileDescriptor.AutoCloseOutputStream out = new ParcelFileDescriptor.AutoCloseOutputStream(dest)) {
                byte[] buffer = new byte[65536];
                int n;
                while (!signal.isCanceled() && (n=in.read(buffer))!=-1) out.write(buffer,0,n);
                out.flush();
            } catch (IOException e) {
                if (signal.isCanceled()) callback.onWriteCancelled();
                else callback.onWriteFailed("تعذّرت طباعة الملف");
                return;
            }
            if (signal.isCanceled()) callback.onWriteCancelled();
            else callback.onWriteFinished(new PageRange[]{PageRange.ALL_PAGES});
        });
    }
    @Override public void onFinish() {
        worker.execute(cleanup);
        worker.shutdown();
    }
}
