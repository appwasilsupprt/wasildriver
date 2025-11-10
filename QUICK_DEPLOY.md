# ⚡ نشر سريع: تطبيق الويب على GitHub Pages

## 🚀 الخطوات السريعة (5 دقائق)

### 1️⃣ تشغيل السكربت

```powershell
powershell -ExecutionPolicy Bypass -File .\deploy_to_github_pages.ps1
```

**أدخل:**
- اسم المستودع: `wasil-driver-web` (أو أي اسم)
- اسم المستخدم: `YOUR_USERNAME`

### 2️⃣ إنشاء مستودع على GitHub

1. اذهب إلى: **https://github.com/new**
2. اسم المستودع: `wasil-driver-web`
3. اختر **Public**
4. **لا تختر** "Initialize with README"
5. انقر **Create repository**

### 3️⃣ رفع الملفات

#### باستخدام GitHub Desktop (الأسهل):

1. افتح **GitHub Desktop**
2. **File** → **Add Local Repository**
3. اختر مجلد: `web_deploy`
4. **Commit** → **Publish repository**
5. اسم المستودع: `wasil-driver-web`

#### أو باستخدام Git:

```bash
cd web_deploy
git remote add origin https://github.com/YOUR_USERNAME/wasil-driver-web.git
git branch -M main
git push -u origin main
```

### 4️⃣ تفعيل GitHub Pages

1. اذهب إلى: **https://github.com/YOUR_USERNAME/wasil-driver-web/settings/pages**
2. **Source**: Deploy from a branch
3. **Branch**: `main`
4. **Folder**: `/ (root)`
5. انقر **Save**

### 5️⃣ الوصول للتطبيق

بعد 2-5 دقائق:
**https://YOUR_USERNAME.github.io/wasil-driver-web/**

---

## ✅ انتهيت!

التطبيق الآن يعمل أونلاين! 🎉

---

## 🔄 تحديث التطبيق

عند تحديث التطبيق:

```powershell
# 1. إعادة البناء
flutter build web

# 2. تشغيل السكربت مرة أخرى
powershell -ExecutionPolicy Bypass -File .\deploy_to_github_pages.ps1

# 3. رفع التحديثات
cd web_deploy
git add .
git commit -m "Update web app"
git push
```

---

## 📖 لمزيد من التفاصيل

راجع `DEPLOY_WEB_APP.md` للدليل الكامل.

