package com.aladdinadv.qahwetmasryeen.saveshare;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;

/** شاشة شفافة بتفتح منتقي الملفات وتقرا نص الحفظ اللي اللاعب اختاره. */
public class ImportActivity extends Activity {

    private static final int REQ = 4702;
    private static final int MAX_BYTES = 4 * 1024 * 1024;

    private boolean launched = false;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        if (launched) {
            return;
        }
        launched = true;
        try {
            Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT);
            i.addCategory(Intent.CATEGORY_OPENABLE);
            i.setType("*/*");
            i.putExtra(Intent.EXTRA_MIME_TYPES,
                    new String[]{"application/json", "text/plain", "application/octet-stream"});
            startActivityForResult(i, REQ);
        } catch (Throwable t) {
            SaveIO.lastError = t.getClass().getSimpleName() + ": " + t.getMessage();
            SaveIO.importStatus = "error";
            finish();
        }
    }

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        super.onActivityResult(req, res, data);
        if (req != REQ || res != RESULT_OK || data == null || data.getData() == null) {
            if (SaveIO.importStatus.isEmpty()) {
                SaveIO.importStatus = "cancel";
            }
            finish();
            return;
        }
        Uri uri = data.getData();
        try {
            InputStream is = getContentResolver().openInputStream(uri);
            if (is == null) {
                SaveIO.lastError = "openInputStream returned null";
                SaveIO.importStatus = "error";
                finish();
                return;
            }
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int total = 0;
            int n;
            while ((n = is.read(buf)) > 0) {
                total += n;
                if (total > MAX_BYTES) {
                    is.close();
                    SaveIO.lastError = "file too big";
                    SaveIO.importStatus = "error";
                    finish();
                    return;
                }
                out.write(buf, 0, n);
            }
            is.close();
            SaveIO.setPendingText(new String(out.toByteArray(), "UTF-8"));
            SaveIO.importStatus = "ok";
        } catch (Throwable t) {
            SaveIO.lastError = t.getClass().getSimpleName() + ": " + t.getMessage();
            SaveIO.importStatus = "error";
        }
        finish();
    }

    @Override
    protected void onDestroy() {
        if (SaveIO.importStatus.isEmpty()) {
            SaveIO.importStatus = "cancel";
        }
        super.onDestroy();
    }
}
