# AI-Notifier (AI_ALERT)

Claude Code와 Codex 완료 알림을 데스크톱에 표시하는 윈도우 알림 시스템입니다.

## 빠른 설치

### 방법 1: PowerShell (권장)

PowerShell을 관리자로 실행 후:

```powershell
$url = 'https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1'
$script = Invoke-WebRequest -Uri $url -UseBasicParsing | Select-Object -ExpandProperty Content
Invoke-Expression $script
```

### 방법 2: 다른 경로에 설치

```powershell
$url = 'https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1'
$script = Invoke-WebRequest -Uri $url -UseBasicParsing | Select-Object -ExpandProperty Content
$script | Invoke-Expression -ArgumentList @('-DestinationPath', 'D:\MyApps\AI-Notifier')
```

### 방법 3: 직접 스크립트 다운로드

```powershell
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1' -OutFile 'install.ps1' -UseBasicParsing
.\install.ps1
```

## 설치 후 설정

### Claude Code 설정

Claude Code의 설정 파일 (`.claude/settings.json` 또는 `.claude/settings.local.json`)에 다음을 추가하세요:

```json
{
  "hooks": {
    "on-stop": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\\AI-Notifier\\notify.ps1 -Source Claude"
  }
}
```

> **경로 변경 시**: 위의 `C:\AI-Notifier`를 설치한 경로로 변경하세요.

## 업데이트

설치 폴더에서 다음 명령어 실행:

```powershell
.\update.ps1
```

또는 자동으로 확인하고 업데이트:

```powershell
.\update.ps1 -Confirm:$false
```

## 수동 테스트

```powershell
# 기본 테스트 알림
.\notify.ps1

# Codex 알림 테스트
.\notify.ps1 -Source Codex

# Claude Code 알림 테스트
.\notify.ps1 -Source Claude
```

## 기능

- ✓ 간단한 제목 표시 (메시지 제거)
- ✓ 자동 닫기 (9초)
- ✓ 클릭으로 닫기 가능
- ✓ 에러 발생 시 자동 폴백
- ✓ 로그 기록
- ✓ **자동 업데이트** (GitHub 연동)

## 파일 구조

```
AI-Notifier/
├── install.ps1          # 자동 설치 스크립트
├── update.ps1           # 자동 업데이트 스크립트
├── notify.ps1           # 메인 알림 스크립트
├── codex-bridge.vbs     # Codex 연동 브릿지
├── README.md            # 이 파일
└── .claude/
    └── settings.local.json
```

## 문제 해결

### 알림이 표시되지 않는 경우

1. 로그 파일 확인:
   ```
   %LOCALAPPDATA%\AI-Notifier\events.log
   ```

2. PowerShell 실행 정책 확인:
   ```powershell
   Get-ExecutionPolicy
   ```
   결과가 `Restricted`이면 다음 명령어 실행:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

3. 수동으로 테스트:
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\AI-Notifier\notify.ps1"
   ```

### 설치 중 오류 발생

- 인터넷 연결 확인
- GitHub 접근 가능 여부 확인
- 방화벽 설정 확인

## 라이선스

MIT
