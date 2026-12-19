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

    public static void main(String[] args) throws Exception {
        String real = read(args[0]);

        check("real list, installed 0.7.6", UpdateNotifier.decide(real, "0.7.6"), null);
        check("real list, installed 0.7.3", UpdateNotifier.decide(real, "0.7.3"), "0.7.6");
        check("real list, installed 0.5.5", UpdateNotifier.decide(real, "0.5.5"), "0.7.6");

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
