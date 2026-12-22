package com.aladdinadv.qahwetmasryeen.installer;

import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.provider.Settings;

import androidx.core.content.FileProvider;

import java.io.File;
import java.lang.reflect.Method;

/**
 * تركيب تحديث من جوه اللعبة: content:// عن طريق FileProvider (اللي godot-lib بيعمله
 * أصلًا بauthority <package>.fileprovider) + intent تثبيت النظام.
 * كلاس عادي بيتجمع مع البناء — مش بلجن Godot.
 */
public final class Installer {

    private Installer() {}

    private static Context ctx() throws Exception {
        Class<?> at = Class.forName("android.app.ActivityThread");
        Method cur = at.getMethod("currentActivityThread");
        Object thread = cur.invoke(null);
        Method getApp = at.getMethod("getApplication");
        return (Context) getApp.invoke(thread);
    }

    /** هل مسموح للتطبيق يطلب تثبيت حزم؟ (أندرويد 8+) */
    public static boolean canInstall() {
        try {
            Context c = ctx();
            if (android.os.Build.VERSION.SDK_INT >= 26) {
                return c.getPackageManager().canRequestPackageInstalls();
            }
            return true;
        } catch (Exception e) {
            android.util.Log.i("QahwaUpdate", "Installer.canInstall FAILED: " + e);
            return false;
        }
    }

    /** شاشة «تثبيت تطبيقات من مصادر غير معروفة» للتطبيق ده. */
    public static void openPermission() {
        try {
            Context c = ctx();
            Intent i = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES);
            i.setData(Uri.parse("package:" + c.getPackageName()));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            c.startActivity(i);
        } catch (Exception e) {
            // مفيش حاجة نعملها
        }
    }

    /** بيسلّم الـAPK لمثبّت النظام؛ أندرويد بيعرض نافذة تأكيد. */
    public static boolean install(String absPath) {
        android.util.Log.i("QahwaUpdate", "Installer.install start path=" + absPath);
        try {
            File f = new File(absPath);
            if (!f.exists() || f.length() <= 0) {
                return false;
            }
            Context c = ctx();
            Uri uri = FileProvider.getUriForFile(c, c.getPackageName() + ".fileprovider", f);
            Intent i = new Intent(Intent.ACTION_VIEW);
            i.setDataAndType(uri, "application/vnd.android.package-archive");
            i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            c.startActivity(i);
            return true;
        } catch (Exception e) {
            // مفيش بلع صامت: سبب فشل التثبيت لازم يبان في اللوج
            android.util.Log.i("QahwaUpdate", "Installer.install FAILED: " + e);
            return false;
        }
    }
}
