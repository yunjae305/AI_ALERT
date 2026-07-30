[CmdletBinding()]
param(
    [ValidateSet("Test", "Codex", "Claude")]
    [string]$Source = "Test",

    [string]$PayloadFile = "",

    [string]$DisplayFile = ""
)

$ErrorActionPreference = "Stop"

$utf8 = New-Object System.Text.UTF8Encoding($false)
[Console]::InputEncoding = $utf8
[Console]::OutputEncoding = $utf8

$baseDirectory = Join-Path $env:LOCALAPPDATA "AI-Notifier"
$queueDirectory = Join-Path $baseDirectory "queue"
$logFile = Join-Path $baseDirectory "events.log"

New-Item -ItemType Directory -Force -Path $baseDirectory | Out-Null
New-Item -ItemType Directory -Force -Path $queueDirectory | Out-Null

function Write-AINLog {
    param([string]$Text)

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
    Add-Content -Path $logFile -Value "[$timestamp] $Text" -Encoding UTF8
}

function Get-PropertyValue {
    param(
        [object]$Object,
        [string]$Name,
        [object]$Default = $null
    )

    if ($null -eq $Object) {
        return $Default
    }

    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) {
        return $Default
    }

    return $property.Value
}

function Get-ProjectName {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return ""
    }

    try {
        $name = Split-Path -Leaf $Path.TrimEnd('\', '/')

        # Do not show configuration/system directory names in notification titles.
        if (
            [string]::IsNullOrWhiteSpace($name) -or
            $name.StartsWith(".") -or
            $name -ieq "system32"
        ) {
            return ""
        }

        return $name
    }
    catch {
        return ""
    }
}

function Limit-Text {
    param(
        [string]$Text,
        [int]$MaximumLength = 260
    )

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return "확인이 필요한 상태입니다."
    }

    $clean = ($Text -replace "\s+", " ").Trim()

    if ($clean.Length -gt $MaximumLength) {
        return $clean.Substring(0, $MaximumLength) + "..."
    }

    return $clean
}

function Test-NeedsInput {
    param([string]$Text)

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return $false
    }

    $clean = ($Text -replace "\s+", " ").Trim()
    $lines = $Text -split "(`r`n|`n|`r)"
    $lastLine = $lines |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
        Select-Object -Last 1

    if ($null -ne $lastLine) {
        $lastLine = $lastLine.Trim()

        if ($lastLine.EndsWith("?") -or $lastLine.EndsWith("？")) {
            return $true
        }
    }

    $patterns = @(
        "선택해\s*주세요",
        "알려\s*주세요",
        "확인해\s*주세요",
        "입력해\s*주세요",
        "답변해\s*주세요",
        "승인해\s*주세요",
        "어떻게\s*할까요",
        "진행할까요",
        "어느\s*것",
        "무엇을\s*원",
        "please\s+(choose|select|confirm|provide|tell|reply)",
        "which\s+.*\?",
        "what\s+.*\?"
    )

    foreach ($pattern in $patterns) {
        if ($clean -match $pattern) {
            return $true
        }
    }

    return $false
}

function Show-AINotification {
    param([object]$EventData)

    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    [System.Windows.Forms.Application]::EnableVisualStyles()

    $title = [string](Get-PropertyValue -Object $EventData -Name "title" -Default "AI 알림")
    $message = [string](Get-PropertyValue -Object $EventData -Name "message" -Default "")
    $severity = [string](Get-PropertyValue -Object $EventData -Name "severity" -Default "info")
    $compact = [bool](Get-PropertyValue -Object $EventData -Name "compact" -Default $false)

    # 본문이 없는 알림은 제목만 보여주므로 더 낮은 창을 쓴다.
    $hasMessage = -not $compact -and -not [string]::IsNullOrWhiteSpace($message)

    $form = New-Object System.Windows.Forms.Form
    $form.Width = 320

    if ($compact) {
        $form.Height = 68
    }
    elseif ($hasMessage) {
        $form.Height = 116
    }
    else {
        $form.Height = 74
    }

    $contentLeft = 20
    $contentWidth = $form.Width - $contentLeft - 16

    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
    $form.ShowInTaskbar = $false
    $form.TopMost = $true
    $form.BackColor = [System.Drawing.Color]::FromArgb(32, 33, 36)

    $workArea = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $form.Left = $workArea.Right - $form.Width - 18
    $form.Top = $workArea.Bottom - $form.Height - 18

    $accent = New-Object System.Windows.Forms.Panel
    $accent.Left = 0
    $accent.Top = 0
    $accent.Width = 6
    $accent.Height = $form.Height

    switch ($severity) {
        "error" {
            $accent.BackColor = [System.Drawing.Color]::FromArgb(234, 67, 53)
        }
        "attention" {
            $accent.BackColor = [System.Drawing.Color]::FromArgb(251, 188, 4)
        }
        default {
            $accent.BackColor = [System.Drawing.Color]::FromArgb(66, 133, 244)
        }
    }

    $titleLabel = New-Object System.Windows.Forms.Label

    $titleLabel.Left = $contentLeft
    $titleLabel.Width = $contentWidth
    $titleLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
    $titleLabel.AutoEllipsis = $true

    if ($compact) {
        $titleLabel.Top = 16
        $titleLabel.Height = 32
        $titleLabel.Font = New-Object System.Drawing.Font(
            "Segoe UI",
            12,
            [System.Drawing.FontStyle]::Bold
        )
    }
    else {
        $titleLabel.Top = 14
        $titleLabel.Height = 26
        $titleLabel.Font = New-Object System.Drawing.Font(
            "Segoe UI",
            11,
            [System.Drawing.FontStyle]::Bold
        )
    }

    $titleLabel.Text = $title
    $titleLabel.ForeColor = [System.Drawing.Color]::White
    $form.Controls.Add($accent)
    $form.Controls.Add($titleLabel)

    $messageLabel = $null
    $hintLabel = $null

    if (-not $compact) {
        $hintTop = 46

        if ($hasMessage) {
            $messageLabel = New-Object System.Windows.Forms.Label
            $messageLabel.Left = $contentLeft
            $messageLabel.Top = 42
            $messageLabel.Width = $contentWidth
            $messageLabel.Height = 44
            $messageLabel.Text = $message
            $messageLabel.ForeColor = [System.Drawing.Color]::FromArgb(218, 220, 224)
            $messageLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9)
            $messageLabel.AutoEllipsis = $true

            $form.Controls.Add($messageLabel)
            $hintTop = 90
        }

        $hintLabel = New-Object System.Windows.Forms.Label
        $hintLabel.Left = $contentLeft
        $hintLabel.Top = $hintTop
        $hintLabel.Width = $contentWidth
        $hintLabel.Height = 16
        $hintLabel.Text = "클릭하면 닫힙니다."
        $hintLabel.ForeColor = [System.Drawing.Color]::FromArgb(154, 160, 166)
        $hintLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8)

        $form.Controls.Add($hintLabel)
    }

    $closeAction = {
        if (-not $form.IsDisposed) {
            $form.Close()
        }
    }

    $form.Add_Click($closeAction)
    $accent.Add_Click($closeAction)
    $titleLabel.Add_Click($closeAction)

    if ($null -ne $messageLabel) {
        $messageLabel.Add_Click($closeAction)
    }

    if ($null -ne $hintLabel) {
        $hintLabel.Add_Click($closeAction)
    }

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 9000
    $timer.Add_Tick({
        $timer.Stop()

        if (-not $form.IsDisposed) {
            $form.Close()
        }
    })

    $form.Add_Shown({
        switch ($severity) {
            "error" {
                [System.Media.SystemSounds]::Hand.Play()
            }
            "attention" {
                [System.Media.SystemSounds]::Exclamation.Play()
            }
            default {
                [System.Media.SystemSounds]::Asterisk.Play()
            }
        }

        $timer.Start()
    })

    [System.Windows.Forms.Application]::Run($form)

    $timer.Dispose()
    $form.Dispose()
}

# Child process: display a prepared event and exit.
if (-not [string]::IsNullOrWhiteSpace($DisplayFile)) {
    try {
        $eventData = Get-Content -Raw -Encoding UTF8 -Path $DisplayFile |
            ConvertFrom-Json

        Show-AINotification -EventData $eventData
    }
    catch {
        Write-AINLog "Display error: $($_.Exception.Message)"
    }
    finally {
        Remove-Item -Force -ErrorAction SilentlyContinue $DisplayFile
    }

    exit 0
}

$title = "AI 알림 테스트"
$message = "테스트 알림이 정상적으로 작동합니다."
$severity = "info"
$eventName = "Test"
$compact = $false

try {
    $payload = ""

    if (-not [string]::IsNullOrWhiteSpace($PayloadFile)) {
        if (-not (Test-Path -LiteralPath $PayloadFile)) {
            throw "Payload file not found: $PayloadFile"
        }

        $payload = Get-Content -Raw -Encoding UTF8 -LiteralPath $PayloadFile

        # The Codex bridge writes temporary payload files into this queue.
        try {
            $resolvedPayload = (Resolve-Path -LiteralPath $PayloadFile).Path
            $resolvedQueue = (Resolve-Path -LiteralPath $queueDirectory).Path

            if ($resolvedPayload.StartsWith($resolvedQueue, [System.StringComparison]::OrdinalIgnoreCase)) {
                Remove-Item -Force -ErrorAction SilentlyContinue -LiteralPath $PayloadFile
            }
        }
        catch {
            # Cleanup failure is non-fatal.
        }
    }
    elseif ([Console]::IsInputRedirected) {
        $payload = [Console]::In.ReadToEnd()
    }

    $data = $null

    if (-not [string]::IsNullOrWhiteSpace($payload)) {
        try {
            $data = $payload | ConvertFrom-Json -ErrorAction Stop
        }
        catch {
            Write-AINLog "JSON parse error: $($_.Exception.Message) | Payload: $payload"
            $data = $null
        }
    }

    if ($Source -eq "Codex") {
        $title = "Codex 응답 완료"
        $message = ""
        $severity = "info"
        $eventName = "agent-turn-complete"

        if ($null -ne $data) {
            $notifyType = [string](
                Get-PropertyValue -Object $data -Name "type" -Default ""
            )
            $projectName = Get-ProjectName -Path (
                [string](Get-PropertyValue -Object $data -Name "cwd" -Default "")
            )
            $lastMessage = [string](
                Get-PropertyValue -Object $data -Name "last-assistant-message" -Default ""
            )

            if ($notifyType -eq "agent-turn-complete") {
                if (Test-NeedsInput -Text $lastMessage) {
                    $title = "입력 필요"
                    $message = ""
                    $severity = "attention"
                    $compact = $true
                }
                else {
                    if (-not [string]::IsNullOrWhiteSpace($projectName)) {
                        $title += " · $projectName"
                    }
                }
            }
        }
    }
    elseif ($Source -eq "Claude") {
        $title = "Claude Code 알림"
        $message = ""
        $severity = "attention"
        $eventName = "Unknown"

        if ($null -ne $data) {
            $eventName = [string](
                Get-PropertyValue -Object $data -Name "hook_event_name" -Default "Unknown"
            )
            $projectName = Get-ProjectName -Path (
                [string](Get-PropertyValue -Object $data -Name "cwd" -Default "")
            )

            switch ($eventName) {
                "Stop" {
                    $lastMessage = [string](
                        Get-PropertyValue -Object $data -Name "last_assistant_message" -Default ""
                    )

                    if (Test-NeedsInput -Text $lastMessage) {
                        $title = "입력 필요"
                        $message = ""
                        $severity = "attention"
                        $compact = $true
                    }
                    else {
                        $title = "Claude Code 응답 완료"
                        $severity = "info"
                    }
                }

                "PermissionRequest" {
                    $toolName = [string](
                        Get-PropertyValue -Object $data -Name "tool_name" -Default "도구"
                    )
                    $toolInput = Get-PropertyValue -Object $data -Name "tool_input" -Default $null
                    $description = [string](
                        Get-PropertyValue -Object $toolInput -Name "description" -Default ""
                    )

                    $title = "Claude Code 승인 필요"
                    $severity = "attention"

                    if (-not [string]::IsNullOrWhiteSpace($description)) {
                        $message = Limit-Text -Text $description
                    }
                    else {
                        $message = "$toolName 실행을 승인해야 작업이 계속됩니다."
                    }
                }

                "Elicitation" {
                    $title = "Claude Code 입력 양식 필요"
                    $severity = "attention"
                    $message = "MCP 도구가 추가 입력을 요청했습니다. VS Code에서 확인하세요."
                }

                "StopFailure" {
                    $errorType = [string](
                        Get-PropertyValue -Object $data -Name "error" -Default "unknown"
                    )
                    $errorDetails = [string](
                        Get-PropertyValue -Object $data -Name "error_details" -Default ""
                    )
                    $lastMessage = [string](
                        Get-PropertyValue -Object $data -Name "last_assistant_message" -Default ""
                    )

                    $title = "Claude Code 작업 실패"
                    $severity = "error"

                    if (-not [string]::IsNullOrWhiteSpace($lastMessage)) {
                        $message = Limit-Text -Text $lastMessage
                    }
                    elseif (-not [string]::IsNullOrWhiteSpace($errorDetails)) {
                        $message = Limit-Text -Text "$errorType · $errorDetails"
                    }
                    else {
                        $message = "오류 유형: $errorType"
                    }
                }

                "Notification" {
                    $notificationType = [string](
                        Get-PropertyValue -Object $data -Name "notification_type" -Default ""
                    )
                    $notificationTitle = [string](
                        Get-PropertyValue -Object $data -Name "title" -Default ""
                    )
                    $notificationMessage = [string](
                        Get-PropertyValue -Object $data -Name "message" -Default ""
                    )

                    switch ($notificationType) {
                        "agent_needs_input" {
                            $title = "입력 필요"
                            $message = ""
                            $severity = "attention"
                            $compact = $true
                        }

                        "agent_completed" {
                            $title = "Claude 백그라운드 작업 완료"
                            $severity = "info"
                        }

                        default {
                            if (-not [string]::IsNullOrWhiteSpace($notificationTitle)) {
                                $title = $notificationTitle
                            }
                            else {
                                $title = "Claude Code 알림"
                            }

                            $severity = "attention"
                        }
                    }

                    if (-not $compact) {
                        $message = Limit-Text -Text $notificationMessage
                    }
                }
            }

        }
    }

    $eventFile = Join-Path $queueDirectory (
        "event-" + [Guid]::NewGuid().ToString("N") + ".json"
    )

    @{
        title = $title
        message = $message
        severity = $severity
        compact = $compact
        source = $Source
        event = $eventName
        created_at = (Get-Date).ToString("o")
    } | ConvertTo-Json -Compress |
        Set-Content -Encoding UTF8 -Path $eventFile

    $scriptPathQuoted = '"' + $PSCommandPath + '"'
    $eventFileQuoted = '"' + $eventFile + '"'

    $childArguments = @(
        "-NoProfile",
        "-ExecutionPolicy", "Bypass",
        "-STA",
        "-File", $scriptPathQuoted,
        "-DisplayFile", $eventFileQuoted
    )

    Start-Process `
        -FilePath "powershell.exe" `
        -ArgumentList $childArguments `
        -WindowStyle Hidden | Out-Null

    Write-AINLog "Queued: source=$Source event=$eventName title=$title"
    exit 0
}
catch {
    Write-AINLog "Handler error: $($_.Exception.Message)"

    try {
        Add-Type -AssemblyName System.Windows.Forms

        $defaultEventData = @{
            title = switch ($Source) {
                "Codex" { "Codex 응답 완료" }
                "Claude" { "Claude Code 응답 완료" }
                default { "AI 알림" }
            }
            message = ""
            severity = "info"
            compact = $false
        }

        Show-AINotification -EventData $defaultEventData
    }
    catch {
        Write-AINLog "Error in fallback notification: $($_.Exception.Message)"
    }

    exit 0
}
