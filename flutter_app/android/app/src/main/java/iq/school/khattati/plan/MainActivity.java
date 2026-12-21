package iq.school.khattati.plan;

import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.pdf.PdfRenderer;
import android.net.Uri;
import android.print.PrintAttributes;
import android.print.PrintManager;
import android.os.ParcelFileDescriptor;
import android.provider.DocumentsContract;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public final class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "iq.school.khattati.plan/state";
    private static final String STATE = "khattati.plan.v1";
    private static final int MAX_STATE_SIZE = 65536;
    private static final int CREATE_PDF = 26317;
    private static final ExecutorService FILE_WORK = Executors.newSingleThreadExecutor();
    private PendingPdf pendingPdf;
    private MethodChannel.Result destinationReply;
    private Uri destination;
    private static final int SELECT_PDF = 26318;

    private static final class PendingPdf {
        final byte[] data;
        final File course;
        final MethodChannel.Result reply;

        PendingPdf(byte[] data, File course, MethodChannel.Result reply) {
            this.data = data;
            this.course = course;
            this.reply = reply;
        }

        InputStream open() throws IOException {
            return course == null ? new ByteArrayInputStream(data) : new FileInputStream(course);
        }

        long length() {
            return course == null ? data.length : course.length();
        }
    }

    @Override
    public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        PlanDatabase storage = PlanDatabase.get(this);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), CHANNEL)
            .setMethodCallHandler((call, result) -> {
                switch (call.method) {
                    case "lunarHolidays":
                        java.util.List<String> bounds = call.arguments();
                        FILE_WORK.execute(() -> {
                            java.util.List<String> dates = new java.util.ArrayList<>();
                            try {
                                java.time.LocalDate start = java.time.LocalDate.parse(bounds.get(0));
                                java.time.LocalDate end = java.time.LocalDate.parse(bounds.get(1));
                                android.icu.util.IslamicCalendar lunar = new android.icu.util.IslamicCalendar(
                                    android.icu.util.TimeZone.getTimeZone("UTC"));
                                lunar.setCalculationType(android.icu.util.IslamicCalendar.CalculationType.ISLAMIC_UMALQURA);
                                for (int i=0; i<372 && !start.isAfter(end); ++i,start=start.plusDays(1)) {
                                    lunar.setTimeInMillis(start.toEpochDay() * 86400000L);
                                    int key = (lunar.get(android.icu.util.Calendar.MONTH)+1)*100
                                            + lunar.get(android.icu.util.Calendar.DAY_OF_MONTH);
                                    String title;
                                    int length = 1;
                                    switch (key) {
                                        case 1001: title="عيد الفطر"; length=3; break;
                                        case 1210: title="عيد الأضحى"; length=4; break;
                                        case 1218: title="عيد الغدير"; break;
                                        case 101: title="رأس السنة الهجرية"; break;
                                        case 110: title="يوم عاشوراء"; break;
                                        case 312: title="المولد النبوي الشريف"; break;
                                        default: continue;
                                    }
                                    dates.add(start + "|" + start.plusDays(length-1) + "|" + title);
                                }
                            } catch (RuntimeException ignored) { dates.clear(); }
                            runOnUiThread(() -> result.success(dates));
                        });
                        break;
                    case "readWorkspace":
                        FILE_WORK.execute(() -> {
                            try {
                                String data = storage.read(PlanDatabase.LINKED, null);
                                runOnUiThread(() -> result.success(data));
                            } catch (RuntimeException error) {
                                runOnUiThread(() -> result.error("read_failed", "Cannot open plans", null));
                            }
                        });
                        break;
                    case "writeWorkspace":
                        if (!(call.arguments instanceof String) || ((String) call.arguments).length() > 16777216) {
                            result.error("invalid_plan", "Invalid workspace", null);
                            return;
                        }
                        FILE_WORK.execute(() -> {
                            try {
                                storage.write(PlanDatabase.LINKED, (String) call.arguments);
                                runOnUiThread(() -> result.success(null));
                            } catch (RuntimeException error) {
                                runOnUiThread(() -> result.error("write_failed", "Cannot save plans", null));
                            }
                        });
                        break;
                    case "read":
                        FILE_WORK.execute(() -> {
                            try {
                                String old = getSharedPreferences("khattati", MODE_PRIVATE).getString(STATE, null);
                                String value = storage.read(PlanDatabase.FLUTTER, old);
                                runOnUiThread(() -> result.success(value));
                            } catch (RuntimeException e) {
                                runOnUiThread(() -> result.error("read_failed","Cannot load saved plan",null));
                            }
                        });
                        break;
                    case "write":
                        if (!(call.arguments instanceof String) || ((String) call.arguments).length() > MAX_STATE_SIZE) {
                            result.error("invalid_plan", "Invalid Khattati settings", null);
                            return;
                        }
                        FILE_WORK.execute(() -> {
                            try {
                                storage.write(PlanDatabase.FLUTTER, (String) call.arguments);
                                runOnUiThread(() -> result.success(null));
                            } catch (RuntimeException e) {
                                runOnUiThread(() -> result.error("write_failed","Cannot save plan",null));
                            }
                        });
                        break;
                    default:
                        result.notImplemented();
                }
            });

        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "iq.school.khattati.plan/documents")
            .setMethodCallHandler(this::handleDocument);
    }

    private void handleDocument(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
            case "choosePdf":
                if (destinationReply != null || destination != null || pendingPdf != null) {
                    result.error("busy", "Another document is active", null);
                    return;
                }
                destinationReply = result;
                try {
                    startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE).setType("application/pdf")
                        .putExtra(Intent.EXTRA_TITLE, (String)call.arguments), SELECT_PDF);
                } catch (RuntimeException error) {
                    destinationReply = null;
                    result.error("picker_failed", "Cannot select folder", null);
                }
                break;
            case "discardPdf":
                Uri unused = destination;
                destination = null;
                if (unused != null) FILE_WORK.execute(() -> discardEmpty(unused));
                result.success(null);
                break;
            case "cacheDir":
                result.success(getCacheDir().getAbsolutePath());
                break;
            case "encodePage":
                final byte[] pixels = call.argument("rgba");
                final int width = call.argument("width");
                final int height = call.argument("height");
                FILE_WORK.execute(() -> encodePage(pixels, width, height, result));
                break;
            case "writeSelected":
            case "printPdf":
            case "savePdf":
                boolean print = call.method.equals("printPdf");
                boolean selected = call.method.equals("writeSelected");
                if (selected && destination == null) {
                    result.error("missing_destination","Choose a file first",null);
                    return;
                }
                byte[] bytes = call.argument("bytes");
                String path = call.argument("path");
                String name = call.argument("name");
                Integer pages = call.argument("pages");
                if (pendingPdf != null || name == null || (print && path == null) ||
                    (path == null ? bytes == null || bytes.length < 10 : pages == null || pages < 1 || bytes != null)) {
                    result.error("invalid_document", "Invalid PDF or save already active", null);
                    return;
                }
                PendingPdf request = new PendingPdf(bytes, path == null ? null : new File(path), result);
                pendingPdf = request;
                if (selected) {
                    Uri target = destination;
                    FILE_WORK.execute(() -> {
                        try {
                            if (request.course != null) verifyCourse(request.course, pages);
                            writePdf(target, request);
                        } catch (RuntimeException | IOException error) {
                            discardEmpty(target);
                            runOnUiThread(() -> failBeforeSave(request, error));
                        }
                    });
                    destination = null;
                    pendingPdf = null;
                } else if (path == null) {
                    chooseDestination(request, name);
                } else {
                    FILE_WORK.execute(() -> {
                        try {
                            verifyCourse(request.course, pages);
                            runOnUiThread(() -> {
                                if (print) printCourse(request, name, pages);
                                else chooseDestination(request, name);
                            });
                        } catch (RuntimeException | IOException error) {
                            runOnUiThread(() -> failBeforeSave(request, error));
                        }
                    });
                }
                break;
            default:
                result.notImplemented();
        }
    }

    private void printCourse(PendingPdf request, String name, int pages) {
        try {
            if (isFinishing() || isDestroyed()) throw new IllegalStateException("Activity closed");
            getSystemService(PrintManager.class).print(name,
                new FilePrintAdapter(request.course, pages, () -> runOnUiThread(() -> {
                    pendingPdf = null;
                    request.reply.success(true);
                })),
                new PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build());
        } catch (RuntimeException error) {
            failBeforeSave(request, error);
        }
    }

    private void chooseDestination(PendingPdf request, String name) {
        try {
            if (isFinishing() || isDestroyed()) throw new IllegalStateException("Activity closed");
            Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("application/pdf")
                .putExtra(Intent.EXTRA_TITLE, name);
            startActivityForResult(intent, CREATE_PDF);
        } catch (RuntimeException error) {
            failBeforeSave(request, error);
        }
    }

    private void failBeforeSave(PendingPdf request, Exception error) {
        pendingPdf = null;
        request.reply.error("save_failed", error.getMessage(), null);
    }

    // Reopen the finished PDF with Android's independent reader before offering
    // it for download. The preview graphics alone must not count as lesson ink.
    private void verifyCourse(File file, int pages) throws IOException {
        File safe = file.getCanonicalFile();
        File dir = safe.getParentFile();
        if (!safe.getName().equals("course.pdf") || dir == null ||
            !dir.getName().startsWith("khattati-") || !getCacheDir().getCanonicalFile().equals(dir.getParentFile()) ||
            safe.length() == 0) {
            throw new IOException("Invalid course file");
        }
        try (ParcelFileDescriptor fd = ParcelFileDescriptor.open(safe, ParcelFileDescriptor.MODE_READ_ONLY);
             PdfRenderer pdf = new PdfRenderer(fd)) {
            if (pdf.getPageCount() != pages) throw new IOException("Unexpected page count");
            Bitmap sample = Bitmap.createBitmap(160, 226, Bitmap.Config.ARGB_8888);
            try {
                for (int i : new int[] {0, pages / 2, pages - 1}) {
                    sample.eraseColor(0xffffffff);
                    try (PdfRenderer.Page page = pdf.openPage(i)) {
                        page.render(sample, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);
                    }
                    if (!hasContent(sample)) throw new IOException("Empty rendered page");
                }
            } finally {
                sample.recycle();
            }
        }
    }

    private boolean hasContent(Bitmap page) {
        int ink = 0;
        for (int y = page.getHeight() / 7; y < page.getHeight() * 6 / 7; y++) {
            for (int x = 4; x < page.getWidth() - 4; x++) {
                if (((page.getPixel(x, y) >> 8) & 255) < 235 && ++ink > 12) return true;
            }
        }
        return false;
    }

    private void encodePage(byte[] rgba, int width, int height, MethodChannel.Result result) {
        Bitmap bitmap = null;
        try {
            if (rgba == null || width < 1 || height < 1 || rgba.length != (long) width * height * 4) {
                throw new IOException("Invalid page dimensions");
            }
            // Verify the body of every raw page, excluding the header and footer.
            int ink = 0;
            for (int y = height / 7; y < height * 6 / 7 && ink < 30; y += 3) {
                for (int x = width / 24; x < width * 23 / 24; x += 3) {
                    if ((rgba[(y * width + x) * 4 + 1] & 255) < 195) ink++;
                }
            }
            if (ink < 30) throw new IOException("Empty lesson");
            bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888);
            bitmap.copyPixelsFromBuffer(ByteBuffer.wrap(rgba));
            ByteArrayOutputStream output = new ByteArrayOutputStream(256 * 1024);
            if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 90, output)) {
                throw new IOException("Could not encode the page");
            }
            byte[] jpeg = output.toByteArray();
            runOnUiThread(() -> result.success(jpeg));
        } catch (RuntimeException | IOException error) {
            runOnUiThread(() -> result.error("image_failed", error.getMessage(), null));
        } finally {
            if (bitmap != null) bitmap.recycle();
        }
    }

    @Override
    public void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == SELECT_PDF && destinationReply != null) {
            MethodChannel.Result reply = destinationReply;
            destinationReply = null;
            destination = resultCode == RESULT_OK && data != null ? data.getData() : null;
            reply.success(destination != null);
            return;
        }
        if (requestCode != CREATE_PDF || pendingPdf == null) {
            return;
        }
        PendingPdf request = pendingPdf;
        pendingPdf = null;
        Uri uri = data == null ? null : data.getData();
        if (resultCode != RESULT_OK || uri == null) {
            request.reply.success(false);
            return;
        }
        FILE_WORK.execute(() -> writePdf(uri, request));
    }

    private void discardEmpty(Uri uri) {
        try (ParcelFileDescriptor fd = getContentResolver().openFileDescriptor(uri, "r")) {
            if (fd != null && fd.getStatSize() == 0) DocumentsContract.deleteDocument(getContentResolver(), uri);
        } catch (IOException | RuntimeException ignored) { }
    }

    private void writePdf(Uri uri, PendingPdf request) {
        try {
            final long expected = request.length();
            long written = 0;
            try (InputStream source = request.open();
                 OutputStream stream = getContentResolver().openOutputStream(uri, "w")) {
                if (stream == null || expected == 0) throw new IOException("Invalid destination or empty source");
                byte[] buffer = new byte[65536];
                int n;
                while ((n = source.read(buffer)) != -1) {
                    stream.write(buffer, 0, n);
                    written += n;
                }
                stream.flush();
            }
            if (written != expected) throw new IOException("Incomplete PDF");
            // A provider may expose only a write pipe. Check the actual size if it
            // supplies a seekable descriptor, and never accept a zero-byte result.
            long size = -1;
            try (ParcelFileDescriptor dest = getContentResolver().openFileDescriptor(uri, "r")) {
                if (dest != null) size = dest.getStatSize();
            } catch (IOException | SecurityException ignored) {
                // Write-only destinations cannot be reopened.
            }
            if (size >= 0 && size != expected) throw new IOException("Incorrect saved file length");
        } catch (RuntimeException | IOException error) {
            try {
                DocumentsContract.deleteDocument(getContentResolver(), uri);
            } catch (Exception ignored) {
                // Some storage providers do not support deletion.
            }
            runOnUiThread(() -> request.reply.error("save_failed", error.getMessage(), null));
            return;
        }
        runOnUiThread(() -> request.reply.success(true));
    }
}
