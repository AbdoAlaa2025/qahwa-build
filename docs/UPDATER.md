# التحديث داخل اللعبة — UPDATER

## 1. العقد الموحّد بين كل الألعاب

كل لعبة بتنشر ملف مانيفست صغير مع كل إصدار. الشكل:

```json
{
  "app": "com.aladdinadv.qahwetmasryeen",
  "version_code": 2,
  "version_name": "0.2.0",
  "apk_url": "https://<releases>/qahwa-0.2.0.apk",
  "sha256": "79bd70…3a3e",
  "size": 24567890,
  "notes_ar": "إيه الجديد في التحديث…",
  "notes_en": "What's new…"
}
```

`version_code` هو الفيصل (مش الاسم). لو `version_code` في المانيفست أكبر من
`application/config/version_code` في المشروع → في تحديث.

## 2. دورة العمل

1. **عند فتح الشاشة الرئيسية:** `Updater.check_for_update()`.
2. **لو مفيش نت أو مفيش `manifest_url`:** مفيش أي حاجة بتظهر — سكوت تام، اللعب عادي.
3. **لو في إصدار أحدث:** نافذة `UpdatePanel` بالملاحظات العربية والحجم وزرين
   («حدّث الآن» / «بعدين»). النافذة مش بتمنع اللعب.
4. **«حدّث الآن»:** تنزيل لـ`user://updates/qahwa-<code>.apk` بنسبة تقدم.
5. **التحقق:** sha256 بيتحسب بالتدريج (٦٤ كيلو كل مرة) ويتقارن بالمانيفست.
   لو مختلف → الملف بيتمسح فورًا ورسالة «الملف نازل ناقص، اتمسح وجرّب تاني» وزر إعادة.
6. **التسليم:** `AndroidBridge.install_apk()` → بلجن Java → `FileProvider` → intent
   `ACTION_VIEW` بنوع APK.
7. **التثبيت:** أندرويد بيعرض نافذة تأكيد من النظام. اللاعب لازم يوافق. اللعبة بتقول
   ده صريح في النافذة، ومش بتوصفه كإنه صامت.
8. **لو التطبيق مش مسموح له بالتثبيت:** اللعبة بتفتح شاشة السماح
   (`ACTION_MANAGE_UNKNOWN_APP_SOURCES`) وبتقول للاعب يعمل إيه.
9. **ملف تحديث قديم:** أول ما يظهر إصدار أحدث، أي APK قديم في المجلد بيتمسح.

## 3. اللي بيشتغل فين

| الطبقة | الملف | الحالة |
|---|---|---|
| الفحص/التنزيل/التحقق | `scripts/update/update_service.gd` | منفذ ومختبر |
| الواجهة | `scripts/ui/update_panel.gd` | منفذ |
| الجسر لـGodot | `scripts/update/android_bridge.gd` | منفذ |
| بلجن التثبيت (Java) | `android/plugin/**` | مبني جوه v0.1.0 (الدورة الكاملة لسه مااتجربتش) |
| الـmanifest + FileProvider | `android/plugin/AndroidManifest.xml` | جاهز للدمج |

## 4. أدوات الإصدار

```bash
# بناء المانيفست من APK حقيقي (بيحسب sha256 والحجم)
python3 tools/make_manifest.py --apk build/qahwa.apk --version-code 2 --version-name 0.2.0 \
    --apk-url https://<releases>/qahwa-0.2.0.apk --notes-ar "…" --out build/update_manifest.json

# تحقق بعد النشر: بينزّل الملف من الرابط ويقارن sha256 والحجم
python3 tools/verify_release.py --manifest build/update_manifest.json
```

## 5. الـAPK المنشور (v0.1.0)

اتبنى APK موقّع واتنشر على GitHub Releases، واتحقق منه بعد النشر بالتنزيل من الرابط
نفسه ومقارنة الـsha256 (و`aapt2` للـversionCode/versionName و`apksigner` للشهادة):

- الرابط: `https://github.com/AbdoAlaa2025/qahwa-releases/releases/download/v0.1.0/qahwa-0.1.0.apk`
- versionCode ١ / versionName `0.1.0`، الحجم ٦٩٬٥٣٣٬٨٣٩ بايت
- SHA-256: `ff3a20ade4584d534fa044049bc46109dc63732d915cabad1fa0a274963dc79f`
- المانيفست الحقيقي: `https://raw.githubusercontent.com/AbdoAlaa2025/qahwa-releases/main/update_manifest.json`
  (وبنسخة على الريلز: `.../releases/download/v0.1.0/update_manifest.json`)

`data/update_config.json` جوه اللعبة بيشاور على نفس الـraw URL، فالمحدّث بيقارن
version_code المانيفست (١) بالنسخة المشتغّلة ويسكت. أول ما ينزل مانيفست بـ٢،
المحدّث هيشتغل لوحده.

## 6. ملاحظة أمنية

اللعبة بتقبل تحديث من رابط واحد مثبّت في `data/update_config.json` (مش من أي مصدر)،
وبتتحقق من الـsha256 قبل التثبيت، وبتستخدم `FileProvider` مش مسار عام. مفيش أي كود
بيستقبل تعليمات من الشبكة أو بينفذ نص جاي من السيرفر.
