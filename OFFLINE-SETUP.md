# OpenCode Offline Runtime Setup Guide (폐쇄망 설정 가이드)

이 가이드는 OpenCode를 폐쇄망(air-gapped) 환경에서 완벽하게 작동하도록 설정하는 방법을 설명합니다.

## 개요

이 포크는 OpenCode를 인터넷 연결 없이 폐쇄망에서 실행할 수 있도록 최적화되었습니다. 주요 변경사항:

- **네트워크 타임아웃 단축**: 모든 외부 API 호출에 2초 타임아웃 적용
- **자동 업데이트 비활성화 지원**: 버전 체크 타임아웃 추가
- **모델 정보 fetch 타임아웃**: models.dev API 호출 타임아웃 단축 (10초 → 2초)
- **Share 기능 타임아웃**: opncd.ai 연결 타임아웃 추가
- **Well-known config 타임아웃**: 원격 설정 fetch 타임아웃 추가

## 주요 수정 사항

### 1. 시작 시 네트워크 호출 최적화

다음 파일들이 수정되었습니다:

- `packages/opencode/src/config/config.ts`: Well-known config fetch에 2초 타임아웃 추가
- `packages/opencode/src/installation/index.ts`: 버전 체크 API에 2초 타임아웃 추가
- `packages/opencode/src/provider/models.ts`: models.dev fetch 타임아웃 단축 (10초 → 2초)
- `packages/opencode/src/share/share-next.ts`: Share API 호출에 2초 타임아웃 추가
- `packages/opencode/src/share/share.ts`: Legacy share API에 2초 타임아웃 추가
- `packages/opencode/src/cli/cmd/import.ts`: Import 명령어 fetch에 5초 타임아웃 추가

### 2. 환경 변수 기반 비활성화 지원

기존 OpenCode의 환경 변수들을 활용하여 폐쇄망 모드를 지원합니다.

## 폐쇄망 설정 방법

### Step 1: 환경 변수 설정

다음 환경 변수들을 설정하여 외부 네트워크 호출을 비활성화합니다:

```bash
# 자동 업데이트 비활성화
export OPENCODE_DISABLE_AUTOUPDATE=1

# 모델 정보 fetch 비활성화
export OPENCODE_DISABLE_MODELS_FETCH=1

# LSP 서버 자동 다운로드 비활성화 (선택사항)
export OPENCODE_DISABLE_LSP_DOWNLOAD=1
```

영구 설정을 위해 `~/.bashrc` 또는 `~/.zshrc`에 추가:

```bash
# OpenCode 폐쇄망 설정
export OPENCODE_DISABLE_AUTOUPDATE=1
export OPENCODE_DISABLE_MODELS_FETCH=1
export OPENCODE_DISABLE_LSP_DOWNLOAD=1
```

### Step 2: 설정 파일 생성

`~/.config/opencode/config.jsonc` 파일을 생성하여 내부 LLM API를 설정합니다:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",

  // 사용할 모델 설정 (provider/model 형식)
  "model": "local/gpt-oss",
  "small_model": "local/gpt-oss",

  // 커스텀 프로바이더 정의
  "provider": {
    "local": {
      "id": "local",
      "name": "Local GPT OSS",
      "env": [],
      "models": {
        "gpt-oss": {
          "id": "gpt-oss",
          "name": "GPT OSS Model",
          "release_date": "2025-01-13",
          "attachment": true,
          "reasoning": false,
          "temperature": true,
          "tool_call": true,
          "limit": {
            "context": 8000,
            "output": 2000
          },
          "cost": {
            "input": 0,
            "output": 0
          },
          "options": {
            // OpenAI 호환 API 설정
            "api": "http://your-internal-llm-server:8000/v1",
            "apiKey": "your-api-key-if-needed"
          }
        }
      }
    }
  },

  // 기본 프로바이더들 비활성화 (선택사항)
  "disabled_providers": [
    "anthropic",
    "openai",
    "google",
    "cohere",
    "mistral",
    "openrouter"
  ],

  // Share 기능 비활성화
  "share": "disabled",

  // 자동 업데이트 비활성화
  "autoupdate": false
}
```

### Step 3: OpenAI 호환 API 설정

폐쇄망 내부의 LLM API가 OpenAI 호환 형식이 아닌 경우, 커스텀 프로바이더를 구현해야 할 수 있습니다.

**OpenAI 호환 API 예시:**

```bash
# API 테스트
curl http://your-internal-llm-server:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer your-api-key" \
  -d '{
    "model": "gpt-oss",
    "messages": [{"role": "user", "content": "Hello"}],
    "stream": true
  }'
```

### Step 4: 인터넷 환경에서 준비 작업

폐쇄망으로 옮기기 전에 인터넷이 되는 환경에서 다음을 준비:

1. **OpenCode 설치 및 빌드**
   ```bash
   git clone https://github.com/jamespapapa/my-opencode.git
   cd my-opencode
   bun install
   bun run build
   ```

2. **node_modules 포함 패키징**
   ```bash
   # 프로젝트 전체를 압축 (node_modules 포함)
   tar -czf opencode-offline.tar.gz my-opencode/
   ```

3. **모델 정보 캐싱 (선택사항)**
   ```bash
   # models.dev 데이터를 수동으로 다운로드
   curl https://models.dev/api.json > ~/.cache/opencode/models.json
   ```

### Step 5: 폐쇄망으로 이전

1. 압축 파일을 폐쇄망 서버로 복사
2. 압축 해제
   ```bash
   tar -xzf opencode-offline.tar.gz
   cd my-opencode
   ```

3. 환경 변수 및 설정 파일 적용

4. 실행
   ```bash
   npx opencode
   ```

## 트러블슈팅

### 문제: 시작 시 여전히 지연이 발생함

**원인**: 일부 네트워크 호출이 여전히 타임아웃을 기다리고 있음

**해결책**:
1. 모든 환경 변수가 올바르게 설정되었는지 확인
2. DNS 설정이 빠르게 실패하도록 설정
3. `/etc/hosts`에 차단할 도메인을 `127.0.0.1`로 매핑:
   ```
   127.0.0.1 api.github.com
   127.0.0.1 formulae.brew.sh
   127.0.0.1 registry.npmjs.org
   127.0.0.1 models.dev
   127.0.0.1 opncd.ai
   127.0.0.1 api.opencode.ai
   127.0.0.1 api.dev.opencode.ai
   ```

### 문제: "Unable to connect" 오류

**원인**: LLM API 엔드포인트 설정 오류

**해결책**:
1. 설정 파일의 `options.api` 주소가 올바른지 확인
2. LLM 서버가 실행 중인지 확인
3. 네트워크 연결 테스트:
   ```bash
   curl http://your-internal-llm-server:8000/v1/models
   ```

### 문제: 모델이 인식되지 않음

**원인**: 모델 정보 fetch 실패 및 캐시 없음

**해결책**:
1. `OPENCODE_DISABLE_MODELS_FETCH=1` 설정 확인
2. 설정 파일에서 커스텀 프로바이더 정의
3. 모델 캐시 파일 수동 생성 (선택사항)

## 성능 최적화

### 시작 시간 단축

수정 후 예상 시작 시간:
- **수정 전**: 10분 이상 (타임아웃 대기)
- **수정 후**: 5-10초 (2초 타임아웃 × 여러 호출)

더 빠른 시작을 원한다면:
1. 모든 환경 변수 설정
2. `/etc/hosts`에 도메인 차단 추가
3. DNS 타임아웃 설정 단축

### 메모리 사용량

폐쇄망 모드는 share sync 등의 백그라운드 작업이 빠르게 실패하므로 메모리 사용량이 약간 감소할 수 있습니다.

## 지원되지 않는 기능

폐쇄망 환경에서는 다음 기능들이 작동하지 않습니다:

- ❌ 세션 공유 (Share)
- ❌ 자동 업데이트
- ❌ Web Search 도구
- ❌ GitHub 통합 (PR, Issue)
- ❌ 원격 Well-known 설정
- ❌ LSP 서버 자동 다운로드 (환경변수로 비활성화 시)

## 주의사항

1. **API 호환성**: 내부 LLM API가 OpenAI 호환 형식을 지원해야 합니다
2. **도구 호출**: LLM이 function calling/tool use를 지원해야 OpenCode의 모든 기능을 사용할 수 있습니다
3. **스트리밍**: 최적의 경험을 위해 스트리밍 응답을 지원하는 것이 좋습니다

## 추가 커스터마이징

### 커스텀 도구 추가 (MCP)

폐쇄망 내부 도구를 추가하려면:

```jsonc
{
  "mcp": {
    "internal-tool": {
      "type": "local",
      "command": ["bash", "/path/to/your-tool.sh"],
      "enabled": true
    }
  }
}
```

### 커스텀 프롬프트

Agent 프롬프트 커스터마이징:

```jsonc
{
  "agent": {
    "default": {
      "mode": "primary",
      "instructions": [
        "You are an AI assistant in an air-gapped environment.",
        "Do not attempt to access external resources."
      ]
    }
  }
}
```

## 문의 및 기여

이 프로젝트는 OpenCode의 폐쇄망 최적화 포크입니다.

- 원본 프로젝트: https://github.com/anomalyco/opencode
- 이 포크: https://github.com/jamespapapa/my-opencode

버그 리포트나 개선 제안은 이슈로 등록해주세요.

## 라이선스

원본 OpenCode 프로젝트의 라이선스를 따릅니다.
