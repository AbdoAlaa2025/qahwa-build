# بلجن التثبيت (QahwaUpdateInstaller)

البلجن ده مسؤوله الوحيد إنه ياخد ملف APK متحمّل بالفعل (اتأكدنا من الـsha256 في Godot)
ويسلّمه لمثبّت أندرويد عبر `FileProvider` و`content://` مع `REQUEST_INSTALL_PACKAGES`.

## ليه محتاج بلجن؟

Godot لوحده مابيعرفش يفتح intent تثبيت. الطبقة الأصلية (Java) هي اللي بتبني
الـcontent URI وتبعت `ACTION_VIEW` بنوع `application/vnd.android.package-archive`.

## خطوات التركيب في التصدير

1. نزّل `godot-lib.4.8.stable.release.aar` من صفحة إصدارات Godot وحطه في
   `android/plugin/libs/`.
2. ابني البلجن: `gradle :assembleRelease` جوه `android/plugin` (أو من Android Studio).
3. انسخ `build/outputs/aar/plugin-release.aar` لمشروع Godot باسم
   `android/plugins/QahwaUpdateInstaller.release.aar`.
4. ادمج اللي في `AndroidManifest.xml` و`res/xml/qahwa_file_paths.xml` مع
   manifest قالب التصدير (أو حطهم في `android/build/res/` حسب نسخة القالب).
5. فعّل البلجن في `export_presets.cfg` جوه `plugins/QahwaUpdateInstaller=true`.

## الحقيقة اللي لازم تتقال للاعب

التثبيت مش صامت: أندرويد بيعرض نافذة تأكيد من النظام، واللاعب لازم يوافق.
لو التطبيق مش مسموح له بالتثبيت من مصادر غير معروفة، اللعبة بتفتح شاشة السماح
(`openInstallSettings`) وبتقول للاعب يعمل إيه.

## حالة البناء

**متبنيش ولا اتجرب على جهاز في المرحلة دي**: البيئة اللي اتبنى فيها المشروع مافيهاش
Android SDK ولا تصدير Godot ولا مفتاح توقيع. الكود مكتوب ومظبوط على واجهة Godot 4
بس محتاج بناء فعلي على جهاز فيه الأدوات.
