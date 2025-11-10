# تعليمات رفع التطبيق على GitHub

## 🎯 الطريقة الأسهل: GitHub Desktop (موصى به للمبتدئين)

### الخطوة 1: تحميل GitHub Desktop
1. اذهب إلى: https://desktop.github.com/
2. حمّل GitHub Desktop
3. ثبت البرنامج وافتحه
4. سجل الدخول بحساب GitHub

### الخطوة 2: إضافة المشروع
1. في GitHub Desktop: File → Add Local Repository
2. اختر مجلد: `A:\wasil_driver`
3. إذا لم يكن هناك مستودع Git، سيتم إنشاؤه تلقائياً

### الخطوة 3: الالتزام والنشر
1. اكتب رسالة الالتزام: "Initial commit: Wasil Driver App"
2. انقر "Commit to main"
3. انقر "Publish repository"
4. اختر اسم المستودع (مثلاً: `wasil_driver`)
5. اختر Public أو Private
6. انقر "Publish repository"

**انتهيت! 🎉**

---

## 🔧 الطريقة البديلة: Git Command Line

## الخطوة 1: تثبيت Git (إذا لم يكن مثبتاً)

1. تحميل Git من: https://git-scm.com/download/win
2. تثبيت Git مع الإعدادات الافتراضية
3. إعادة تشغيل PowerShell/Terminal بعد التثبيت

## الخطوة 2: إعداد Git (للمرة الأولى فقط)

```bash
git config --global user.name "اسمك"
git config --global user.email "بريدك@example.com"
```

## الخطوة 3: تهيئة المستودع المحلي

```bash
# الانتقال إلى مجلد المشروع
cd A:\wasil_driver

# تهيئة Git
git init

# إضافة جميع الملفات
git add .

# إنشاء الالتزام الأول
git commit -m "Initial commit: Wasil Driver App"
```

## الخطوة 4: إنشاء مستودع على GitHub

1. افتح https://github.com
2. سجل الدخول إلى حسابك
3. انقر على زر "+" في الزاوية اليمنى العليا
4. اختر "New repository"
5. أدخل اسم المستودع (مثلاً: `wasil_driver`)
6. اختر Public أو Private
7. **لا تقم** بتهيئة README أو .gitignore أو license (لأننا بالفعل لدينا هذه الملفات)
8. انقر على "Create repository"

## الخطوة 5: ربط المستودع المحلي بـ GitHub

```bash
# استبدل YOUR_USERNAME و REPOSITORY_NAME بالقيم الصحيحة
git remote add origin https://github.com/YOUR_USERNAME/REPOSITORY_NAME.git

# رفع التغييرات إلى GitHub
git branch -M main
git push -u origin main
```

## ملاحظات مهمة:

- ✅ تم تحديث `.gitignore` لاستثناء الملفات الحساسة (key.properties, keystore files)
- ⚠️ تأكد من عدم رفع ملفات `key.properties` أو `.jks` (المفاتيح السرية)
- 📝 يمكنك استخدام `git status` للتحقق من الملفات قبل الالتزام

## في حالة وجود مشاكل:

إذا واجهت مشكلة في المصادقة:
1. استخدم GitHub Personal Access Token بدلاً من كلمة المرور
2. أو استخدم GitHub Desktop (واجهة رسومية)

---

**تم التحديث:** تم تحديث ملف `.gitignore` لاستثناء الملفات الحساسة تلقائياً.

