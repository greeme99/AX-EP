# Multi-Agent Workspace

Planner → Executor → Evaluator 3-Agent 워크플로우를 여러 프로젝트/도메인에 재사용하기 위한 구조.

## 구조
```
workspace/
├── CLAUDE.md                    전역 코딩 규칙 (LLM 실수 방지 10조)
├── init-agents.sh               프로젝트/도메인 초기화 스크립트
├── .agent-templates/            공통 자산 (직접 편집 금지)
│   ├── planner.md               공통 Planner 로직
│   ├── executor.md              공통 Executor 로직
│   ├── evaluator.md             공통 Evaluator 로직
│   ├── project-CLAUDE.md.tpl    프로젝트 CLAUDE.md 템플릿
│   ├── agent-CLAUDE.md.tpl      Agent 스텁 템플릿
│   └── domain-context.md.tpl    도메인 정의 템플릿
└── <project>/                   스크립트로 생성됨
    ├── CLAUDE.md                프로젝트 스택 규칙 (편집 O)
    ├── agents/{planner,executor,evaluator}/CLAUDE.md
    └── domains/<domain>/
        ├── context.md           도메인 범위/제외 (편집 O)
        ├── task-plan.md         Planner 산출물
        ├── checklist.md         진행 상황
        └── context-notes.md     결정 로그
```

## 초기화
```bash
# 프로젝트만
./init-agents.sh my-app

# 프로젝트 + 첫 도메인
./init-agents.sh my-app task-mgmt

# 기존 프로젝트에 도메인 추가
./init-agents.sh my-app reporting
```

## 워크플로우
1. **초기화.** `./init-agents.sh <project> <domain>` 실행.
2. **스택 규칙 작성.** `<project>/CLAUDE.md` 편집 (Next.js/Django/FastAPI 등).
3. **도메인 정의.** `<project>/domains/<domain>/context.md`의 [포함]/[제외]/폴더 배치 채우기.
4. **Planner 세션.** Claude Desktop에서 `<project>/agents/planner/` 폴더 열기.
   - Claude가 자동으로 워크스페이스 → 프로젝트 → planner CLAUDE.md 병합.
   - 대상 도메인 확인 후 `domains/<도메인>/context.md` 로드.
   - `task-plan.md` 작성.
5. **Executor 세션.** `<project>/agents/executor/` 폴더 열기.
   - `task-plan.md` 기반 구현.
6. **Evaluator 세션.** `<project>/agents/evaluator/` 폴더 열기.
   - JSON 검수 결과 반환.

## Claude Desktop 자동 병합 원리
Claude Desktop은 현재 작업 폴더에서 상위로 CLAUDE.md를 찾아 병합. 예를 들어 `workspace/my-app/agents/planner/`에서 작업하면.
```
workspace/CLAUDE.md               ← 전역 코딩 규칙
+ workspace/my-app/CLAUDE.md      ← 프로젝트 스택 규칙
+ workspace/my-app/agents/planner/CLAUDE.md   ← Planner 지침
```
세 계층이 자동 활성.

## 능동 동작 지점
- **도메인 확인.** Agent CLAUDE.md가 세션 시작 시 사용자에게 대상 도메인을 묻도록 지시. 여러 도메인 병렬 진행 시에도 오작동 방지.
- **컨텍스트 자동 로드.** 도메인 확인 후 `domains/<도메인>/context.md`를 반드시 읽도록 강제.
- **누락 시 중단.** context.md가 없으면 작업 중단하고 초기화 요청.

## 확장 방식
- **새 도메인.** `./init-agents.sh <project> <new-domain>` → 자동 등록.
- **새 프로젝트.** `./init-agents.sh <new-project>` → 뼈대만 생성 후 도메인 추가.
- **스택 변경.** `<project>/CLAUDE.md`만 수정. Agent 지침은 무영향.
- **Agent 로직 개선.** `.agent-templates/*.md` 편집 → 모든 프로젝트에 자동 반영 (참조 방식이므로).

## 편집 금지 파일
`.agent-templates/` 하위 파일은 공통 자산. 프로젝트별 커스터마이징이 필요하면 해당 프로젝트의 `agents/<agent>/CLAUDE.md`에 오버라이드 항목 추가.
