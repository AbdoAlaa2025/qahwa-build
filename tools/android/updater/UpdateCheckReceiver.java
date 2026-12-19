package com.aladdinadv.qahwetmasryeen.updater;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class UpdateCheckReceiver extends BroadcastReceiver {
    @Override public void onReceive(final Context ctx, Intent intent) {
        if (intent != null && Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) UpdateNotifier.schedule(ctx);
        final PendingResult pr = goAsync();
        new Thread(new Runnable() {
            @Override public void run() {
                try { UpdateNotifier.checkAndNotify(ctx); } catch (Throwable ignored) { } finally { pr.finish(); }
            }
        }, "qahwa-update-check").start();
    }
}
