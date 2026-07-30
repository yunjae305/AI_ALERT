[CmdletBinding()]
param(
    [string]$DestinationPath = "C:\AI-Notifier"
)

$ErrorActionPreference = "Stop"

Write-Host "AI-Notifier 설치를 시작합니다..." -ForegroundColor Green

$repo = "yunjae305/AI_ALERT"
$branch = "main"

# GitHub에서 최신 파일 다운로드
Write-Host "GitHub에서 최신 파일을 다운로드 중..." -ForegroundColor Cyan

$tempDir = Join-Path $env:TEMP "AI-Notifier-install"
if (Test-Path -Path $tempDir) {
    Remove-Item -Path $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

# 필요한 파일들 다운로드
$files = @("codex-bridge.vbs", "notify.ps1", "README.md")
$baseUrl = "https://raw.githubusercontent.com/$repo/$branch"

foreach ($file in $files) {
    try {
        $url = "$baseUrl/$file"
        $outFile = Join-Path $tempDir $file

        Invoke-WebRequest -Uri $url -OutFile $outFile -UseBasicParsing
        Write-Host "✓ 다운로드: $file" -ForegroundColor Green
    }
    catch {
        Write-Host "✗ 다운로드 실패: $file - $_" -ForegroundColor Red
        exit 1
    }
}

# 설치 디렉토리 생성
if (-not (Test-Path -Path $DestinationPath)) {
    New-Item -ItemType Directory -Force -Path $DestinationPath | Out-Null
    Write-Host "✓ 설치 디렉토리 생성: $DestinationPath" -ForegroundColor Green
}

# 파일 복사
foreach ($file in $files) {
    $source = Join-Path $tempDir $file
    $dest = Join-Path $DestinationPath $file
    Copy-Item -Path $source -Destination $dest -Force
}

# update.ps1 다운로드
try {
    $updateUrl = "$baseUrl/update.ps1"
    $updateFile = Join-Path $DestinationPath "update.ps1"
    Invoke-WebRequest -Uri $updateUrl -OutFile $updateFile -UseBasicParsing
    Write-Host "✓ 다운로드: update.ps1" -ForegroundColor Green
}
catch {
    Write-Host "⚠ update.ps1 다운로드 실패 (무시됨)" -ForegroundColor Yellow
}

# .claude 디렉토리
$claudeDir = Join-Path $DestinationPath ".claude"
if (-not (Test-Path -Path $claudeDir)) {
    New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
}

# settings.local.json 다운로드 (있으면)
try {
    $settingsUrl = "$baseUrl/.claude/settings.local.json"
    $settingsDest = Join-Path $claudeDir "settings.local.json"

    if (Test-Path -Path $settingsDest) {
        $backupPath = "$settingsDest.backup"
        Copy-Item -Path $settingsDest -Destination $backupPath -Force
        Write-Host "✓ 기존 설정 백업: $backupPath" -ForegroundColor Yellow
    }

    Invoke-WebRequest -Uri $settingsUrl -OutFile $settingsDest -UseBasicParsing
    Write-Host "✓ 다운로드: settings.local.json" -ForegroundColor Green
}
catch {
    Write-Host "⚠ settings.local.json 다운로드 실패 (무시됨)" -ForegroundColor Yellow
}

# 임시 디렉토리 정리
Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "`n설치 완료!" -ForegroundColor Green
Write-Host "설치 경로: $DestinationPath" -ForegroundColor Cyan
Write-Host "`n다음 단계:" -ForegroundColor Yellow
Write-Host "1. Claude Code에서 AI-Notifier를 설정하세요"
Write-Host "2. Codex와 연동되었는지 테스트하세요"
Write-Host "`n업데이트:" -ForegroundColor Yellow
Write-Host "업데이트를 확인하려면: .\update.ps1" -ForegroundColor Cyan
