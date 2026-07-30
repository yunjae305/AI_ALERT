[CmdletBinding()]
param(
    [string]$DestinationPath = "C:\AI-Notifier"
)

$ErrorActionPreference = "Stop"

$repo = "yunjae305/AI_ALERT"
$branch = "main"
$baseUrl = "https://raw.githubusercontent.com/$repo/$branch"

Write-Host ""
Write-Host "AI-Notifier 설치를 시작합니다..." -ForegroundColor Green
Write-Host ""

# ---------------------------------------------------------------
# 1. 파일 다운로드
# ---------------------------------------------------------------
$files = @("notify.ps1", "codex-bridge.vbs", "update.ps1", "README.md")

$tempDir = Join-Path $env:TEMP "AI-Notifier-install"
if (Test-Path -LiteralPath $tempDir) {
    Remove-Item -LiteralPath $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null

foreach ($file in $files) {
    try {
        Invoke-WebRequest -Uri "$baseUrl/$file" `
            -OutFile (Join-Path $tempDir $file) -UseBasicParsing
        Write-Host "  다운로드: $file" -ForegroundColor Green
    }
    catch {
        Write-Host "  다운로드 실패: $file" -ForegroundColor Red
        Write-Host "  $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

if (-not (Test-Path -LiteralPath $DestinationPath)) {
    New-Item -ItemType Directory -Force -Path $DestinationPath | Out-Null
}

foreach ($file in $files) {
    Copy-Item -LiteralPath (Join-Path $tempDir $file) `
        -Destination (Join-Path $DestinationPath $file) -Force
}

Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue

# codex-bridge.vbs 는 notify.ps1 경로를 내부에 들고 있으므로
# 기본 경로가 아닌 곳에 설치하면 그 경로를 바꿔 써야 한다.
if ($DestinationPath -ne "C:\AI-Notifier") {
    $bridgePath = Join-Path $DestinationPath "codex-bridge.vbs"
    $bridge = Get-Content -LiteralPath $bridgePath -Raw -Encoding UTF8
    $bridge = $bridge.Replace(
        'C:\AI-Notifier\notify.ps1',
        (Join-Path $DestinationPath "notify.ps1")
    )
    Set-Content -LiteralPath $bridgePath -Value $bridge -Encoding UTF8
}

Write-Host "  설치 경로: $DestinationPath" -ForegroundColor Cyan
Write-Host ""

$notifyScript = Join-Path $DestinationPath "notify.ps1"
$codexBridge = Join-Path $DestinationPath "codex-bridge.vbs"

# ---------------------------------------------------------------
# 2. Claude Code 설정 (~/.claude/settings.json)
# ---------------------------------------------------------------
$claudeDir = Join-Path $env:USERPROFILE ".claude"
$claudeSettings = Join-Path $claudeDir "settings.json"

try {
    if (-not (Test-Path -LiteralPath $claudeDir)) {
        New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
    }

    $settings = $null

    if (Test-Path -LiteralPath $claudeSettings) {
        Copy-Item -LiteralPath $claudeSettings `
            -Destination "$claudeSettings.backup" -Force

        $raw = Get-Content -LiteralPath $claudeSettings -Raw -Encoding UTF8

        if (-not [string]::IsNullOrWhiteSpace($raw)) {
            $settings = $raw | ConvertFrom-Json
        }
    }

    if ($null -eq $settings) {
        $settings = New-Object PSObject
    }

    $command = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "' +
               $notifyScript + '" -Source Claude'

    function New-HookEntry {
        param([string]$Matcher)

        $hook = [ordered]@{
            type    = "command"
            command = $command
            timeout = 10
        }

        $entry = [ordered]@{}

        if (-not [string]::IsNullOrWhiteSpace($Matcher)) {
            $entry["matcher"] = $Matcher
        }

        $entry["hooks"] = @($hook)

        return $entry
    }

    $hooks = [ordered]@{
        Stop              = @((New-HookEntry))
        PermissionRequest = @((New-HookEntry))
        Elicitation       = @((New-HookEntry))
        StopFailure       = @((New-HookEntry))
        Notification      = @(
            (New-HookEntry -Matcher "agent_needs_input"),
            (New-HookEntry -Matcher "agent_completed")
        )
    }

    $settings | Add-Member -NotePropertyName "hooks" `
        -NotePropertyValue $hooks -Force

    $settings | ConvertTo-Json -Depth 20 |
        Set-Content -LiteralPath $claudeSettings -Encoding UTF8

    Write-Host "  Claude Code 설정 완료" -ForegroundColor Green
    Write-Host "  $claudeSettings" -ForegroundColor DarkGray
}
catch {
    Write-Host "  Claude Code 설정 실패: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host ""

# ---------------------------------------------------------------
# 3. Codex 설정 (~/.codex/config.toml)
# ---------------------------------------------------------------
$codexDir = Join-Path $env:USERPROFILE ".codex"
$codexConfig = Join-Path $codexDir "config.toml"

try {
    if (-not (Test-Path -LiteralPath $codexDir)) {
        Write-Host "  Codex가 설치되어 있지 않아 건너뜁니다." -ForegroundColor DarkGray
    }
    else {
        $notifyBlock = "notify = [" + [Environment]::NewLine +
                       '  "wscript.exe",' + [Environment]::NewLine +
                       '  "' + ($codexBridge -replace '\\', '\\') + '"' +
                       [Environment]::NewLine + "]"

        if (Test-Path -LiteralPath $codexConfig) {
            Copy-Item -LiteralPath $codexConfig `
                -Destination "$codexConfig.backup" -Force

            $toml = Get-Content -LiteralPath $codexConfig -Raw -Encoding UTF8

            # 기존 notify 항목이 있으면 교체, 없으면 파일 맨 앞에 추가한다.
            # notify 는 최상위 키이므로 첫 [table] 헤더보다 앞에 있어야 한다.
            $pattern = '(?ms)^\s*notify\s*=\s*(\[.*?\]|.*?$)'

            if ($toml -match $pattern) {
                $toml = [regex]::Replace($toml, $pattern, $notifyBlock, 1)
            }
            else {
                $toml = $notifyBlock + [Environment]::NewLine +
                        [Environment]::NewLine + $toml
            }

            Set-Content -LiteralPath $codexConfig -Value $toml -Encoding UTF8
        }
        else {
            Set-Content -LiteralPath $codexConfig -Value $notifyBlock -Encoding UTF8
        }

        Write-Host "  Codex 설정 완료" -ForegroundColor Green
        Write-Host "  $codexConfig" -ForegroundColor DarkGray
    }
}
catch {
    Write-Host "  Codex 설정 실패: $($_.Exception.Message)" -ForegroundColor Red
}

# ---------------------------------------------------------------
# 4. 완료
# ---------------------------------------------------------------
Write-Host ""
Write-Host "설치가 완료되었습니다." -ForegroundColor Green
Write-Host ""
Write-Host "Claude Code / Codex 를 재시작하면 알림이 동작합니다." -ForegroundColor Yellow
Write-Host ""
Write-Host "테스트:" -ForegroundColor Yellow
Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File `"$notifyScript`" -Source Claude" -ForegroundColor Cyan
Write-Host ""
Write-Host "업데이트:" -ForegroundColor Yellow
Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File `"$DestinationPath\update.ps1`"" -ForegroundColor Cyan
Write-Host ""
