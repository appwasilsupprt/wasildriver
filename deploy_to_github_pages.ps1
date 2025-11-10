param()

$repoName = "wasil-driver"
$githubUser = "appwasilsupprt"
$deployPath = "web_deploy"
$currentDir = Get-Location

Write-Host "🚀 Starting deployment to GitHub Pages..." -ForegroundColor Green
Write-Host ""

# التحقق من وجود ملفات البناء
if (-not (Test-Path "build\web\index.html")) {
    Write-Host "❌ Build files not found!" -ForegroundColor Red
    Write-Host "Building app first..." -ForegroundColor Yellow
    Write-Host ""
    
    # بناء التطبيق
    flutter build web --base-href "/$repoName/"
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ Build failed!" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "✅ Build completed!" -ForegroundColor Green
    Write-Host ""
}

# حذف المجلد القديم (إذا موجود)
if (Test-Path $deployPath) {
    Write-Host "🗑️  Removing old deployment folder..." -ForegroundColor Yellow
    Remove-Item $deployPath -Recurse -Force
}

# إنشاء مجلد جديد
Write-Host "📁 Creating deployment folder..." -ForegroundColor Yellow
New-Item -ItemType Directory -Path $deployPath -Force | Out-Null

# نسخ ملفات البناء
Write-Host "📦 Copying build files..." -ForegroundColor Yellow
Copy-Item -Path "build\web\*" -Destination $deployPath -Recurse -Force

# إنشاء ملف .nojekyll (مهم لـ GitHub Pages)
Write-Host "📄 Creating .nojekyll file..." -ForegroundColor Yellow
@"" | Out-File -FilePath "$deployPath\.nojekyll" -Encoding ASCII -NoNewline

Write-Host "✅ Files copied successfully!" -ForegroundColor Green
Write-Host ""

# الانتقال إلى مجلد النشر
Set-Location $deployPath

# التحقق من Git
Write-Host "🔍 Checking Git..." -ForegroundColor Yellow
try {
    $null = git --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Git not found"
    }
} catch {
    Write-Host "❌ Git is not installed!" -ForegroundColor Red
    Write-Host "Please install Git or use GitHub Desktop" -ForegroundColor Yellow
    Set-Location $currentDir
    exit 1
}

# تهيئة Git
Write-Host "🔧 Initializing Git repository..." -ForegroundColor Yellow
git init | Out-Null
git add . | Out-Null
git commit -m "Deploy Flutter Web App" | Out-Null
git branch -M main | Out-Null

Write-Host "✅ Git initialized!" -ForegroundColor Green
Write-Host ""

# ربط المستودع
Write-Host "🔗 Linking to GitHub repository..." -ForegroundColor Yellow
$remoteUrl = "https://github.com/$githubUser/$repoName.git"

# التحقق من وجود remote
$remoteExists = $false
try {
    $null = git remote get-url origin 2>&1
    $remoteExists = $true
} catch {
    $remoteExists = $false
}

if ($remoteExists) {
    git remote set-url origin $remoteUrl
    Write-Host "✅ Remote updated!" -ForegroundColor Green
} else {
    git remote add origin $remoteUrl
    Write-Host "✅ Remote added!" -ForegroundColor Green
}

Write-Host ""

# رفع الملفات
Write-Host "🚀 Pushing to GitHub..." -ForegroundColor Yellow
Write-Host "Repository: $remoteUrl" -ForegroundColor Cyan
Write-Host ""

try {
    git push -f -u origin main
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✅ Successfully deployed to GitHub!" -ForegroundColor Green
        Write-Host ""
        Write-Host "📋 Next steps:" -ForegroundColor Cyan
        Write-Host "1. Go to: https://github.com/$githubUser/$repoName/settings/pages" -ForegroundColor White
        Write-Host "2. Enable GitHub Pages:" -ForegroundColor White
        Write-Host "   - Source: Deploy from a branch" -ForegroundColor Gray
        Write-Host "   - Branch: main" -ForegroundColor Gray
        Write-Host "   - Folder: / (root)" -ForegroundColor Gray
        Write-Host "   - Click Save" -ForegroundColor Gray
        Write-Host ""
        Write-Host "3. After a few minutes, your app will be available at:" -ForegroundColor White
        Write-Host "   https://$githubUser.github.io/$repoName/" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "❌ Push failed!" -ForegroundColor Red
        Write-Host "Make sure the repository exists and you have access to it." -ForegroundColor Yellow
    }
} catch {
    Write-Host ""
    Write-Host "❌ Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "You may need to authenticate with GitHub first." -ForegroundColor Yellow
}

# العودة للمجلد الأصلي
Set-Location $currentDir

Write-Host ""
Write-Host "✅ Deployment process completed!" -ForegroundColor Green
