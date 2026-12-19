package com.aladdinadv.qahwetmasryeen.saveshare;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;

import java.io.OutputStream;

/** شاشة شفافة بتفتح «احفظ في» وتكتب النص في المكان اللي اللاعب اختاره. */
public class ExportActivity extends Activity {

    private static final int REQ = 4701;
    private boolean launched = false;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        if (launched) {
            return;
        }
        launched = true;
        try {
            Intent in = getIntent();
            Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT);
            i.addCategory(Intent.CATEGORY_OPENABLE);
            i.setType("application/json");
            i.putExtra(Intent.EXTRA_TITLE, in.getStringExtra("filename"));
            startActivityForResult(i, REQ);
        } catch (Throwable t) {
            SaveIO.lastError = t.getClass().getSimpleName() + ": " + t.getMessage();
            SaveIO.exportStatus = "error";
            finish();
        }
    }

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        super.onActivityResult(req, res, data);
        if (req != REQ) {
            if (SaveIO.exportStatus.isEmpty()) {
                SaveIO.exportStatus = "cancel";
            }
            finish();
            return;
        }
        if (res != RESULT_OK || data == null || data.getData() == null) {
            SaveIO.exportStatus = "cancel";
            finish();
            return;
        }
        Uri uri = data.getData();
        try {
            String text = getIntent().getStringExtra("text");
            if (text == null) {
                text = "";
            }
            OutputStream os = getContentResolver().openOutputStream(uri, "wt");
            if (os == null) {
                SaveIO.lastError = "openOutputStream returned null";
                SaveIO.exportStatus = "error";
                finish();
                return;
            }
            os.write(text.getBytes("UTF-8"));
            os.flush();
            os.close();
            SaveIO.exportStatus = "ok";
        } catch (Throwable t) {
            SaveIO.lastError = t.getClass().getSimpleName() + ": " + t.getMessage();
            SaveIO.exportStatus = "error";
        }
        finish();
    }

    @Override
    protected void onDestroy() {
        if (SaveIO.exportStatus.isEmpty()) {
            SaveIO.exportStatus = "cancel";
        }
        super.onDestroy();
    }
}
