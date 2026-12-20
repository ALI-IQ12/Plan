package iq.school.khattati.plan;

import android.app.Activity;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.WindowInsets;
import android.widget.FrameLayout;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.Collections;

/** Private offline workspace with a fixed local origin and a narrow storage and print bridge. */
public final class PlannerActivity extends Activity {
    static final String CONTEXT = "planner.settings";
    private static final String ORIGIN = "https://appassets.androidplatform.net";
    private static final String START = ORIGIN + "/linked/index.html";
    private WebView planner;
    private PlannerBridge bridge;
    private byte[] context;

    @Override
    @SuppressWarnings("deprecation")
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        String settings = getIntent().getStringExtra(CONTEXT);
        if (settings == null) {
            finish();
            return;
        }
        context = settings.getBytes(StandardCharsets.UTF_8);
        planner = new WebView(this);
        planner.setBackgroundColor(Color.WHITE);
        FrameLayout frame = new FrameLayout(this);
        frame.addView(planner);
        setContentView(frame);
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            frame.setOnApplyWindowInsetsListener((view, insets) -> {
                android.graphics.Insets bars = insets.getInsets(WindowInsets.Type.systemBars()
                    | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                view.setPadding(bars.left, bars.top, bars.right, bars.bottom);
                return insets;
            });
            frame.requestApplyInsets();
        }
        WebSettings web = planner.getSettings();
        web.setAllowContentAccess(false);
        web.setAllowFileAccess(false);
        web.setDomStorageEnabled(true);
        web.setJavaScriptEnabled(true);
        web.setCacheMode(WebSettings.LOAD_NO_CACHE);
        web.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        bridge = new PlannerBridge(this);
        planner.addJavascriptInterface(bridge, "Khattati");
        planner.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
                return resource(request.getUrl());
            }

            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                if (!request.isForMainFrame()) return true;
                String target = request.getUrl().toString();
                if ((ORIGIN + "/exit").equals(target)) {
                    finish();
                }
                return true;
            }
        });
        planner.loadUrl(START);
    }

    private WebResourceResponse resource(Uri uri) {
        String path = uri.getPath();
        if (path != null && uri.toString().equals(ORIGIN + path)) {
            try {
                String mime;
                InputStream data;
                if (path.equals("/context.json")) {
                    mime = "application/json";
                    data = new ByteArrayInputStream(context);
                } else {
                    if (path.equals("/linked/index.html")) mime = "text/html";
                    else if (path.equals("/linked/style.css")) mime = "text/css";
                    else if (path.matches("/linked/(ui|model|paper)\\.js"))
                        mime = "application/javascript";
                    else if (path.matches("/(catalog|linked/(lessons|papers))\\.json")) mime = "application/json";
                    else if (path.matches("/(ReadexPro|Alexandria)-[457]00\\.ttf")) mime = "font/ttf";
                    else if (path.matches("/(planner|talk/[1-6]-[0-9]+|(folio|gallery)/[a-zA-Z-]+)\\.webp")) mime = "image/webp";
                    else return missing();
                    data = getAssets().open("flutter_assets/assets" + path);
                }
                return new WebResourceResponse(mime, "UTF-8", 200, "OK",
                    Collections.singletonMap("Content-Security-Policy",
                    "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; frame-src 'none'; object-src 'none'; base-uri 'none'"), data);
            } catch (IOException ignored) {
                return missing();
            }
        }
        return missing();
    }

    private static WebResourceResponse missing() {
        return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found",
            Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
    }

    @Override
    public void onBackPressed() {
        planner.evaluateJavascript("window.plannerBack && window.plannerBack()", handled -> {
            if (!"true".equals(handled)) finish();
        });
    }

    @Override
    protected void onDestroy() {
        if (planner != null) {
            planner.removeJavascriptInterface("Khattati");
            planner.destroy();
        }
        if (bridge != null) bridge.cancel();
        super.onDestroy();
    }
}
