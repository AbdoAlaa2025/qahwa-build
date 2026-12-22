package com.aladdinadv.qahwetmasryeen.updater;

import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;

import androidx.core.content.FileProvider;

import java.io.File;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

/**
 * QahwaUpdateInstaller — Godot 4 Android plugin.
 *
 * Hands a downloaded APK to the Android package installer through a FileProvider
 * content:// URI. The final install confirmation is always a system dialog: this
 * plugin cannot and does not install silently.
 */
public class UpdateInstaller extends GodotPlugin {

    // لازم يطابق authority الـFileProvider في المانيڤست بالحرف: <package>.fileprovider
    // كان ".updates" — مفيش provider بالـauthority ده، فـgetUriForFile كان بيرمي
    // والاستثناء كان بيتبلع، فالزر ما بيعملش حاجة
    private static final String AUTHORITY_SUFFIX = ".fileprovider";

    public UpdateInstaller(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "QahwaUpdateInstaller";
    }

    /** هل التطبيق مسموح له يطلب تثبيت حزم؟ (أندرويد 8+) */
    @UsedByGodot
    public boolean canInstallPackages() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            return getActivity().getPackageManager().canRequestPackageInstalls();
        }
        return true;
    }

    /** يفتح شاشة السماح بالتثبيت من مصادر غير معروفة لهذا التطبيق. */
    @UsedByGodot
    public boolean openInstallSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return false;
        }
        try {
            Intent intent = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES);
            intent.setData(Uri.parse("package:" + getActivity().getPackageName()));
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            getActivity().startActivity(intent);
            return true;
        } catch (Exception e) {
            android.util.Log.i("QahwaUpdate", "installApk FAILED: " + e);
            return false;
        }
    }

    /** installApk("/data/user/0/<pkg>/files/updates/qahwa-2.apk") */
    @UsedByGodot
    public boolean installApk(String absolutePath) {
        try {
            File apk = new File(absolutePath);
            if (!apk.exists() || apk.length() == 0) {
                return false;
            }
            Context ctx = getActivity().getApplicationContext();
            String authority = ctx.getPackageName() + AUTHORITY_SUFFIX;
            Uri uri = FileProvider.getUriForFile(ctx, authority, apk);

            android.util.Log.i("QahwaUpdate", "installApk uri=" + uri);
            Intent intent = new Intent(Intent.ACTION_VIEW);
            intent.setDataAndType(uri, "application/vnd.android.package-archive");
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            getActivity().startActivity(intent);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    /** أول ما التطبيق يفتح: بنظبّط فحص التحديث في الخلفية كل ٦ ساعات (مش RTC_WAKEUP). */
    @Override
    public void onMainActivityOnCreate(android.app.Activity activity) {
        super.onMainActivityOnCreate(activity);
        UpdateNotifier.schedule(activity);
    }
}
