# Script to setup Git and push to GitHub
# سكربت إعداد Git ورفع المشروع على GitHub

Write-Host "=== Git Setup Script ===" -ForegroundColor Green
Write-Host ""

# Check if Git is installed
$gitInstalled = $false
try {
    $gitVersion = git --version 2>$null
    if ($gitVersion) {
        $gitInstalled = $true
        Write-Host "Git is installed: $gitVersion" -ForegroundColor Green
    }
} catch {
    $gitInstalled = $false
}

if (-not $gitInstalled) {
    Write-Host "Git is NOT installed!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Git first from:" -ForegroundColor Yellow
    Write-Host "https://git-scm.com/download/win" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "After installation, restart this script." -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Check if Git repository exists
if (Test-Path .git) {
    Write-Host "Found existing Git repository" -ForegroundColor Green
} else {
    Write-Host "Initializing new Git repository..." -ForegroundColor Yellow
    git init
    Write-Host "Repository initialized" -ForegroundColor Green
}

Write-Host ""

# Check for sensitive files
Write-Host "Checking for sensitive files..." -ForegroundColor Yellow
$sensitiveFiles = @(
    "android\key.properties",
    "android\upload-keystore.jks",
    "android\local.properties"
)

foreach ($file in $sensitiveFiles) {
    if (Test-Path $file) {
        Write-Host "Warning: Found sensitive file: $file" -ForegroundColor Yellow
        Write-Host "  Make sure this file is in .gitignore" -ForegroundColor Yellow
    }
}

Write-Host ""

# Show Git status
Write-Host "Current Git status:" -ForegroundColor Cyan
git status

Write-Host ""
Write-Host "=== Next Steps ===" -ForegroundColor Green
Write-Host ""
Write-Host "1. Review files to be added:" -ForegroundColor Yellow
Write-Host "   git status" -ForegroundColor Cyan
Write-Host ""
Write-Host "2. Add files:" -ForegroundColor Yellow
Write-Host "   git add ." -ForegroundColor Cyan
Write-Host ""
Write-Host "3. Create first commit:" -ForegroundColor Yellow
Write-Host "   git commit -m 'Initial commit: Wasil Driver App'" -ForegroundColor Cyan
Write-Host ""
Write-Host "4. Add GitHub repository (replace YOUR_USERNAME and REPO_NAME):" -ForegroundColor Yellow
Write-Host "   git remote add origin https://github.com/YOUR_USERNAME/REPO_NAME.git" -ForegroundColor Cyan
Write-Host ""
Write-Host "5. Push changes:" -ForegroundColor Yellow
Write-Host "   git branch -M main" -ForegroundColor Cyan
Write-Host "   git push -u origin main" -ForegroundColor Cyan
Write-Host ""
Write-Host "For more details, see GITHUB_SETUP.md" -ForegroundColor Green
