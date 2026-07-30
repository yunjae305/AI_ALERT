[CmdletBinding()]
param(
    [string]$InstallPath = "C:\AI-Notifier"
)

$ErrorActionPreference = "Stop"

Write-Host "AI-Notifier 업데이트를 확인 중..." -ForegroundColor Green

$repo = "yunjae305/AI_ALERT"
$branch = "main"
$baseUrl = "https://raw.githubusercontent.com/$repo/$branch"

if (-not (Test-Path -Path $InstallPath)) {
    Write-Host "✗ 설치 경로를 찾을 수 없습니다: $InstallPath" -ForegroundColor Red
    Write-Host "설치를 먼저 진행하세요." -ForegroundColor Yellow
    exit 1
}

$tempDir = Join-Path $env:TEMP "AI-Notifier-update"
if (Test-Path -Path $tempDir) {
    Remove-Item -Path $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

# 업데이트할 파일들
$files = @("codex-bridge.vbs", "notify.ps1", "README.md")

$updatedFiles = @()
$hasUpdates = $false

foreach ($file in $files) {
    try {
        $url = "$baseUrl/$file"
        $outFile = Join-Path $tempDir $file
        $installedFile = Join-Path $InstallPath $file

        Invoke-WebRequest -Uri $url -OutFile $outFile -UseBasicParsing

        # 파일 비교
        if (Test-Path -Path $installedFile) {
            $installed = Get-Content -Path $installedFile -Raw
            $remote = Get-Content -Path $outFile -Raw

            if ($installed -ne $remote) {
                Write-Host "✓ 업데이트 가능: $file" -ForegroundColor Green
                $updatedFiles += $file
                $hasUpdates = $true
            }
            else {
                Write-Host "• 최신 버전: $file" -ForegroundColor Cyan
            }
        }
        else {
            Write-Host "✓ 새 파일: $file" -ForegroundColor Green
            $updatedFiles += $file
            $hasUpdates = $true
        }
    }
    catch {
        Write-Host "✗ 확인 실패: $file - $_" -ForegroundColor Red
    }
}

if ($hasUpdates) {
    Write-Host "`n업데이트 파일을 발견했습니다." -ForegroundColor Yellow
    $confirm = Read-Host "업데이트를 진행하시겠습니까? (Y/n)"

    if ($confirm -ne "n") {
        foreach ($file in $updatedFiles) {
            $source = Join-Path $tempDir $file
            $dest = Join-Path $InstallPath $file

            # 백업 생성
            if (Test-Path -Path $dest) {
                $backupPath = "$dest.backup"
                Copy-Item -Path $dest -Destination $backupPath -Force
            }

            Copy-Item -Path $source -Destination $dest -Force
            Write-Host "✓ 업데이트됨: $file" -ForegroundColor Green
        }

        Write-Host "`n업데이트 완료!" -ForegroundColor Green
    }
    else {
        Write-Host "업데이트를 취소했습니다." -ForegroundColor Yellow
    }
}
else {
    Write-Host "`n최신 버전을 사용 중입니다." -ForegroundColor Green
}

# 임시 디렉토리 정리
Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
