[CmdletBinding()]
param(
    [string]$InstallPath = "C:\AI-Notifier"
)

$ErrorActionPreference = "Stop"

$repo = "yunjae305/AI_ALERT"
$branch = "main"
$installerUrl = "https://raw.githubusercontent.com/$repo/$branch/install.ps1"

Write-Host ""
Write-Host "AI-Notifier 를 최신 버전으로 갱신합니다..." -ForegroundColor Green
Write-Host ""

# Updating means re-running the installer rather than copying files over.
# The scripts are only half of an install: the Claude Code hooks and the
# Codex notify command also change between versions, and a file-only update
# would leave an existing install pointing at the old configuration.
try {
    $code = (Invoke-WebRequest -Uri $installerUrl -UseBasicParsing).Content
}
catch {
    Write-Host "설치 스크립트를 받지 못했습니다: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Run it as a script block, not a file. A downloaded .ps1 is blocked by the
# default Restricted execution policy; a script block built from a string
# is not. A leading BOM would be parsed as part of the first token, so drop
# it if the response carries one.
$installer = [scriptblock]::Create($code.TrimStart([char]0xFEFF))

& $installer -DestinationPath $InstallPath
