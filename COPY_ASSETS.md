# 📦 نسخ Assets إلى تطبيق السائقين

## ⚠️ مهم جداً:

يجب نسخ ملفات Assets (الصور، الخطوط، Lotties) من المشروع الرئيسي إلى المشروع الجديد.

---

## 📋 الأوامر:

افتح PowerShell أو CMD في مجلد `A:\wasil_m` وقم بتنفيذ:

```powershell
# نسخ الصور
xcopy "wasil_m\assets\images" "wasil_driver\assets\images" /E /I /Y

# نسخ Lotties
xcopy "wasil_m\assets\lotties" "wasil_driver\assets\lotties" /E /I /Y

# نسخ الخطوط
xcopy "wasil_m\assets\fonts" "wasil_driver\assets\fonts" /E /I /Y
```

---

## ✅ التحقق:

بعد النسخ، تأكد من وجود:
- `wasil_driver\assets\images\`
- `wasil_driver\assets\lotties\`
- `wasil_driver\assets\fonts\`

---

## 🚀 بعد النسخ:

```bash
cd wasil_driver
flutter pub get
flutter run
```

