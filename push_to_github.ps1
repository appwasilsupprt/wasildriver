# Script to push web_deploy folder to GitHub
# سكربت لرفع مجلد web_deploy إلى GitHub

Write-Host "=== Push to GitHub ===" -ForegroundColor Green
Write-Host ""

# Check if web_deploy folder exists
if (-not (Test-Path "web_deploy")) {
    Write-Host "Error: web_deploy folder not found!" -ForegroundColor Red
    Write-Host "Please run deploy_to_github_pages.ps1 first" -ForegroundColor Yellow
    exit 1
}

# Check if Git is installed
$gitInstalled = $false
try {
    $null = git --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        $gitInstalled = $true
    }
} catch {
    $gitInstalled = $false
}

if (-not $gitInstalled) {
    Write-Host "Git is not installed!" -ForegroundColor Red
    Write-Host "Please install GitHub Desktop from: https://desktop.github.com/" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Or use GitHub Desktop manually:" -ForegroundColor Cyan
    Write-Host "1. File -> Add Local Repository -> Select folder: web_deploy" -ForegroundColor White
    Write-Host "2. Commit -> Publish repository" -ForegroundColor White
    exit 1
}

# Get repository info
Write-Host "Enter GitHub username: " -NoNewline -ForegroundColor Cyan
$username = Read-Host

if ([string]::IsNullOrWhiteSpace($username)) {
    Write-Host "Error: Username is required!" -ForegroundColor Red
    exit 1
}

Write-Host "Enter repository name: " -NoNewline -ForegroundColor Cyan
$repoName = Read-Host

if ([string]::IsNullOrWhiteSpace($repoName)) {
    Write-Host "Error: Repository name is required!" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Repository: https://github.com/$username/$repoName" -ForegroundColor Green
Write-Host ""

# Check if repository exists on GitHub
Write-Host "Checking if repository exists..." -ForegroundColor Yellow
$repoUrl = "https://github.com/$username/$repoName"
$repoExists = $false

try {
    $response = Invoke-WebRequest -Uri $repoUrl -Method Head -ErrorAction SilentlyContinue
    if ($response.StatusCode -eq 200) {
        $repoExists = $true
    }
} catch {
    $repoExists = $false
}

if (-not $repoExists) {
    Write-Host "Warning: Repository does not exist on GitHub!" -ForegroundColor Yellow
    Write-Host "Please create it first at: https://github.com/new" -ForegroundColor Yellow
    Write-Host ""
    $continue = Read-Host "Do you want to continue anyway? (y/n)"
    if ($continue -ne "y" -and $continue -ne "Y") {
        exit 0
    }
}

# Navigate to web_deploy folder
$currentDir = Get-Location
Set-Location "web_deploy"

# Check if Git is initialized
if (-not (Test-Path ".git")) {
    Write-Host "Initializing Git..." -ForegroundColor Yellow
    git init | Out-Null
    git add . | Out-Null
    git commit -m "Deploy Wasil Driver Web App" | Out-Null
    Write-Host "Git initialized!" -ForegroundColor Green
}

# Check if remote exists
$remoteExists = $false
try {
    $null = git remote get-url origin 2>&1
    $remoteExists = $true
} catch {
    $remoteExists = $false
}

# Add or update remote
if ($remoteExists) {
    Write-Host "Updating remote URL..." -ForegroundColor Yellow
    git remote set-url origin "https://github.com/$username/$repoName.git"
} else {
    Write-Host "Adding remote..." -ForegroundColor Yellow
    git remote add origin "https://github.com/$username/$repoName.git"
}

# Create main branch
Write-Host "Creating main branch..." -ForegroundColor Yellow
git branch -M main 2>&1 | Out-Null

# Add all files
Write-Host "Adding files..." -ForegroundColor Yellow
git add . | Out-Null

# Commit changes
Write-Host "Committing changes..." -ForegroundColor Yellow
git commit -m "Update Wasil Driver Web App" 2>&1 | Out-Null

# Push to GitHub
Write-Host ""
Write-Host "Pushing to GitHub..." -ForegroundColor Yellow
Write-Host "You may be prompted for credentials." -ForegroundColor Cyan
Write-Host ""

try {
    git push -u origin main
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "Successfully pushed to GitHub!" -ForegroundColor Green
        Write-Host ""
        Write-Host "Next steps:" -ForegroundColor Cyan
        Write-Host "1. Go to: https://github.com/$username/$repoName/settings/pages" -ForegroundColor White
        Write-Host "2. Enable GitHub Pages:" -ForegroundColor White
        Write-Host "   - Source: Deploy from a branch" -ForegroundColor Gray
        Write-Host "   - Branch: main" -ForegroundColor Gray
        Write-Host "   - Folder: / (root)" -ForegroundColor Gray
        Write-Host "   - Click Save" -ForegroundColor Gray
        Write-Host ""
        Write-Host "3. After a few minutes, app will be available at:" -ForegroundColor White
        Write-Host "   https://$username.github.io/$repoName/" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "Push failed. Possible reasons:" -ForegroundColor Red
        Write-Host "- Repository does not exist on GitHub" -ForegroundColor Yellow
        Write-Host "- Authentication failed" -ForegroundColor Yellow
        Write-Host "- Network issues" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "Try using GitHub Desktop instead:" -ForegroundColor Cyan
        Write-Host "1. File -> Add Local Repository -> Select folder: web_deploy" -ForegroundColor White
        Write-Host "2. Commit -> Publish repository" -ForegroundColor White
    }
} catch {
    Write-Host ""
    Write-Host "Error pushing to GitHub:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Try using GitHub Desktop instead:" -ForegroundColor Cyan
    Write-Host "1. File -> Add Local Repository -> Select folder: web_deploy" -ForegroundColor White
    Write-Host "2. Commit -> Publish repository" -ForegroundColor White
}

Set-Location $currentDir
Write-Host ""

