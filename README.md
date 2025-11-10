# 🚗 تطبيق السائقين - واصل العراق

## 📱 وصف التطبيق

تطبيق منفصل خاص بالسائقين فقط، منفصل تماماً عن التطبيق الرئيسي ويمكن رفعه على App Store وGoogle Play بشكل مستقل.

---

## ✅ المميزات:

- ✅ تسجيل دخول السائقين فقط
- ✅ عرض الرحلات المتاحة
- ✅ قبول/رفض الرحلات
- ✅ تتبع الموقع على الخريطة
- ✅ إكمال الرحلات
- ✅ عرض الأرباح والإحصائيات
- ✅ الملف الشخصي للسائق
- ✅ سجل الرحلات

---

## 📦 Package Names:

### Android:
- **Package:** `com.iraqi.toktok.driver`
- **Application ID:** `com.iraqi.toktok.driver`

### iOS:
- **Bundle ID:** `com.iraqi.toktok.driver`

---

## 🔧 الإعداد:

### 1. تثبيت Dependencies:
```bash
cd wasil_driver
flutter pub get
```

### 2. نسخ Assets (الصور، الخطوط، Lotties):
```bash
# من مجلد المشروع الرئيسي
xcopy "wasil_m\assets\images" "wasil_driver\assets\images" /E /I /Y
xcopy "wasil_m\assets\lotties" "wasil_driver\assets\lotties" /E /I /Y
xcopy "wasil_m\assets\fonts" "wasil_driver\assets\fonts" /E /I /Y
```

### 3. إعداد Firebase (اختياري):
- افتح Firebase Console
- أضف تطبيق Android جديد بـ Package: `com.iraqi.toktok.driver`
- أضف تطبيق iOS جديد بـ Bundle ID: `com.iraqi.toktok.driver`
- انسخ ملفات التكوين

---

## 🚀 البناء:

### Android APK:
```bash
cd wasil_driver
flutter build apk --release
```

### iOS:
```bash
cd wasil_driver
flutter build ios --release
```

---

## 📝 ملاحظات:

1. **Backend:** يستخدم نفس السيرفر `http://91.109.114.11:5500`
2. **Firebase:** يجب إعداد مشروع منفصل في Firebase Console
3. **Package Names:** مختلفة تماماً عن التطبيق الرئيسي لتمكين الرفع المستقل

---

## 🎯 الفرق عن التطبيق الرئيسي:

- ✅ تطبيق منفصل تماماً
- ✅ Package Name مختلف
- ✅ واجهة مبسطة للسائقين فقط
- ✅ لا يحتوي على ميزات المستخدمين
- ✅ يمكن رفعه بشكل مستقل على المتاجر

---

## 📞 الدعم:

للمزيد من المعلومات، راجع `SETUP_INSTRUCTIONS.md`

---

## 🚀 رفع المشروع على GitHub:

### ⭐ الطريقة الأسهل: GitHub Desktop (موصى به)

1. **تحميل GitHub Desktop:**
   - اذهب إلى: https://desktop.github.com/
   - ثبت البرنامج وسجل الدخول

2. **إضافة المشروع:**
   - File → Add Local Repository → اختر `A:\wasil_driver`
   - Commit → Publish repository

**لمزيد من التفاصيل:** راجع `GITHUB_OPTIONS.md` و `GITHUB_DEPLOY.md`

### 🌐 نشر التطبيق على الويب (GitHub Pages)

لنشر التطبيق الجاهز على الويب كتطبيق مباشر:

**⚡ دليل سريع:** راجع `QUICK_DEPLOY.md` (5 دقائق)

**📖 دليل شامل:** راجع `DEPLOY_WEB_APP.md`

**📋 بعد التشغيل:** راجع `AFTER_DEPLOY.md` (الخطوات بعد السكربت)

**🔧 السكربت الرئيسي:** `.\deploy_to_github_pages.ps1`

**🚀 سكربت الرفع:** `.\push_to_github.ps1` (بعد تشغيل السكربت الرئيسي)

### 🔧 الطريقة البديلة: Git Command Line

1. **تثبيت Git:**
   - تحميل من: https://git-scm.com/download/win
   - تثبيت Git وإعادة تشغيل Terminal

2. **تشغيل سكربت الإعداد:**
   ```bash
   powershell -ExecutionPolicy Bypass -File .\setup_github.ps1
   ```

3. **اتباع التعليمات** في ملف `GITHUB_SETUP.md`

### ملاحظات أمنية:
- ✅ تم تحديث `.gitignore` لاستثناء الملفات الحساسة تلقائياً
- ⚠️ تأكد من عدم رفع ملفات `key.properties` أو `.jks` (المفاتيح السرية)
- 🔒 ملفات `key.properties.example` يمكن رفعها بأمان