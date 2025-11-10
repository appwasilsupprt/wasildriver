# 🌐 نشر تطبيق الويب على GitHub Pages

## 🎯 الهدف: نشر تطبيق الويب الجاهز ليعمل أونلاين

---

## ✅ الطريقة 1: استخدام السكربت التلقائي (الأسهل) ⭐

### الخطوة 1: تشغيل السكربت

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy_to_github_pages.ps1
```

**ملاحظة:** السكربت سيقوم تلقائياً بـ:
- إعادة بناء التطبيق مع base href صحيح
- إنشاء مجلد `web_deploy` مع جميع الملفات
- إنشاء ملف `.nojekyll` المطلوب
- تهيئة Git (إذا كان مثبتاً)

### الخطوة 2: اتباع التعليمات

السكربت سيسألك عن:
- اسم المستودع (مثلاً: `wasil-driver-web`)
- اسم المستخدم على GitHub

### الخطوة 3: إنشاء المستودع على GitHub

1. اذهب إلى: **https://github.com/new**
2. اسم المستودع: `wasil-driver-web` (أو الاسم الذي اخترته)
3. اختر **Public**
4. **لا تختر** "Initialize with README"
5. انقر **Create repository**

### الخطوة 4: رفع الملفات

#### باستخدام Git (إذا كان مثبتاً):

```bash
cd web_deploy
git remote add origin https://github.com/YOUR_USERNAME/wasil-driver-web.git
git branch -M main
git push -u origin main
```

#### أو باستخدام GitHub Desktop:

1. افتح **GitHub Desktop**
2. **File** → **Add Local Repository**
3. اختر مجلد: `web_deploy`
4. **Commit** → **Publish repository**
5. اسم المستودع: `wasil-driver-web`

### الخطوة 5: تفعيل GitHub Pages

1. اذهب إلى: **https://github.com/YOUR_USERNAME/wasil-driver-web/settings/pages**
2. **Source**: Deploy from a branch
3. **Branch**: `main`
4. **Folder**: `/ (root)`
5. انقر **Save**

### الخطوة 6: الوصول للتطبيق

بعد بضع دقائق (2-5 دقائق)، سيكون التطبيق متاحاً على:
**https://YOUR_USERNAME.github.io/wasil-driver-web/**

---

## ✅ الطريقة 2: الرفع اليدوي

### الخطوة 1: إنشاء مستودع جديد على GitHub

1. اذهب إلى: **https://github.com/new**
2. اسم المستودع: `wasil-driver-web`
3. اختر **Public**
4. **لا تختر** "Initialize with README"
5. انقر **Create repository**

### الخطوة 2: نسخ ملفات الويب

```powershell
# إنشاء مجلد جديد
New-Item -ItemType Directory -Path "web_deploy" -Force

# نسخ ملفات الويب
Copy-Item -Path "build\web\*" -Destination "web_deploy\" -Recurse

# إنشاء ملف .nojekyll (مهم!)
@"" | Out-File -FilePath "web_deploy\.nojekyll" -Encoding UTF8 -NoNewline
```

### الخطوة 3: رفع الملفات باستخدام GitHub Desktop

1. افتح **GitHub Desktop**
2. **File** → **Add Local Repository**
3. اختر مجلد: `web_deploy`
4. **Commit message**: "Deploy Wasil Driver Web App"
5. **Commit to main**
6. **Publish repository**
7. اسم المستودع: `wasil-driver-web`

### الخطوة 4: تفعيل GitHub Pages

1. اذهب إلى المستودع على GitHub
2. **Settings** → **Pages**
3. **Source**: Deploy from a branch
4. **Branch**: `main`
5. **Folder**: `/ (root)`
6. **Save**

---

## 🔄 تحديث التطبيق

عندما تقوم بتحديث التطبيق وإعادة البناء:

### الطريقة 1: استخدام السكربت

```powershell
# إعادة بناء التطبيق
flutter build web

# تشغيل السكربت مرة أخرى
powershell -ExecutionPolicy Bypass -File .\deploy_to_github_pages.ps1
```

### الطريقة 2: التحديث اليدوي

```powershell
# إعادة بناء التطبيق
flutter build web

# نسخ الملفات الجديدة
Copy-Item -Path "build\web\*" -Destination "web_deploy\" -Recurse -Force

# الالتزام والرفع
cd web_deploy
git add .
git commit -m "Update web app"
git push
```

---

## ⚠️ ملاحظات مهمة

### 1. ملف .nojekyll
- ملف `.nojekyll` مهم جداً لـ GitHub Pages
- يمنع GitHub من معالجة الملفات كـ Jekyll
- تم إنشاؤه تلقائياً في السكربت

### 2. Base URL
- التطبيق سيعمل على: `https://YOUR_USERNAME.github.io/REPO_NAME/`
- إذا كان اسم المستودع مختلفاً، قد تحتاج إلى تحديث `base href` في `index.html`

### 3. CORS و API
- إذا كان التطبيق يستخدم API خارجي، تأكد من أن الخادم يسمح بـ CORS
- قد تحتاج إلى إعداد proxy أو تحديث إعدادات الخادم

### 4. HTTPS
- GitHub Pages يستخدم HTTPS تلقائياً
- بعض الميزات (مثل Geolocator) تتطلب HTTPS

### 5. حجم الملفات
- GitHub Pages لديه حد أقصى 1GB للمستودع
- الملفات الحالية صغيرة جداً (عدة ميجابايت)

---

## 🚀 تحديثات تلقائية (GitHub Actions)

يمكنك إعداد GitHub Actions لتحديث التطبيق تلقائياً عند كل commit:

### إنشاء ملف `.github/workflows/deploy.yml`:

```yaml
name: Deploy Web App

on:
  push:
    branches: [ main ]
  workflow_dispatch:

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.35.7'
      - run: flutter pub get
      - run: flutter build web
      - uses: peaceiris/actions-gh-pages@v3
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          publish_dir: ./build/web
```

**ملاحظة:** هذا يتطلب رفع الكود المصدري على GitHub أولاً.

---

## 📝 الخطوات السريعة

1. ✅ **بناء التطبيق:** `flutter build web`
2. ✅ **تشغيل السكربت:** `.\deploy_to_github_pages.ps1`
3. ✅ **إنشاء مستودع على GitHub**
4. ✅ **رفع الملفات** (GitHub Desktop أو Git)
5. ✅ **تفعيل GitHub Pages**
6. ✅ **الانتظار 2-5 دقائق**
7. ✅ **الوصول للتطبيق:** `https://YOUR_USERNAME.github.io/wasil-driver-web/`

---

## ❓ مشاكل شائعة

### المشكلة: التطبيق لا يعمل
**الحل:** تأكد من:
- وجود ملف `.nojekyll`
- تفعيل GitHub Pages في Settings
- الانتظار 2-5 دقائق بعد الرفع

### المشكلة: الصور لا تظهر
**الحل:** تحقق من المسارات في الكود (يجب أن تكون نسبية)

### المشكلة: CORS errors
**الحل:** تحديث إعدادات الخادم للسماح بـ CORS، أو استخدام proxy

---

## 🎉 انتهيت!

بعد اتباع الخطوات، سيكون التطبيق متاحاً على الويب ويمكن لأي شخص الوصول إليه!

**رابط التطبيق:** `https://YOUR_USERNAME.github.io/wasil-driver-web/`

