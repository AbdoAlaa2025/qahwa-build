# أندرويد — التصدير والتحديث

## الباقة والتوقيع

- اسم الباقة: `com.aladdinadv.qahwetmasryeen`
- التوقيع: مفتاح إصدار جديد خاص باللعبة دي، منفصل عن كل تطبيقات الحساب التانية.
- **مفيش أي كلمة سر أو keystore مكتوبة في المشروع ولا في الجيت.** المفتاح بيتخزن في
  الـvault وبيتمرر وقت التصدير.

## إعداد التصدير (export preset)

`export_presets.cfg` جوه المشروع فيه preset اسمه **Android** بالباقة الصح، و`version/code`
بيتقري من `application/config/version_code` في `project.godot`.

قبل أول تصدير لازم:

1. Godot 4.8 + تصدير أندرويد (export templates).
2. JDK 17 (Temurin) و Android SDK: build-tools 36.1.0 و35.0.0، platforms 35 و36، platform-tools.
3. Gradle بهيد محدود (الجهاز ٢ جيجا رام): `org.gradle.jvmargs=-Xmx600m -XX:+UseSerialGC` و`org.gradle.workers.max=1`.
4. بلجن التحديث (`android/plugin`) — شوف `android/plugin/README.md`.

## حالة البناء (v0.1.0 — اتبنى واتنشر)

الأدوات اتثبتت في البيئة واتبني APK إصدار موقّع:

- JDK 17 (Temurin) في `/tmp/toolchain/jdk17x`، Android SDK في `/tmp/toolchain/android`
  (build-tools 36.1.0 + 35.0.0، platforms 35 + 36، platform-tools)، وتصدير Godot 4.8
  في `~/.local/share/godot/export_templates/4.8.stable`.
- مسار التصدير اللي اشتغل (الـpreset arm64 فقط، minSdk ٢٤، ETC2/ASTC مفعّل):

```bash
godot --headless --path . --export-release "Android" build/qahwa-unsigned.apk
zipalign -p -f 4 build/qahwa-unsigned.apk build/qahwa-aligned.apk
apksigner sign --ks <keystore> --ks-key-alias qahwa \
    --ks-pass file:<ملف الباسورد من الـvault> --out build/qahwa-0.1.0.apk build/qahwa-aligned.apk
```

- بديل أسرع للبناء: بناء مشروع Gradle المولّد مباشرة (مع نفس هيد الـ٦٠٠ ميجا):

```bash
cd android/build && ./gradlew assembleStandardRelease --max-workers=1 --console=plain \
    -Pversion_code=1 -Pversion_name=0.1.0 -Pexport_format=0 -Pdo_editor_export=false \
    -Pgodot_editor_version=4.8.stable
```

- ملاحظات: `apksigner` لازم ياخد `--ks-pass file:` بس (من غير `--key-pass`) لما الباسورد
  واحد للمخزن والمفتاح. وفي حالة عدم استخدام بلجن أندرويد مخصص، `build.gradle` بيتعدّل
  ليعتمد على `:dataLib` بدل `:fusedDepsLib`، ولازم `android.experimental.fusedLibrarySupport=true`.

### نتيجة v0.1.0

| البند | القيمة |
|---|---|
| الحجم | ٦٩٬٥٣٣٬٨٣٩ بايت |
| SHA-256 | `ff3a20ade4584d534fa044049bc46109dc63732d915cabad1fa0a274963dc79f` |
| versionCode / versionName | ١ / `0.1.0` |
| الشهادة | `CN=Aladdin Advertising, OU=Apps, O=Aladdin, L=Cairo, C=EG` |
| الرابط | `https://github.com/AbdoAlaa2025/qahwa-releases/releases/download/v0.1.0/qahwa-0.1.0.apk` |

التحقق بعد النشر (تنزيل من الرابط + sha256 + `aapt2 dump badging` + `apksigner verify
--print-certs`) نجح كله. اللي لسه: تثبيت وتشغيل على موبايل حقيقي.
