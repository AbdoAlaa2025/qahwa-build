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
import android.util.Log;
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
    // قهوة: قايمة الإصدارات الحقيقية. الرقم اللي بيحدد «فيه تحديث» هو tag_name
    // (v0.7.9) مقارنة بـversionName المثبتة — مش versionCode من جسم المانيفست.
    private static final String RELEASES = "https://api.github.com/repos/AbdoAlaa2025/qahwa-releases/releases?per_page=100";
    // احتياطي: لو القايمة رجعت فاضية أو مش مفهومة
    private static final String FEED = "https://raw.githubusercontent.com/AbdoAlaa2025/qahwa-releases/main/update_manifest.json";
    private static final String CODE_KEY = "version_code";

    private static final String TAG = "QahwaUpdate";

    private UpdateNotifier() {}

    private static void log(String msg) {
        try { Log.i(TAG, msg); } catch (Throwable ignored) {}
    }

    /** نقطة الدخول من GDScript: بتجيب الـContext بنفس طريقة Installer وتظبّط الفحص. */
    public static void install() {
        // مفيش بلع صامت: لو الجدولة فشلت لازم تبان في اللوج
        try { schedule(ctx()); log("install: schedule ok"); }
        catch (Throwable t) { log("install: schedule FAILED: " + t); }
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
            if (am == null) { log("schedule: AlarmManager null"); return; }
            am.setInexactRepeating(AlarmManager.RTC, System.currentTimeMillis() + EVERY, EVERY, pi);
            log("schedule: alarm set every 6h (next=" + (System.currentTimeMillis() + EVERY) + ")");
        } catch (Throwable t) { log("schedule FAILED: " + t); }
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
            String newestName = null;
            int newestCode = -1;
            boolean listRead = false;
            log("check start, installed=" + installedName(ctx) + " code=" + installedCode(ctx));
            try {
                String body = fetch(RELEASES);
                listRead = true;
                log("releases feed fetched, " + body.length() + " bytes");
                newestName = decide(body, installedName(ctx));
                if (newestName != null) {
                    int[] v = parseVersion(newestName);
                    if (v != null) newestCode = v[0] * 10000 + v[1] * 100 + v[2];
                }
            } catch (Throwable t) { log("releases feed failed: " + t); }

            int installedCode = installedCode(ctx);
            log("decide -> " + newestName + " (listRead=" + listRead + ")");
            if (newestName == null && !listRead) {
                // احتياطي: المانيفست — نفس المقارنة بس بالكود
                JSONObject o = new JSONObject(fetch(FEED));
                int code = o.optInt(CODE_KEY, -1);
                if (code <= 0 || installedCode <= 0 || code <= installedCode) return;
                newestCode = code;
                newestName = o.optString("version_name", "");
            }
            if (newestName == null) return;          // القايمة اتقرت ومفيش تحديث

            SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            if (sp.getInt(KEY_LAST, 0) >= newestCode) return;
            if (!canPost(ctx)) { log("cannot post (permission off)"); return; }               // الإذن مقفول: منسجلش حاجة عشان يتكلم أول ما يتفتح
            log("posting " + newestName);
            post(ctx, cleanTag(newestName), newestCode);
            sp.edit().putInt(KEY_LAST, newestCode).apply();
        } catch (Throwable t) { log("check failed: " + t); }
    }

    /** قرار نقي: JSON الإصدارات + اسم النسخة المثبتة → اسم النسخة اللي نعلن عنها، أو null. */
    public static String decide(String releasesJson, String installedVersionName) {
        try {
            org.json.JSONArray arr = new org.json.JSONArray(releasesJson);
            int[] best = null;
            String bestTag = null;
            for (int i = 0; i < arr.length(); i++) {
                JSONObject r = arr.optJSONObject(i);
                if (r == null) continue;
                if (r.optBoolean("draft", false) || r.optBoolean("prerelease", false)) continue;
                int[] v = parseVersion(r.optString("tag_name", ""));
                if (v == null) continue;
                if (best == null || compare(v, best) > 0) { best = v; bestTag = r.optString("tag_name", ""); }
            }
            if (bestTag == null) return null;
            int[] inst = parseVersion(installedVersionName);
            if (inst == null) return null;
            return compare(best, inst) > 0 ? cleanTag(bestTag) : null;
        } catch (Throwable t) {
            return null;
        }
    }

    /** «v0.7.9» → {0,7,9}. بترجع null لو مفيش أرقام مفهومة. */
    static int[] parseVersion(String raw) {
        if (raw == null) return null;
        String s = raw.trim();
        if (!s.isEmpty() && (s.charAt(0) == 'v' || s.charAt(0) == 'V')) s = s.substring(1);
        if (s.isEmpty()) return null;
        String[] parts = s.split("\\.");
        int[] out = new int[] {0, 0, 0};
        boolean any = false;
        for (int i = 0; i < parts.length && i < 3; i++) {
            String p = parts[i];
            int n = 0;
            boolean got = false;
            for (int j = 0; j < p.length(); j++) {
                char c = p.charAt(j);
                if (c >= '0' && c <= '9') { n = n * 10 + (c - '0'); got = true; }
                else break;
            }
            if (!got) { if (i == 0) return null; break; }
            out[i] = n;
            any = true;
        }
        return any ? out : null;
    }

    /** مقارنة رقمية: 0.10.0 أكبر من 0.9.0 (النص بيغلط هنا). */
    static int compare(int[] a, int[] b) {
        for (int i = 0; i < 3; i++) {
            if (a[i] != b[i]) return a[i] > b[i] ? 1 : -1;
        }
        return 0;
    }

    static String cleanTag(String tag) {
        if (tag == null) return "";
        String s = tag.trim();
        if (!s.isEmpty() && (s.charAt(0) == 'v' || s.charAt(0) == 'V')) s = s.substring(1);
        return s;
    }

    static String installedName(Context ctx) {
        try {
            PackageInfo p = ctx.getPackageManager().getPackageInfo(ctx.getPackageName(), 0);
            return p.versionName == null ? "" : p.versionName;
        } catch (Throwable t) { return ""; }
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
            log("notification posted id=" + NOTIF_ID);
        } catch (Throwable t) { log("post failed: " + t); }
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
