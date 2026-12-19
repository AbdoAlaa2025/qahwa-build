#!/usr/bin/env python3
"""بيحقن Activities بتاعة تصدير/استيراد الحفظ جوه AndroidManifest.xml
اللي جوه قالب أندرويد قبل البناء. بيتنادى من الـCI بعد فك الـzip."""
import io
import sys

PERMISSIONS = """
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
"""

RECEIVER = """
        <receiver
            android:name="com.aladdinadv.qahwetmasryeen.updater.UpdateCheckReceiver"
            android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="com.aladdinadv.qahwetmasryeen.UPDATE_CHECK" />
            </intent-filter>
        </receiver>
"""

ACTIVITIES = """
        <activity
            android:name="com.aladdinadv.qahwetmasryeen.saveshare.ExportActivity"
            android:exported="false"
            android:theme="@android:style/Theme.Translucent.NoTitleBar" />
        <activity
            android:name="com.aladdinadv.qahwetmasryeen.saveshare.ImportActivity"
            android:exported="false"
            android:theme="@android:style/Theme.Translucent.NoTitleBar" />
"""


def main() -> int:
    path = sys.argv[1] if len(sys.argv) > 1 else "src/main/AndroidManifest.xml"
    with io.open(path, encoding="utf-8") as fh:
        text = fh.read()
    if "ExportActivity" in text:
        print("manifest already patched")
        return 0
    if "POST_NOTIFICATIONS" not in text:
        text = text.replace("<application", PERMISSIONS + "\n    <application", 1)
    if "</application>" not in text:
        print("ERROR: no </application> in %s" % path)
        return 1
    text = text.replace("</application>", ACTIVITIES + RECEIVER + "    </application>")
    with io.open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    print("manifest patched, activities=%d" % text.count("<activity"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
