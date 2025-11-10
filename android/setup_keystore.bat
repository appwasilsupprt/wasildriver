@echo off
chcp 65001 >nul
echo === إنشاء Keystore للتطبيق ===
echo.

set KEYSTORE_FILE=upload-keystore.jks
set ALIAS_NAME=upload

if exist "%KEYSTORE_FILE%" (
    echo ⚠️ ملف %KEYSTORE_FILE% موجود بالفعل!
    echo هل تريد حذفه وإنشاء واحد جديد؟ (Y/N)
    set /p OVERWRITE=
    if /i not "%OVERWRITE%"=="Y" (
        echo تم الإلغاء.
        exit /b
    )
    del "%KEYSTORE_FILE%"
)

set KEYSTORE_PASSWORD=mohamed2025
set KEY_PASSWORD=mohamed2025

echo جارٍ إنشاء الـ keystore...
echo كلمة المرور: %KEYSTORE_PASSWORD%
echo.

keytool -genkey -v -keystore %KEYSTORE_FILE% -keyalg RSA -keysize 2048 -validity 10000 -alias %ALIAS_NAME% -storepass %KEYSTORE_PASSWORD% -keypass %KEY_PASSWORD% -dname "CN=Wasil Driver, OU=IT, O=TokTok, L=Baghdad, ST=Baghdad, C=IQ"

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ✅ تم إنشاء الـ keystore بنجاح!
    echo.
    echo جارٍ إنشاء ملف key.properties...
    
    (
        echo storePassword=%KEYSTORE_PASSWORD%
        echo keyPassword=%KEY_PASSWORD%
        echo keyAlias=%ALIAS_NAME%
        echo storeFile=%KEYSTORE_FILE%
    ) > key.properties
    
    echo.
    echo ✅ تم إنشاء ملف key.properties بنجاح!
    echo.
    echo الآن يمكنك بناء AAB باستخدام:
    echo cd ..
    echo flutter build appbundle --release
) else (
    echo.
    echo ❌ فشل إنشاء الـ keystore
)

pause

