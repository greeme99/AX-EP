---
name: vercel-nextjs-deploy
description: >
  Next.js 프로젝트를 GitHub에 커밋하고 Vercel에 배포하는 완전한 절차.
  NextAuth, 환경변수, 미들웨어, callbackUrl 등 실전 시행착오를 반영한 무결점 배포 가이드.
  사용 시점: 사용자가 "배포해줘", "GitHub에 올려줘", "Vercel 배포", "URL 만들어줘",
  "Next.js 앱을 공개하고 싶어" 같은 요청을 할 때 즉시 활성화.
---

# Vercel + Next.js 배포 스킬

## 1단계: 배포 전 체크리스트 (사전 확인)

### 1-1. 프로젝트 구조 파악
```bash
# Next.js 앱 위치 확인 (모노레포일 경우 서브디렉토리)
ls -la  # package.json 위치 확인
cat package.json | grep '"next"'  # Next.js 버전 확인
```

### 1-2. 필수 파일 존재 확인
- `next.config.js` 또는 `next.config.ts`
- `package.json` (scripts에 `build` 포함)
- **`vercel.json`** (서브디렉토리 배포 시 필수)

### 1-3. vercel.json 템플릿 (서브디렉토리 구조일 때)
```json
{
  "version": 2,
  "buildCommand": "npm run build",
  "outputDirectory": ".next",
  "installCommand": "npm install",
  "framework": "nextjs",
  "env": {
    "NEXT_PUBLIC_DEMO_MODE": "true"
  }
}
```

---

## 2단계: GitHub 커밋 & 푸시

```bash
# 현재 상태 확인
git status
git log --oneline -3

# 전체 커밋 및 푸시
git add -A
git commit -m "feat: 프로젝트 배포 준비"
git push origin main
```

> **주의**: `.env.local`, `.vercel/` 폴더는 `.gitignore`에 반드시 포함되어야 함.

---

## 3단계: Vercel CLI 연결 & 배포

### 3-1. Vercel CLI 로그인 (최초 1회)
```bash
npx vercel whoami  # 이미 로그인 여부 확인
# 미로그인이면:
npx vercel login   # 브라우저에서 승인
```

### 3-2. 프로젝트 연결 (Next.js 앱이 있는 디렉토리에서 실행)
```bash
cd <next.js-앱-디렉토리>  # 예: cd mes-portal
npx vercel link --scope <팀명> --project <프로젝트명> --yes
```

### 3-3. 환경변수 설정 (CRITICAL)
```bash
# NEXTAUTH_URL: 실제 production 도메인 (배포별 URL 아님!)
printf "https://<project-name>.vercel.app" | npx vercel env add NEXTAUTH_URL production --yes

# NEXTAUTH_SECRET
printf "your-secret-key-32chars-minimum" | npx vercel env add NEXTAUTH_SECRET production --yes

# DEMO_MODE (백엔드 없이 동작 시)
printf "true" | npx vercel env add NEXT_PUBLIC_DEMO_MODE production --yes
```

> **핵심 주의사항**:
> - `NEXTAUTH_URL`은 고정 production URL (`https://프로젝트명.vercel.app`)을 사용
> - 배포별 URL (`https://xxx-greenmk.vercel.app`)은 절대 사용 금지 (쿠키 도메인 불일치)
> - 이미 존재하는 변수는 먼저 `npx vercel env rm <NAME> production --yes`로 삭제 후 재설정

### 3-4. 기존 변수 확인
```bash
npx vercel env ls --scope <팀명>
```

---

## 4단계: Next.js + NextAuth 필수 설정

### 4-1. auth.ts — NEXTAUTH_URL 자동 fallback
```typescript
// NEXTAUTH_URL 자동 설정 (Vercel env var가 없을 때 대비)
if (!process.env.NEXTAUTH_URL) {
  if (process.env.VERCEL_ENV === 'production') {
    process.env.NEXTAUTH_URL = 'https://<project-name>.vercel.app'
  } else if (process.env.VERCEL_URL) {
    process.env.NEXTAUTH_URL = `https://${process.env.VERCEL_URL}`
  } else {
    process.env.NEXTAUTH_URL = 'http://localhost:3000'
  }
}
```

### 4-2. middleware.ts — Demo Mode 우회 (CRITICAL)
> `withAuth()`는 Edge Runtime에서 NextAuth 쿠키 검증이 실패할 수 있음.
> 대신 `getToken()` 또는 Demo Mode 우회를 사용할 것.

```typescript
import { NextResponse } from 'next/server'
import type { NextRequest } from 'next/server'
import { getToken } from 'next-auth/jwt'

const IS_DEMO = process.env.NEXT_PUBLIC_DEMO_MODE === 'true'

export async function middleware(req: NextRequest) {
  const { pathname } = req.nextUrl

  // 공개 경로는 항상 통과
  const isPublic =
    pathname.startsWith('/login') ||
    pathname.startsWith('/_next') ||
    pathname.startsWith('/api/auth') ||
    pathname.startsWith('/favicon')

  if (isPublic) return NextResponse.next()

  // Demo Mode: 인증 우회 (withAuth 대신 사용)
  if (IS_DEMO) return NextResponse.next()

  // Real Mode: JWT 토큰 검증
  const token = await getToken({
    req,
    secret: process.env.NEXTAUTH_SECRET,
  })

  if (!token) {
    const loginUrl = new URL('/login', req.url)
    loginUrl.searchParams.set('callbackUrl', req.url)
    return NextResponse.redirect(loginUrl)
  }

  return NextResponse.next()
}

export const config = {
  matcher: ['/((?!_next/static|_next/image|favicon\\.ico).*)'],
}
```

### 4-3. login/page.tsx — callbackUrl 절대경로 버그 수정
> `withAuth` 미들웨어가 callbackUrl을 절대 URL로 전달하면
> `router.push(절대URL)` 실패 → 404 발생. 반드시 상대 경로로 변환할 것.

```typescript
// 절대 URL(https://...)을 상대 경로로 변환하여 router.push 실패 방지
const rawCallback = params.get('callbackUrl') ?? '/'
const callbackUrl = (() => {
  try {
    const url = new URL(rawCallback)
    return url.pathname + url.search + url.hash || '/'
  } catch {
    return rawCallback.startsWith('/') ? rawCallback : '/'
  }
})()
```

### 4-4. NextAuth route.ts — Node.js Runtime 강제
```typescript
export const runtime = 'nodejs'  // Edge Runtime 실패 방지
const handler = NextAuth(authOptions)
export { handler as GET, handler as POST }
```

---

## 5단계: 배포 실행 및 URL 확인

### 5-1. GitHub Push로 자동 배포 트리거
```bash
git add -A && git commit -m "fix: 배포 설정 완료" && git push origin main
# → Vercel이 GitHub 연동으로 자동 재배포 시작 (약 60~120초)
```

### 5-2. 배포 상태 확인
```bash
npx vercel ls --scope <팀명>                          # 배포 목록
npx vercel logs --scope <팀명> https://<url>          # 런타임 로그
```

### 5-3. Production URL 구조
| URL 타입 | 예시 | 사용 여부 |
|----------|------|----------|
| **Primary** | `https://프로젝트.vercel.app` | ✅ 사용 |
| Branch URL | `https://프로젝트-git-main-팀.vercel.app` | ⚠️ 쿠키 문제 위험 |
| Deployment | `https://프로젝트-xxx-팀.vercel.app` | ❌ 임시 URL |

---

## 6단계: 에러 진단 패턴

```bash
# 정상 로그 패턴
GET /        → 200
GET /login   → 200
GET /api/auth/session → 200

# 비정상 패턴 및 원인
GET /  → 307 반복   : middleware.ts 세션 검증 실패 (withAuth 제거)
/api/auth/* → 404   : NEXTAUTH_URL 불일치 또는 route.ts runtime 설정 오류
로그인 후 404        : callbackUrl 절대경로 → 상대경로 변환 누락
Configuration 에러   : NEXTAUTH_URL 또는 NEXTAUTH_SECRET 미설정
```

---

## 빠른 실행 체크리스트

```
[ ] vercel.json 존재 (서브디렉토리 배포 시)
[ ] middleware.ts: withAuth 제거, getToken + Demo Mode 우회
[ ] auth.ts: NEXTAUTH_URL fallback 로직
[ ] login/page.tsx: callbackUrl 상대경로 변환
[ ] route.ts: export const runtime = 'nodejs'
[ ] .gitignore: .env.local, .vercel/ 포함
[ ] Vercel env: NEXTAUTH_URL(고정 prod URL), NEXTAUTH_SECRET, NEXT_PUBLIC_DEMO_MODE
[ ] git add -A && commit && push
[ ] vercel ls로 배포 상태 확인
```
