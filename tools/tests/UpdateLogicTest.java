package com.aladdinadv.qahwetmasryeen.updater;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;

/** اختبار JVM على كلاس الإشعار الحقيقي: JSON إصدارات داخل → قرار خارج. */
public final class UpdateLogicTest {

    private static int failures = 0;

    private static String read(String path) throws Exception {
        return new String(Files.readAllBytes(Paths.get(path)), StandardCharsets.UTF_8);
    }

    private static void check(String name, String actual, String expected) {
        boolean ok = expected == null ? actual == null : expected.equals(actual);
        System.out.println((ok ? "PASS " : "FAIL ") + name + " -> " + actual + " (expected " + expected + ")");
        if (!ok) failures++;
    }

    /** اعلى tag منشور (مش draft ولا prerelease) — محسوب هنا بشكل مستقل عن الكلاس. */
    private static String newestTag(String json) throws Exception {
        org.json.JSONArray arr = new org.json.JSONArray(json);
        int[] best = null;
        String tag = null;
        for (int i = 0; i < arr.length(); i++) {
            org.json.JSONObject r = arr.optJSONObject(i);
            if (r == null || r.optBoolean("draft", false) || r.optBoolean("prerelease", false)) continue;
            String t = r.optString("tag_name", "");
            String v = t.startsWith("v") || t.startsWith("V") ? t.substring(1) : t;
            String[] parts = v.split("\\.");
            if (parts.length < 2) continue;
            int[] n = new int[] {0, 0, 0};
            boolean ok = true;
            for (int k = 0; k < 3 && k < parts.length; k++) {
                // «2-vc43» → 2: نفس قراءة الكلاس (أرقام البداية بس)، مش parseInt على الجزء كله
                String p = parts[k].trim();
                int val = 0;
                boolean got = false;
                for (int j = 0; j < p.length(); j++) {
                    char c = p.charAt(j);
                    if (c >= '0' && c <= '9') { val = val * 10 + (c - '0'); got = true; } else break;
                }
                if (!got) { if (k == 0) ok = false; break; }
                n[k] = val;
            }
            if (!ok) continue;
            if (best == null || n[0] > best[0] || (n[0] == best[0] && (n[1] > best[1]
                    || (n[1] == best[1] && n[2] > best[2])))) { best = n; tag = v; }
        }
        return tag;
    }

    public static void main(String[] args) throws Exception {
        String real = read(args[0]);
        String newest = newestTag(real);

        check("real feed, installed = newest (" + newest + ")", UpdateNotifier.decide(real, newest), null);
        check("real feed, installed 0.0.1", UpdateNotifier.decide(real, "0.0.1"), newest);
        check("real feed, installed 99.0.0", UpdateNotifier.decide(real, "99.0.0"), null);

        String mixed = "[{\"tag_name\":\"v9.9.9\",\"draft\":true,\"prerelease\":false},"
                + "{\"tag_name\":\"v8.8.8\",\"draft\":false,\"prerelease\":true},"
                + "{\"tag_name\":\"v0.7.3\",\"draft\":false,\"prerelease\":false}]";
        check("draft+prerelease ignored", UpdateNotifier.decide(mixed, "0.7.0"), "0.7.3");
        check("draft+prerelease, already newest", UpdateNotifier.decide(mixed, "0.7.3"), null);

        check("empty list", UpdateNotifier.decide("[]", "0.7.6"), null);
        check("garbage json", UpdateNotifier.decide("not json", "0.7.6"), null);

        String ten = "[{\"tag_name\":\"v0.10.0\",\"draft\":false,\"prerelease\":false}]";
        check("0.10.0 beats 0.9.0", UpdateNotifier.decide(ten, "0.9.0"), "0.10.0");
        check("0.10.0 vs installed 0.10.0", UpdateNotifier.decide(ten, "0.10.0"), null);

        check("installed version empty", UpdateNotifier.decide(real, ""), null);

        System.out.println(failures == 0 ? "LOGIC_OK" : "LOGIC_FAILED");
        System.exit(failures == 0 ? 0 : 1);
    }
}
