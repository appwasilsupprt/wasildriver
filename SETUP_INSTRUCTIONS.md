# 📱 إعداد تطبيق السائقين - واصل العراق

## ✅ ما تم إنجازه:

1. ✅ إنشاء مشروع Flutter جديد منفصل (`wasil_driver`)
2. ✅ نسخ جميع ملفات السائقين
3. ✅ نسخ ApiService
4. ✅ تحديث جميع الـ imports
5. ✅ تحديث Package Name للـ Android: `com.iraqi.toktok.driver`
6. ✅ إنشاء AuthScreen خاص بالسائقين فقط
7. ✅ إعداد main.dart

---

## 🔧 الخطوات المتبقية:

### 1. نسخ Assets (الصور، الخطوط، Lotties)

```bash
cd A:\wasil_m
xcopy "wasil_m\assets\images" "wasil_driver\assets\images" /E /I /Y
xcopy "wasil_m\assets\lotties" "wasil_driver\assets\lotties" /E /I /Y
xcopy "wasil_m\assets\fonts" "wasil_driver\assets\fonts" /E /I /Y
```

### 2. إعداد iOS Package Name

افتح `wasil_driver/ios/Runner.xcodeproj` في Xcode وحدث:
- Bundle Identifier: `com.iraqi.toktok.driver`
- Product Name: `Wasil Driver`

أو عدل `wasil_driver/ios/Runner/Info.plist`:
```xml
<key>CFBundleIdentifier</key>
<string>com.iraqi.toktok.driver</string>
```

### 3. تثبيت Dependencies

```bash
cd wasil_driver
flutter pub get
```

### 4. إعداد Firebase (إذا كنت تحتاجه)

انسخ `google-services.json` إلى:
- `wasil_driver/android/app/google-services.json`

وحدث package name إلى `com.iraqi.toktok.driver` في Firebase Console.

### 5. اختبار التطبيق

```bash
cd wasil_driver
flutter run
```

---

## 📋 الملفات المنقولة:

### Screens:
- ✅ driver_grid_new.dart (الشاشة الرئيسية)
- ✅ driver_grid.dart
- ✅ driver_orders_screen.dart
- ✅ driver_order_details_screen.dart
- ✅ accepted_order_screen.dart
- ✅ complete_order_screen.dart
- ✅ history_screen.dart
- ✅ orders_screen.dart
- ✅ pricing_screen.dart
- ✅ profile_screen.dart

### Services:
- ✅ api_service.dart

### Auth:
- ✅ AuthScreen.dart (مخصص للسائقين فقط)

---

## 🔑 Package Names:

### Android:
- Package: `com.iraqi.toktok.driver`
- Namespace: `com.iraqi.toktok.driver`
- Application ID: `com.iraqi.toktok.driver`

### iOS:
- Bundle ID: `com.iraqi.toktok.driver` (يحتاج تحديث يدوي في Xcode)

---

## 📦 Dependencies المطلوبة:

جميع الـ dependencies موجودة في `pubspec.yaml`:
- http
- shared_preferences
- flutter_map
- latlong2
- geolocator
- lottie
- url_launcher
- وغيرها...

---

## 🚀 للبناء والرفع:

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

ثم افتح في Xcode ورفع إلى App Store.

---

## ⚠️ ملاحظات مهمة:

1. **Firebase:** إذا كنت تستخدم Firebase، يجب إضافة مشروع جديد في Firebase Console لـ `com.iraqi.toktok.driver`

2. **Assets:** تأكد من نسخ جميع الصور والخطوط وملفات Lottie

3. **API Backend:** نفس الـ backend (`http://91.109.114.11:5500`)

4. **اختبار:** جرب تسجيل دخول سائق للتأكد من أن كل شيء يعمل

---

## 📝 الخطوات القادمة:

1. نسخ Assets ✅ (قم بتنفيذ الأوامر أعلاه)
2. اختبار التطبيق ✅
3. بناء APK ✅
4. رفع على Google Play ✅
5. رفع على App Store ✅

