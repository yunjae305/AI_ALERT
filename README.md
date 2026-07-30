# AI-Notifier (AI_ALERT)

Claude Code / Codex 가 응답을 마치거나 입력을 기다릴 때 데스크톱 알림을 띄웁니다.

## 설치

PowerShell 을 열고 아래 한 줄을 붙여넣으세요.

```powershell
iex (irm https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1).TrimStart([char]0xFEFF)
```

> 실행 정책(ExecutionPolicy)을 바꿀 필요가 없습니다. 다운로드한 파일이 아니라
> 문자열을 바로 실행하므로 `Restricted` 상태에서도 그대로 동작합니다.

설치 스크립트가 자동으로 처리하는 것:

- `C:\AI-Notifier` 에 스크립트 설치
- `%USERPROFILE%\.claude\settings.json` 에 Claude Code 훅 등록
- `%USERPROFILE%\.codex\config.toml` 에 Codex `notify` 등록
- 기존 설정 파일은 `.backup` 으로 백업

**설정 파일을 직접 고칠 필요는 없습니다.** 설치 후 Claude Code / Codex 를 재시작하면 됩니다.

다른 경로에 설치하려면:

```powershell
$i = [scriptblock]::Create((irm https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1).TrimStart([char]0xFEFF))
& $i -DestinationPath "D:\Tools\AI-Notifier"
```

## 업데이트

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\AI-Notifier\update.ps1"
```

## 테스트

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\AI-Notifier\notify.ps1" -Source Claude
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\AI-Notifier\notify.ps1" -Source Codex
```

## 등록되는 설정

설치 스크립트가 아래 내용을 자동으로 써 넣습니다. 참고용이며 직접 입력할 필요는 없습니다.

`%USERPROFILE%\.claude\settings.json`

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File \"C:\\AI-Notifier\\notify.ps1\" -Source Claude",
            "timeout": 10
          }
        ]
      }
    ]
  }
}
```

`Stop` 외에 `PermissionRequest`, `Elicitation`, `StopFailure`, `Notification` 도 같은 방식으로 등록됩니다.

`%USERPROFILE%\.codex\config.toml`

```toml
notify = [
  "powershell.exe",
  "-NoProfile",
  "-ExecutionPolicy", "Bypass",
  "-STA",
  "-WindowStyle", "Hidden",
  "-File", "C:\\AI-Notifier\\notify.ps1",
  "-Source", "Codex",
  "-Payload"
]
```

## 동작

| 상황 | 표시 |
| --- | --- |
| 응답 완료 | `Claude Code 응답 완료` / `Codex 응답 완료` |
| 질문으로 끝남 | `입력 필요` (작은 창) |
| 승인 필요 | `Claude Code 승인 필요` + 도구 설명 |
| 작업 실패 | `Claude Code 작업 실패` + 오류 |

- 9초 후 자동으로 닫히고, 클릭해도 닫힙니다.
- 오류가 나도 알림 자체는 뜨고, 상세 내용은 로그에만 남습니다.

## 문제 해결

로그 확인:

```powershell
Get-Content "$env:LOCALAPPDATA\AI-Notifier\events.log" -Tail 20
```

알림이 안 뜰 때:

```powershell
# 1. 스크립트가 설치됐는지
Test-Path "C:\AI-Notifier\notify.ps1"

# 2. 직접 실행해보기 (창이 떠야 정상)
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\AI-Notifier\notify.ps1"

# 3. 훅이 등록됐는지
(Get-Content "$env:USERPROFILE\.claude\settings.json" -Raw | ConvertFrom-Json).hooks.Stop
```

`... 스크립트를 실행할 수 없으므로 ... 로드할 수 없습니다` 오류가 나면 실행 정책 때문입니다.
위처럼 `powershell -NoProfile -ExecutionPolicy Bypass -File` 을 앞에 붙여 실행하세요.
훅과 Codex 브릿지는 이미 이 옵션을 포함하고 있어 별도 설정이 필요 없습니다.

> `.\notify.ps1` 은 현재 폴더에 파일이 있을 때만 동작합니다. 다른 폴더에서는 전체 경로를 쓰세요.

## 파일 구조

```
C:\AI-Notifier\
├── install.ps1        설치 + 설정 자동 등록
├── update.ps1         업데이트
├── notify.ps1         알림 표시
└── README.md
```

## 라이선스

MIT
