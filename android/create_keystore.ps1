# سكريبت إنشاء Keystore وملف key.properties
# هذا السكريبت سينشئ الـ keystore مع كلمات مرور عشوائية آمنة

Write-Host "=== إنشاء Keystore للتطبيق ===" -ForegroundColor Green
Write-Host ""

# توليد كلمات مرور آمنة
$storePassword = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 16 | ForEach-Object {[char]$_})
$keyPassword = $storePassword  # نفس كلمة المرور للبساطة
$aliasName = "upload"
$keystoreFile = "upload-keystore.jks"

Write-Host "جارٍ إنشاء الـ keystore..." -ForegroundColor Yellow

# إنشاء الـ keystore مع كلمات مرور مؤقتة
# سنستخدم keytool مع كلمات مرور مؤقتة ثم نطلب من المستخدم تغييرها
$tempPass = "temp123456"

try {
    # إنشاء الـ keystore مع معلومات افتراضية
    $keytoolCmd = "keytool -genkey -v -keystore $keystoreFile -keyalg RSA -keysize 2048 -validity 10000 -alias $aliasName -storepass $tempPass -keypass $tempPass -dname `"CN=Wasil Driver, OU=IT, O=TokTok, L=Baghdad, ST=Baghdad, C=IQ`""
    
    Invoke-Expression $keytoolCmd
    
    if (Test-Path $keystoreFile) {
        Write-Host "✅ تم إنشاء الـ keystore بنجاح!" -ForegroundColor Green
        
        # تغيير كلمة المرور
        Write-Host ""
        Write-Host "الآن ستحتاج إلى تغيير كلمة المرور..." -ForegroundColor Yellow
        Write-Host "سيطلب منك كلمة مرور جديدة (6 أحرف على الأقل)" -ForegroundColor Cyan
        
        $newPass = Read-Host "أدخل كلمة مرور جديدة للـ keystore" -AsSecureString
        $newPassPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($newPass))
        
        if ([string]::IsNullOrWhiteSpace($newPassPlain) -or $newPassPlain.Length -lt 6) {
            Write-Host "❌ كلمة المرور يجب أن تكون 6 أحرف على الأقل" -ForegroundColor Red
            Remove-Item $keystoreFile -Force
            exit 1
        }
        
        # تغيير كلمة مرور الـ store
        $changeStorePass = "keytool -storepasswd -keystore $keystoreFile -storepass $tempPass -new `"$newPassPlain`""
        Invoke-Expression $changeStorePass | Out-Null
        
        # تغيير كلمة مرور المفتاح
        $changeKeyPass = "keytool -keypasswd -keystore $keystoreFile -storepass `"$newPassPlain`" -alias $aliasName -keypass $tempPass -new `"$newPassPlain`""
        Invoke-Expression $changeKeyPass | Out-Null
        
        Write-Host "✅ تم تغيير كلمة المرور بنجاح!" -ForegroundColor Green
        
        # إنشاء ملف key.properties
        $keyPropertiesContent = @"
storePassword=$newPassPlain
keyPassword=$newPassPlain
keyAlias=$aliasName
storeFile=$keystoreFile
"@
        
        $keyPropertiesContent | Out-File -FilePath "key.properties" -Encoding UTF8 -NoNewline
        
        Write-Host ""
        Write-Host "✅ تم إنشاء ملف key.properties بنجاح!" -ForegroundColor Green
        Write-Host ""
        Write-Host "=== ملخص ===" -ForegroundColor Cyan
        Write-Host "Keystore: $keystoreFile" -ForegroundColor White
        Write-Host "Alias: $aliasName" -ForegroundColor White
        Write-Host "كلمة المرور محفوظة في: key.properties" -ForegroundColor White
        Write-Host ""
        Write-Host "⚠️ مهم: احفظ كلمة المرور في مكان آمن!" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "الآن يمكنك بناء AAB:" -ForegroundColor Green
        Write-Host "cd .." -ForegroundColor Cyan
        Write-Host "flutter build appbundle --release" -ForegroundColor Cyan
        
    } else {
        Write-Host "❌ فشل إنشاء الـ keystore" -ForegroundColor Red
    }
} catch {
    Write-Host "❌ حدث خطأ: $($_.Exception.Message)" -ForegroundColor Red
    if (Test-Path $keystoreFile) {
        Remove-Item $keystoreFile -Force
    }
}

