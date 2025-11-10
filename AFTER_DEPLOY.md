# 📋 الخطوات بعد تشغيل السكربت

## ✅ بعد تشغيل `deploy_to_github_pages.ps1`

بعد تشغيل السكربت بنجاح، اتبع هذه الخطوات لنشر التطبيق على GitHub Pages:

---

## 🔹 الخطوة 1: إنشاء مستودع على GitHub

1. اذهب إلى: **https://github.com/new**
2. أدخل اسم المستودع (مثلاً: `wasil-driver-web`)
3. اختر **Public** (أو Private إذا أردت)
4. **⚠️ مهم:** لا تختر "Initialize with README"
5. انقر **Create repository**

---

## 🔹 الخطوة 2: رفع الملفات إلى GitHub

### الطريقة 1: استخدام GitHub Desktop (الأسهل) ⭐

1. **تحميل GitHub Desktop:**
   - إذا لم يكن مثبتاً: https://desktop.github.com/

2. **إضافة المشروع:**
   - افتح GitHub Desktop
   - **File** → **Add Local Repository**
   - اختر مجلد: `web_deploy` (المجلد الذي أنشأه السكربت)
   - انقر **Add**

3. **الالتزام والنشر:**
   - اكتب رسالة: "Deploy Wasil Driver Web App"
   - انقر **Commit to main**
   - انقر **Publish repository**
   - اختر اسم المستودع الذي أنشأته في الخطوة 1
   - اختر **Public** أو **Private**
   - انقر **Publish repository**

---

### الطريقة 2: استخدام Git Command Line

```bash
# الانتقال إلى مجلد النشر
cd web_deploy

# ربط المستودع المحلي بـ GitHub
git remote add origin https://github.com/YOUR_USERNAME/REPO_NAME.git

# إنشاء فرع main
git branch -M main

# رفع الملفات
git push -u origin main
```

**ملاحظة:** استبدل `YOUR_USERNAME` و `REPO_NAME` بالقيم الصحيحة.

---

## 🔹 الخطوة 3: تفعيل GitHub Pages

1. اذهب إلى المستودع على GitHub
2. انقر **Settings** (في الأعلى)
3. في القائمة الجانبية، انقر **Pages**
4. في قسم **Source**:
   - اختر **Deploy from a branch**
   - **Branch**: اختر `main`
   - **Folder**: اختر `/ (root)`
5. انقر **Save**

---

## 🔹 الخطوة 4: الانتظار والوصول للتطبيق

1. **انتظر 2-5 دقائق** حتى يتم نشر التطبيق
2. بعد ذلك، سيكون التطبيق متاحاً على:
   **https://YOUR_USERNAME.github.io/REPO_NAME/**

---

## ✅ التحقق من النشر

1. اذهب إلى رابط التطبيق
2. يجب أن ترى التطبيق يعمل
3. إذا لم يعمل، تحقق من:
   - أن GitHub Pages مفعل في Settings
   - أن الملفات موجودة في المستودع
   - أنك انتظرت بضع دقائق

---

## 🔄 تحديث التطبيق

عندما تقوم بتحديث التطبيق:

### 1. إعادة البناء

```bash
flutter build web
```

### 2. إعادة تشغيل السكربت

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy_to_github_pages.ps1
```

### 3. رفع التحديثات

#### باستخدام GitHub Desktop:
- افتح GitHub Desktop
- اختر المستودع `web_deploy`
- Commit → Push

#### أو باستخدام Git:
```bash
cd web_deploy
git add .
git commit -m "Update web app"
git push
```

---

## 🐛 حل المشاكل

### المشكلة: التطبيق لا يظهر
**الحل:**
- تحقق من أن GitHub Pages مفعل
- انتظر 5-10 دقائق
- تحقق من أن الملفات موجودة في المستودع

### المشكلة: الصور لا تظهر
**الحل:**
- تحقق من أن المسارات صحيحة
- تأكد من أن جميع الملفات تم رفعها

### المشكلة: CORS errors
**الحل:**
- GitHub Pages يستخدم HTTPS تلقائياً
- تأكد من أن API يدعم HTTPS
- قد تحتاج إلى إعداد proxy

### المشكلة: الملفات كبيرة جداً
**الحل:**
- GitHub Pages لديه حد 1GB
- الملفات الحالية صغيرة جداً
- إذا كانت كبيرة، استخدم CDN

---

## 📝 ملاحظات مهمة

1. **ملف .nojekyll:**
   - تم إنشاؤه تلقائياً في السكربت
   - مهم جداً لـ GitHub Pages
   - لا تحذفه

2. **Base href:**
   - تم تعيينه تلقائياً في السكربت
   - يجب أن يطابق اسم المستودع

3. **الملفات الحساسة:**
   - لم يتم رفع أي ملفات حساسة
   - فقط ملفات التطبيق الجاهزة

4. **التحديثات:**
   - يمكنك تحديث التطبيق في أي وقت
   - اتبع نفس الخطوات

---

## 🎉 انتهيت!

بعد اتباع هذه الخطوات، سيكون التطبيق متاحاً على الويب ويمكن لأي شخص الوصول إليه!

**رابط التطبيق:** `https://YOUR_USERNAME.github.io/REPO_NAME/`

---

## 📞 مساعدة إضافية

إذا واجهت أي مشاكل:
1. راجع ملف `DEPLOY_WEB_APP.md` للتفاصيل الكاملة
2. راجع ملف `QUICK_DEPLOY.md` للدليل السريع
3. تحقق من إعدادات GitHub Pages في Settings

