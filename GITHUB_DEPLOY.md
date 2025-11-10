# 🚀 رفع التطبيق على GitHub واستخدامه كتطبيق ويب

## 📋 خياران للرفع على GitHub

### ✅ الخيار 1: رفع الكود المصدري فقط (موصى به)

**الهدف:** مشاركة الكود المصدري مع المطورين الآخرين

**الخطوات:**
1. تثبيت GitHub Desktop من: https://desktop.github.com/
2. فتح GitHub Desktop
3. File → Add Local Repository → اختر `A:\wasil_driver`
4. Commit جميع الملفات
5. Publish repository على GitHub

**الملفات المرفوعة:**
- ✅ الكود المصدري (`lib/`, `pubspec.yaml`, etc.)
- ✅ ملفات التكوين
- ❌ ملفات البناء (`build/`) - مستثناة تلقائياً
- ❌ الملفات الحساسة (`key.properties`, `.jks`) - مستثناة تلقائياً

---

### ✅ الخيار 2: رفع التطبيق الجاهز + نشره على GitHub Pages

**الهدف:** نشر التطبيق على الويب مباشرة عبر GitHub Pages

**الخطوات:**

#### أ) إنشاء مستودع للكود المصدري (كما في الخيار 1)

#### ب) إنشاء مستودع منفصل لتطبيق الويب:

1. **إنشاء مستودع جديد على GitHub:**
   - اسم المستودع: `wasil-driver-web` (أو أي اسم تريده)
   - اختر Public
   - لا تختار Initialize with README

2. **رفع ملفات الويب:**
   ```bash
   # في PowerShell
   cd A:\wasil_driver
   
   # نسخ ملفات الويب إلى مجلد مؤقت
   New-Item -ItemType Directory -Path "web_deploy" -Force
   Copy-Item -Path "build\web\*" -Destination "web_deploy\" -Recurse
   
   # إضافة README
   @"
   # Wasil Driver - Web App
   
   تطبيق السائقين - واصل العراق
   
   ## الوصول للتطبيق:
   https://YOUR_USERNAME.github.io/wasil-driver-web/
   "@ | Out-File -FilePath "web_deploy\README.md" -Encoding UTF8
   ```

3. **استخدام GitHub Desktop:**
   - File → Add Local Repository → اختر مجلد `web_deploy`
   - Commit → Publish repository
   - اسم المستودع: `wasil-driver-web`

4. **تفعيل GitHub Pages:**
   - اذهب إلى المستودع على GitHub
   - Settings → Pages
   - Source: Deploy from a branch
   - Branch: `main` (أو `master`)
   - Folder: `/ (root)`
   - Save

5. **الوصول للتطبيق:**
   - بعد بضع دقائق، سيكون التطبيق متاحاً على:
   - `https://YOUR_USERNAME.github.io/wasil-driver-web/`

---

## 🎯 الطريقة الموصى بها (الأسهل)

### استخدام GitHub Desktop:

1. **تحميل GitHub Desktop:**
   - https://desktop.github.com/
   - ثبت البرنامج وسجل الدخول

2. **رفع الكود المصدري:**
   - File → Add Local Repository
   - اختر: `A:\wasil_driver`
   - Commit message: "Initial commit: Wasil Driver App"
   - Commit to main
   - Publish repository

3. **لنشر التطبيق على الويب (اختياري):**
   - اتبع الخطوات في "الخيار 2" أعلاه
   - أو استخدم خدمة أخرى مثل Netlify أو Vercel

---

## 📝 ملاحظات مهمة:

### ✅ ما سيُرفع:
- الكود المصدري (`lib/`, `pubspec.yaml`)
- ملفات التكوين
- README.md
- ملفات Assets (الصور، الخطوط)

### ❌ ما لن يُرفع (مستثنى تلقائياً):
- ملفات البناء (`build/`)
- الملفات الحساسة (`key.properties`, `.jks`)
- ملفات النظام (`.dart_tool/`, `.idea/`)

### 🔒 الأمان:
- ✅ الملفات الحساسة مستثناة تلقائياً
- ✅ `key.properties.example` آمن للرفع
- ⚠️ تأكد من عدم رفع أي مفاتيح سرية

---

## 🚀 بعد الرفع على GitHub:

### للمطورين الآخرين:
```bash
git clone https://github.com/YOUR_USERNAME/wasil_driver.git
cd wasil_driver
flutter pub get
flutter run
```

### لنشر التطبيق على الويب:
```bash
flutter build web
# ثم ارفع محتويات build/web إلى GitHub Pages أو Netlify
```

---

## 💡 نصائح:

1. **استخدم GitHub Desktop** إذا كنت مبتدئ - أسهل بكثير
2. **رفع الكود المصدري أولاً** - ثم فكر في النشر
3. **استخدم GitHub Pages** لنشر سريع ومجاني
4. **استخدم Netlify/Vercel** لأداء أفضل وميزات أكثر

---

## ❓ أسئلة شائعة:

**س: هل يمكن رفع ملفات البناء (`build/web`)؟**
ج: نعم، لكن يُفضل رفعها في مستودع منفصل لنشر التطبيق على الويب.

**س: هل الملفات الحساسة آمنة؟**
ج: نعم، تم استثناؤها تلقائياً في `.gitignore`.

**س: كيف أنشر التطبيق على الويب؟**
ج: استخدم GitHub Pages أو Netlify (انظر `WEB_BUILD.md`).

---

**جاهز للرفع! 🎉**

