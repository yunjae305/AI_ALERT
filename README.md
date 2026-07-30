# AI-Notifier (AI_ALERT)

Claude Code와 Codex 완료 알림을 데스크톱에 표시하는 윈도우 알림 시스템입니다.

## 빠른 설치 (완전 자동)

### PowerShell 실행 후:

```powershell
$url = 'https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1'
$script = Invoke-WebRequest -Uri $url -UseBasicParsing | Select-Object -ExpandProperty Content
Invoke-Expression $script -ArgumentList @('-ProjectPath', 'C:\path\to\your\project\.claude')
```

> **주의**: `C:\path\to\your\project\.claude`를 당신의 프로젝트 경로로 변경하세요

**이것만 하면 끝!** ✨
- ✅ AI-Notifier 설치 완료
- ✅ Claude Code 설정 자동 수정
- ✅ 바로 사용 가능

## 설정 파일 수동 추가 (ProjectPath 없을 때)

ProjectPath를 지정하지 않았다면 수동으로 추가하세요:

### Claude Code 설정

`.claude/settings.json` 또는 `.claude/settings.local.json`에 추가:

```json
{
  "hooks": {
    "on-stop": "powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\\AI-Notifier\\notify.ps1 -Source Claude"
  }
}
```

## 업데이트

설치 폴더에서 다음 명령어 실행:

```powershell
.\update.ps1
```

## 수동 테스트

```powershell
# Claude Code 알림 테스트
& "C:\AI-Notifier\notify.ps1" -Source Claude

# Codex 알림 테스트
& "C:\AI-Notifier\notify.ps1" -Source Codex
```

## 기능

- ✓ 완전 자동 설치 (명령어만 입력)
- ✓ 설정 파일 자동 수정
- ✓ 간단한 제목 표시
- ✓ 자동 닫기 (9초)
- ✓ 클릭으로 닫기 가능
- ✓ 에러 발생 시 자동 폴백
- ✓ 로그 기록
- ✓ **자동 업데이트** (GitHub 연동)

## 파일 구조

```
C:\AI-Notifier\
├── install.ps1          # 자동 설치 + 설정 수정 스크립트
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
   ```powershell
   Get-Content "$env:LOCALAPPDATA\AI-Notifier\events.log" -Tail 20
   ```

2. 수동 테스트:
   ```powershell
   & "C:\AI-Notifier\notify.ps1"
   ```

3. PowerShell 실행 정책 확인:
   ```powershell
   Get-ExecutionPolicy
   ```

### 설정 파일이 수정되지 않은 경우

프로젝트 경로를 명시적으로 지정하세요:

```powershell
$url = 'https://raw.githubusercontent.com/yunjae305/AI_ALERT/main/install.ps1'
$script = Invoke-WebRequest -Uri $url -UseBasicParsing | Select-Object -ExpandProperty Content
Invoke-Expression $script -ArgumentList @('-ProjectPath', 'C:\exact\path\to\.claude')
```

## 라이선스

MIT
