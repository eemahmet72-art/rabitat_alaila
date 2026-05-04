# رابطة العائلة

تطبيق Flutter عربي مبدئي لتطبيق "رابطة العائلة"، مبني من الصفر حسب التصميم المرفق.

## التشغيل

إذا كان Flutter مضافاً إلى PATH:

```powershell
cd C:\Users\eemah\Documents\Codex\2026-04-29\files-mentioned-by-the-user-whatsapp\rabitat_alaila
flutter create . --platforms android
flutter pub get
flutter run
```

على هذا الجهاز مسار Flutter الحالي هو:

```text
D:\برنامج الاساسي\flutter\bin
```

إذا ظهر أن أمر `flutter` غير معروف، أضف هذا المسار إلى PATH.

## تشغيل مباشر بدون PATH

```powershell
cd C:\Users\eemah\Documents\Codex\2026-04-29\files-mentioned-by-the-user-whatsapp\rabitat_alaila
& 'D:\main_programs\flutter\bin\flutter.bat' run
```

## ملاحظة Android

حالياً `flutter doctor` لا يجد `adb.exe`، لذلك الهاتف لا يظهر كجهاز Android. افتح Android Studio ثم:

1. افتح Settings.
2. ادخل إلى Languages & Frameworks > Android SDK.
3. من تبويب SDK Tools فعّل Android SDK Platform-Tools.
4. اضغط Apply وانتظر اكتمال التثبيت.
5. على الهاتف فعّل Developer Options و USB debugging.

بعدها شغل:

```powershell
& 'D:\main_programs\flutter\bin\flutter.bat' devices
```

إذا ظهر اسم الهاتف، شغل التطبيق من ملف التشغيل الجاهز:

```powershell
.\run_android.ps1
```
