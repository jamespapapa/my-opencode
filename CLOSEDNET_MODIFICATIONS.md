# 폐쇄망 환경 수정 사항 기록

이 문서는 폐쇄망(Air-gapped) 환경에서 OpenCode를 실행하기 위해 수정한 내용을 정리합니다.
**업스트림 업데이트 시 이 문서를 참조하여 수정 사항을 다시 적용하세요.**

---

## 수정 개요

| 파일                                     | 수정 내용                                       | 목적                    |
| ---------------------------------------- | ----------------------------------------------- | ----------------------- |
| `packages/opencode/src/flag/flag.ts`     | 새 플래그 2개 추가                              | 폐쇄망 환경변수 지원    |
| `packages/opencode/src/config/config.ts` | wellknown fetch 스킵/타임아웃, 의존성 설치 스킵 | 네트워크 차단 환경 지원 |
| `packages/opencode/src/tool/read.ts`     | 디렉토리 읽기 시도 시 명확한 에러 메시지        | UX 개선                 |

---

## 1. flag/flag.ts 수정

### 위치

`packages/opencode/src/flag/flag.ts`

### 수정 내용

`OPENCODE_DISABLE_MODELS_FETCH` 플래그 아래에 다음 2개 플래그 추가:

```typescript
// Air-gapped/closednet environment flags
export const OPENCODE_DISABLE_DEPENDENCY_INSTALL = truthy("OPENCODE_DISABLE_DEPENDENCY_INSTALL")
export const OPENCODE_DISABLE_WELLKNOWN_FETCH = truthy("OPENCODE_DISABLE_WELLKNOWN_FETCH")
```

### 용도

- `OPENCODE_DISABLE_DEPENDENCY_INSTALL`: 플러그인 디렉토리에서 `bun add`/`bun install` 스킵
- `OPENCODE_DISABLE_WELLKNOWN_FETCH`: `.well-known/opencode` 원격 설정 fetch 스킵

---

## 2. config/config.ts 수정

### 위치

`packages/opencode/src/config/config.ts`

### 수정 1: wellknown fetch 스킵 및 타임아웃

`state` 함수 내 wellknown 처리 부분 (약 68번째 줄 근처):

**수정 전:**

```typescript
for (const [key, value] of Object.entries(auth)) {
  if (value.type === "wellknown") {
    process.env[value.key] = value.token
    log.debug("fetching remote config", { url: `${key}/.well-known/opencode` })
    const response = await fetch(`${key}/.well-known/opencode`)
```

**수정 후:**

```typescript
for (const [key, value] of Object.entries(auth)) {
  if (value.type === "wellknown") {
    if (Flag.OPENCODE_DISABLE_WELLKNOWN_FETCH) {
      log.info("skipping well-known fetch (OPENCODE_DISABLE_WELLKNOWN_FETCH=true)")
      continue
    }
    process.env[value.key] = value.token
    log.debug("fetching remote config", { url: `${key}/.well-known/opencode` })
    const response = await fetch(`${key}/.well-known/opencode`, {
      signal: AbortSignal.timeout(5000),
    })
```

### 수정 2: 의존성 설치 스킵

`installDependencies` 함수 시작 부분:

**수정 전:**

```typescript
export async function installDependencies(dir: string) {
  const pkg = path.join(dir, "package.json")
```

**수정 후:**

```typescript
export async function installDependencies(dir: string) {
  if (Flag.OPENCODE_DISABLE_DEPENDENCY_INSTALL) {
    log.info("skipping dependency installation (OPENCODE_DISABLE_DEPENDENCY_INSTALL=true)")
    return
  }

  const pkg = path.join(dir, "package.json")
```

---

## 3. tool/read.ts 수정

### 위치

`packages/opencode/src/tool/read.ts`

### 수정 내용

`execute` 함수 내 파일 존재 체크 전에 디렉토리 체크 추가:

**추가 위치:** `const file = Bun.file(filepath)` 직전

```typescript
const stat = await fs.promises.stat(filepath).catch(() => null)
if (stat?.isDirectory()) {
  throw new Error(
    `Cannot read "${filepath}" because it is a DIRECTORY, not a file.\n\n` +
      `To list directory contents, use bash:\n` +
      `  bash(command="dir", description="Lists directory contents")  // Windows\n` +
      `  bash(command="ls -la", description="Lists directory contents")  // Linux/Mac`,
  )
}
```

---

## 4. 새로 추가된 파일

| 파일                      | 설명                         |
| ------------------------- | ---------------------------- |
| `AIRGAPPED_DEPLOYMENT.md` | 폐쇄망 배포 가이드 문서      |
| `opencode.airgapped.json` | 폐쇄망용 설정 파일 예시      |
| `opencode-airgapped.bat`  | Windows 폐쇄망 실행 스크립트 |

---

## 환경변수 요약

폐쇄망 환경에서 사용하는 환경변수:

| 환경변수                                   | 용도                                        |
| ------------------------------------------ | ------------------------------------------- |
| `OPENCODE_DISABLE_MODELS_FETCH=true`       | models.dev에서 모델 정보 fetch 비활성화     |
| `OPENCODE_DISABLE_AUTOUPDATE=true`         | 자동 업데이트 체크 비활성화                 |
| `OPENCODE_DISABLE_LSP_DOWNLOAD=true`       | LSP 서버 다운로드 비활성화                  |
| `OPENCODE_DISABLE_DEFAULT_PLUGINS=true`    | 기본 플러그인 npm 설치 비활성화             |
| `OPENCODE_DISABLE_DEPENDENCY_INSTALL=true` | 플러그인 의존성 설치 비활성화 (신규)        |
| `OPENCODE_DISABLE_WELLKNOWN_FETCH=true`    | .well-known 원격 설정 fetch 비활성화 (신규) |

---

## 업스트림 업데이트 체크리스트

OpenCode 업스트림을 새 버전으로 업데이트할 때:

1. [ ] `packages/opencode/src/flag/flag.ts` 확인
   - 두 개의 폐쇄망 플래그가 있는지 확인
   - 없으면 추가

2. [ ] `packages/opencode/src/config/config.ts` 확인
   - wellknown fetch 부분에 플래그 체크 및 타임아웃이 있는지 확인
   - `installDependencies` 함수에 플래그 체크가 있는지 확인
   - 없으면 추가

3. [ ] `packages/opencode/src/tool/read.ts` 확인
   - 디렉토리 체크 로직이 있는지 확인
   - 없으면 추가

4. [ ] 루트 디렉토리 파일 확인
   - `AIRGAPPED_DEPLOYMENT.md` 존재 여부
   - `opencode.airgapped.json` 존재 여부
   - `opencode-airgapped.bat` 존재 여부

---

## 참조

- 원본 수정 프로젝트: `/Users/jules/Desktop/work/opencode-sli/my-opencode/`
- 수정 날짜: 2025-01-26 (초기), 2025-02-02 (현재 프로젝트에 적용)
