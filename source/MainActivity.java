package com.mustafasaber.notes;

import android.app.Activity;
import android.os.Bundle;
import android.view.ViewGroup;
import android.webkit.ValueCallback;
import android.webkit.WebSettings;
import android.webkit.WebView;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;

/**
 * One screen, one WebView, nothing else.
 *
 * The notes UI and all of the storage logic live in assets/index.html, which is
 * loaded from memory under a fixed local origin so that the WebView keeps the
 * notes in its own storage on this phone. The app asks for no permissions, so
 * it has no way to reach the network at all.
 */
public class MainActivity extends Activity {

    private static final String BASE = "https://notes.local/";
    private static final int BG = 0xFF060608;
    private static final String FALLBACK =
        "<html><body style=\"margin:0;background:#060608;color:#d6b25e;"
        + "font-family:sans-serif;padding:40px;direction:rtl\">"
        + "\u0645\u0634 \u0642\u0627\u062f\u0631 \u064a\u0641\u062a\u062d \u0627\u0644\u0645\u0644\u0627\u062d\u0637\u0627\u062a."
        + "</body></html>";

    private WebView web;

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);

        getWindow().setStatusBarColor(BG);
        getWindow().setNavigationBarColor(BG);

        web = new WebView(this);
        web.setBackgroundColor(BG);
        web.setOverScrollMode(WebView.OVER_SCROLL_NEVER);
        web.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setSupportZoom(false);
        s.setBuiltInZoomControls(false);
        s.setDisplayZoomControls(false);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setGeolocationEnabled(false);
        s.setTextZoom(100);

        setContentView(web);
        web.loadDataWithBaseURL(BASE, readAsset("index.html"), "text/html", "utf-8", null);
    }

    private String readAsset(String name) {
        InputStream in = null;
        try {
            in = getAssets().open(name);
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[16384];
            int n;
            while ((n = in.read(buf)) > 0) {
                out.write(buf, 0, n);
            }
            return new String(out.toByteArray(), "UTF-8");
        } catch (Exception e) {
            return FALLBACK;
        } finally {
            if (in != null) {
                try { in.close(); } catch (Exception ignored) { }
            }
        }
    }

    /** The page decides: close the confirm sheet, close the note, or let the app close. */
    @Override
    public void onBackPressed() {
        if (web == null) {
            closeApp();
            return;
        }
        web.evaluateJavascript("(window.__back?window.__back():'0')", new ValueCallback<String>() {
            @Override
            public void onReceiveValue(String value) {
                if (!"\"1\"".equals(value)) {
                    closeApp();
                }
            }
        });
    }

    private void closeApp() {
        super.onBackPressed();
    }

    @Override
    protected void onPause() {
        if (web != null) {
            web.onPause();
        }
        super.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (web != null) {
            web.onResume();
        }
    }

    @Override
    protected void onDestroy() {
        if (web != null) {
            web.destroy();
            web = null;
        }
        super.onDestroy();
    }
}
