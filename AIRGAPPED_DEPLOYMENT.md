# OpenCode 폐쇄망(Air-gapped) 환경 배포 가이드

이 문서는 인터넷이 연결되지 않은 폐쇄망 환경에서 OpenCode를 실행하기 위한 가이드입니다.

## 목차

1. [문제 원인 분석](#문제-원인-분석)
2. [필수 환경변수 설정](#필수-환경변수-설정)
3. [opencode.json 설정](#opencodejson-설정)
4. [배포 방법](#배포-방법)
5. [트러블슈팅](#트러블슈팅)

---

## 문제 원인 분석

OpenCode는 시작 시 다음 네트워크 요청을 시도합니다:

| 기능               | 요청 대상                     | 비활성화 방법                             |
| ------------------ | ----------------------------- | ----------------------------------------- |
| 모델 정보 갱신     | `https://models.dev/api.json` | `OPENCODE_DISABLE_MODELS_FETCH=true`      |
| 자동 업데이트 확인 | npm/brew/github               | `OPENCODE_DISABLE_AUTOUPDATE=true`        |
| LSP 서버 다운로드  | GitHub releases               | `OPENCODE_DISABLE_LSP_DOWNLOAD=true`      |
| 기본 플러그인 설치 | npm registry                  | `OPENCODE_DISABLE_DEFAULT_PLUGINS=true`   |
| 세션 공유          | `api.opencode.ai`             | `opencode.json`에서 `"share": "disabled"` |

**15분 지연 원인**: `models.dev` fetch가 10초 타임아웃이지만, 이후 다른 네트워크 요청들이 순차적으로 타임아웃되면서 긴 대기 시간 발생.

---

## 필수 환경변수 설정

폐쇄망에서 실행하기 전에 다음 환경변수를 설정하세요:

### Windows (PowerShell)

```powershell
$env:OPENCODE_DISABLE_MODELS_FETCH = "true"
$env:OPENCODE_DISABLE_AUTOUPDATE = "true"
$env:OPENCODE_DISABLE_LSP_DOWNLOAD = "true"
$env:OPENCODE_DISABLE_DEFAULT_PLUGINS = "true"
```

### Windows (CMD)

```cmd
set OPENCODE_DISABLE_MODELS_FETCH=true
set OPENCODE_DISABLE_AUTOUPDATE=true
set OPENCODE_DISABLE_LSP_DOWNLOAD=true
set OPENCODE_DISABLE_DEFAULT_PLUGINS=true
```

### Linux/macOS (bash)

```bash
export OPENCODE_DISABLE_MODELS_FETCH=true
export OPENCODE_DISABLE_AUTOUPDATE=true
export OPENCODE_DISABLE_LSP_DOWNLOAD=true
export OPENCODE_DISABLE_DEFAULT_PLUGINS=true
```

### 영구 설정 (권장)

Windows에서 시스템 환경변수로 설정하거나, 배치 파일을 만들어 사용:

**opencode-offline.bat**

```batch
@echo off
set OPENCODE_DISABLE_MODELS_FETCH=true
set OPENCODE_DISABLE_AUTOUPDATE=true
set OPENCODE_DISABLE_LSP_DOWNLOAD=true
set OPENCODE_DISABLE_DEFAULT_PLUGINS=true
npx opencode %*
```

---

## opencode.json 설정

프로젝트 루트 또는 `~/.config/opencode/` 디렉토리에 `opencode.json` 파일을 생성합니다:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "share": "disabled",
  "autoupdate": false,
  "model": "internal/gpt-oss",
  "provider": {
    "internal": {
      "name": "사내 LLM",
      "api": "https://your-internal-api.company.com/v1",
      "env": ["INTERNAL_API_KEY"],
      "npm": "@ai-sdk/openai-compatible",
      "models": {
        "gpt-oss": {
          "id": "gpt-oss",
          "name": "GPT-OSS (사내 모델)",
          "temperature": true,
          "reasoning": false,
          "attachment": false,
          "tool_call": true,
          "modalities": {
            "input": ["text"],
            "output": ["text"]
          },
          "limit": {
            "context": 128000,
            "output": 16000
          },
          "cost": {
            "input": 0,
            "output": 0
          },
          "release_date": "2024-01-01"
        }
      },
      "options": {
        "apiKey": "{env:INTERNAL_API_KEY}",
        "baseURL": "https://your-internal-api.company.com/v1"
      }
    }
  },
  "disabled_providers": [
    "opencode",
    "anthropic",
    "openai",
    "google",
    "amazon-bedrock",
    "azure",
    "openrouter",
    "github-copilot"
  ]
}
```

### 설정 설명

| 필드                                | 설명                                            |
| ----------------------------------- | ----------------------------------------------- |
| `share`                             | `"disabled"`로 설정하여 세션 공유 비활성화      |
| `model`                             | 기본 모델 지정 (형식: `provider/model`)         |
| `provider.internal`                 | 커스텀 프로바이더 정의                          |
| `provider.internal.api`             | 사내 LLM API 엔드포인트                         |
| `provider.internal.npm`             | `@ai-sdk/openai-compatible` (OpenAI 호환 API용) |
| `provider.internal.options.baseURL` | API 기본 URL                                    |
| `provider.internal.options.apiKey`  | API 키 (환경변수 참조 가능: `{env:VAR_NAME}`)   |
| `disabled_providers`                | 사용하지 않을 외부 프로바이더 비활성화          |

### API 키 설정

환경변수로 API 키 설정:

```powershell
$env:INTERNAL_API_KEY = "your-api-key-here"
```

또는 `opencode.json`에 직접 입력 (비권장):

```json
"options": {
  "apiKey": "your-api-key-here",
  "baseURL": "https://your-internal-api.company.com/v1"
}
```

---

## 배포 방법

### 방법 1: npm 설치 후 복사 (현재 시도한 방법)

1. **인터넷 PC에서 설치**

   ```bash
   npm install -g opencode-ai
   # 또는 특정 디렉토리에
   mkdir opencode-offline && cd opencode-offline
   npm init -y
   npm install opencode-ai
   ```

2. **폐쇄망으로 복사할 파일**
   - `node_modules/` 전체
   - `package.json`
   - `opencode.json` (설정 파일)
   - `opencode-offline.bat` (실행 스크립트)

3. **폐쇄망에서 실행**
   ```cmd
   cd opencode-offline
   opencode-offline.bat
   ```

### 방법 2: Standalone 바이너리 빌드 (권장)

이 프로젝트를 빌드하여 단일 실행 파일을 생성합니다:

1. **빌드 환경 준비** (인터넷 PC)

   ```bash
   cd packages/opencode
   bun install
   ```

2. **Windows용 바이너리 빌드**

   ```bash
   # Windows x64 전용 빌드
   bun run build --single
   ```

   또는 모든 플랫폼:

   ```bash
   bun run build
   ```

3. **빌드 결과물**

   ```
   dist/
   └── opencode-windows-x64/
       ├── bin/
       │   └── opencode.exe
       └── package.json
   ```

4. **폐쇄망으로 복사**
   - `dist/opencode-windows-x64/bin/opencode.exe`
   - `opencode.json` (설정 파일)
   - `opencode-offline.bat` (실행 스크립트)

5. **폐쇄망에서 실행**
   ```cmd
   opencode-offline.bat
   ```

### 방법 3: oh-my-opencode 포함 배포

oh-my-opencode 플러그인이 필요한 경우:

1. **인터넷 PC에서 설치**

   ```bash
   mkdir opencode-full && cd opencode-full
   npm init -y
   npm install opencode-ai oh-my-opencode
   ```

2. **opencode.json에 플러그인 추가**

   ```json
   {
     "plugin": ["oh-my-opencode"]
   }
   ```

3. **폐쇄망으로 복사**
   - 전체 `opencode-full/` 디렉토리

---

## 트러블슈팅

### 증상: 시작 시 15분 이상 대기

**원인**: 네트워크 요청 타임아웃 대기

**해결**: 환경변수가 올바르게 설정되었는지 확인

```cmd
echo %OPENCODE_DISABLE_MODELS_FETCH%
```

출력이 `true`여야 함.

### 증상: "Unable to connect" 오류

**원인**: LLM API 연결 실패

**해결 체크리스트**:

1. `opencode.json`의 `baseURL`이 올바른지 확인
2. API 키가 설정되었는지 확인
3. 사내망에서 해당 API 엔드포인트에 접근 가능한지 확인
4. `curl`로 테스트:
   ```cmd
   curl -H "Authorization: Bearer YOUR_API_KEY" https://your-internal-api.company.com/v1/models
   ```

### 증상: "No providers found" 오류

**원인**: 사용 가능한 프로바이더 없음

**해결**:

1. `opencode.json`의 `provider` 설정 확인
2. API 키 환경변수 설정 확인
3. `disabled_providers`에 커스텀 프로바이더가 포함되지 않았는지 확인

### 증상: 플러그인 로드 실패

**원인**: npm에서 플러그인 설치 시도

**해결**:

1. `OPENCODE_DISABLE_DEFAULT_PLUGINS=true` 설정 확인
2. 로컬 플러그인 사용:
   ```json
   {
     "plugin": ["file:///path/to/local/plugin.js"]
   }
   ```

### 증상: LSP 기능 동작 안함

**원인**: LSP 서버 다운로드 비활성화됨

**해결**:

1. 미리 LSP 서버를 설치하고 경로 설정
2. `opencode.json`에서 수동 설정:
   ```json
   {
     "lsp": {
       "typescript": {
         "command": ["node", "/path/to/typescript-language-server", "--stdio"],
         "extensions": [".ts", ".tsx", ".js", ".jsx"]
       }
     }
   }
   ```

### 디버그 모드 실행

문제 진단을 위해 디버그 모드로 실행:

```cmd
set OPENCODE_DISABLE_MODELS_FETCH=true
set OPENCODE_DISABLE_AUTOUPDATE=true
set OPENCODE_DISABLE_LSP_DOWNLOAD=true
set OPENCODE_DISABLE_DEFAULT_PLUGINS=true
npx opencode --print-logs --log-level DEBUG
```

로그 파일 위치: `~/.opencode/logs/`

---

## 빠른 시작 체크리스트

- [ ] 환경변수 4개 설정
  - `OPENCODE_DISABLE_MODELS_FETCH=true`
  - `OPENCODE_DISABLE_AUTOUPDATE=true`
  - `OPENCODE_DISABLE_LSP_DOWNLOAD=true`
  - `OPENCODE_DISABLE_DEFAULT_PLUGINS=true`
- [ ] `opencode.json` 생성 및 커스텀 프로바이더 설정
- [ ] API 키 환경변수 설정 (`INTERNAL_API_KEY` 등)
- [ ] `share: "disabled"` 설정
- [ ] `disabled_providers`로 외부 프로바이더 비활성화
- [ ] 실행 테스트

---

## 참고: 소스 코드 수정이 필요한 경우

완전한 오프라인 지원을 위해 소스를 수정하려면:

1. `packages/opencode/src/provider/models.ts` - `refresh()` 함수의 네트워크 호출
2. `packages/opencode/src/installation/index.ts` - `latest()` 함수의 업데이트 체크
3. `packages/opencode/src/plugin/index.ts` - `BUILTIN` 플러그인 설치
4. `packages/opencode/src/share/share.ts` - 세션 공유 기능

환경변수로 대부분 비활성화 가능하므로 소스 수정은 일반적으로 불필요합니다.
