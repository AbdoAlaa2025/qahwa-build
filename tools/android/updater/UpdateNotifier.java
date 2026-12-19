package com.aladdinadv.qahwetmasryeen.updater;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.os.Build;
import org.json.JSONObject;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;

/** إشعار واحد لكل نسخة جديدة، والتطبيق مقفول. فحص خفيف كل ٦ ساعات بـAlarmManager (مش RTC_WAKEUP). */
public final class UpdateNotifier {
    public static final String ACTION_CHECK = "com.aladdinadv.qahwetmasryeen.UPDATE_CHECK";
    private static final String CHANNEL = "qahwa_updates";
    private static final int NOTIF_ID = 7701;
    private static final String PREFS = "qahwa_update_notify";
    private static final String KEY_LAST = "last_announced_code";
    private static final long EVERY = 6L * 60L * 60L * 1000L;
    // قهوة: الفيد اللي التطبيق نفسه بيقراه
    private static final String FEED = "https://raw.githubusercontent.com/AbdoAlaa2025/qahwa-releases/main/update_manifest.json";
    private static final String CODE_KEY = "version_code";

    private UpdateNotifier() {}

    /** نقطة الدخول من GDScript: بتجيب الـContext بنفس طريقة Installer وتظبّط الفحص. */
    public static void install() {
        try { schedule(ctx()); } catch (Throwable ignored) {}
    }

    /** الـApplication context من غير Activity: نفس حيلة Installer.ctx() اللي شغالة عندنا. */
    static Context ctx() throws Exception {
        Class<?> at = Class.forName("android.app.ActivityThread");
        Object thread = at.getMethod("currentActivityThread").invoke(null);
        return (Context) at.getMethod("getApplication").invoke(thread);
    }

    public static void schedule(Context ctx) {
        try {
            AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
            Intent i = new Intent(ctx, UpdateCheckReceiver.class).setAction(ACTION_CHECK);
            int flags = PendingIntent.FLAG_UPDATE_CURRENT;
            if (Build.VERSION.SDK_INT >= 23) flags |= PendingIntent.FLAG_IMMUTABLE;
            PendingIntent pi = PendingIntent.getBroadcast(ctx, 7701, i, flags);
            if (am != null) am.setInexactRepeating(AlarmManager.RTC, System.currentTimeMillis() + EVERY, EVERY, pi);
        } catch (Throwable ignored) {}
    }

    static int installedCode(Context ctx) {
        try {
            PackageInfo p = ctx.getPackageManager().getPackageInfo(ctx.getPackageName(), 0);
            return Build.VERSION.SDK_INT >= 28 ? (int) p.getLongVersionCode() : p.versionCode;
        } catch (Throwable t) { return 0; }
    }

    static boolean canPost(Context ctx) {
        if (Build.VERSION.SDK_INT < 33) return true;
        try {
            return ctx.checkSelfPermission("android.permission.POST_NOTIFICATIONS")
                    == android.content.pm.PackageManager.PERMISSION_GRANTED;
        } catch (Throwable t) { return true; }
    }

    public static void checkAndNotify(Context ctx) {
        try {
            JSONObject o = new JSONObject(fetch(FEED));
            int newest = o.optInt(CODE_KEY, -1);
            int installed = installedCode(ctx);
            if (newest <= 0 || installed <= 0 || newest <= installed) return;
            SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            if (sp.getInt(KEY_LAST, 0) >= newest) return;
            if (!canPost(ctx)) return;               // الإذن مقفول: منسجلش حاجة عشان يتكلم أول ما يتفتح
            post(ctx, o.optString("version_name", ""), newest);
            sp.edit().putInt(KEY_LAST, newest).apply();
        } catch (Throwable ignored) { /* شبكة: الفحص الجاي بيحاول */ }
    }

    private static void post(Context ctx, String versionName, int code) {
        try {
            NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm == null) return;
            if (Build.VERSION.SDK_INT >= 26) {
                NotificationChannel ch = new NotificationChannel(CHANNEL, "تحديثات قهوة المصريين", NotificationManager.IMPORTANCE_DEFAULT);
                ch.setDescription("إشعار واحد لما تبقى فيه نسخة جديدة.");
                nm.createNotificationChannel(ch);
            }
            Intent open = ctx.getPackageManager().getLaunchIntentForPackage(ctx.getPackageName());
            if (open == null) return;
            open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            int flags = PendingIntent.FLAG_UPDATE_CURRENT;
            if (Build.VERSION.SDK_INT >= 23) flags |= PendingIntent.FLAG_IMMUTABLE;
            PendingIntent pi = PendingIntent.getActivity(ctx, 0, open, flags);
            String title = "فيه تحديث جديد لقهوة المصريين";
            String text = (versionName.isEmpty() ? "" : "النسخة " + versionName + " جاهزة. ") + "اضغط هنا تحدّث اللعبة.";
            Notification.Builder b = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(ctx, CHANNEL) : new Notification.Builder(ctx);
            b.setSmallIcon(android.R.drawable.stat_notify_sync)
             .setContentTitle(title).setContentText(text)
             .setStyle(new Notification.BigTextStyle().bigText(text))
             .setContentIntent(pi).setAutoCancel(true).setOnlyAlertOnce(true);
            nm.notify(NOTIF_ID, b.build());
        } catch (Throwable ignored) {}
    }

    private static String fetch(String url) throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
        c.setConnectTimeout(15000); c.setReadTimeout(20000); c.setInstanceFollowRedirects(true);
        try {
            if (c.getResponseCode() != 200) throw new IllegalStateException("HTTP " + c.getResponseCode());
            InputStream in = c.getInputStream(); ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192]; int n;
            while ((n = in.read(buf)) > 0) { out.write(buf, 0, n); if (out.size() > 512 * 1024) break; }
            in.close(); return out.toString("UTF-8");
        } finally { c.disconnect(); }
    }
}
