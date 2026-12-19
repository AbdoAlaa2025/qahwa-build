package com.aladdinadv.qahwetmasryeen.saveshare;

import android.content.Context;
import android.content.Intent;

import java.lang.reflect.Method;

/**
 * تصدير واستيراد ملف الحفظ.
 * التصدير بيفتح منتقي «احفظ في» بتاع النظام (ACTION_CREATE_DOCUMENT)،
 * والاستيراد بيفتح منتقي الملفات (ACTION_OPEN_DOCUMENT) — الاتنين عبر Activity صغيرة
 * بتتنفّذ جوه نفس التطبيق، فمفيش بلجن ولا صلاحيات تخزين.
 * النص بيرجع لـGDScript عن طريق takeImportText().
 */
public final class SaveIO {

    /** نتيجة آخر تصدير: "ok" / "cancel" / "error:..." — فاضية معناها لسه شغال. */
    public static volatile String exportStatus = "";
    /** نتيجة آخر استيراد: "ok" / "cancel" / "error:..." */
    public static volatile String importStatus = "";
    /** آخر خطأ استيراد بالتفصيل. */
    public static volatile String lastError = "";

    private static volatile String pendingText = null;

    private SaveIO() {}

    static Context ctx() throws Exception {
        Class<?> at = Class.forName("android.app.ActivityThread");
        Method cur = at.getMethod("currentActivityThread");
        Object thread = cur.invoke(null);
        Method getApp = at.getMethod("getApplication");
        return (Context) getApp.invoke(thread);
    }

    static void setPendingText(String text) {
        pendingText = text;
    }

    /** بياخد النص ويفرّغه (مرة واحدة بس). */
    public static String takeImportText() {
        String t = pendingText;
        pendingText = null;
        return t == null ? "" : t;
    }

    /** بيفتح «احفظ الملف في»؛ النص بيتسلّم لـExportActivity. */
    public static boolean exportSave(String text, String filename) {
        exportStatus = "";
        lastError = "";
        try {
            Context c = ctx();
            Intent i = new Intent(c, ExportActivity.class);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            i.putExtra("text", text == null ? "" : text);
            i.putExtra("filename", filename == null ? "qahwa-save.json" : filename);
            c.startActivity(i);
            return true;
        } catch (Throwable t) {
            lastError = t.getClass().getSimpleName() + ": " + t.getMessage();
            exportStatus = "error";
            return false;
        }
    }

    /** بيفتح منتقي الملفات للاستيراد. */
    public static boolean startImport() {
        importStatus = "";
        lastError = "";
        try {
            Context c = ctx();
            Intent i = new Intent(c, ImportActivity.class);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            c.startActivity(i);
            return true;
        } catch (Throwable t) {
            lastError = t.getClass().getSimpleName() + ": " + t.getMessage();
            importStatus = "error";
            return false;
        }
    }

    /** "ok" / "cancel" / "error" / "" (لسه شغال) */
    public static String takeExportStatus() {
        String s = exportStatus;
        exportStatus = "";
        return s == null ? "" : s;
    }

    public static String takeImportStatus() {
        String s = importStatus;
        importStatus = "";
        return s == null ? "" : s;
    }

    public static String lastError() {
        return lastError == null ? "" : lastError;
    }
}
