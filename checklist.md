# Hand-off & Migration Checklist

## macOS 측 핸드오프 패키징 (2026-08-06 완료)
- [x] Claude Global/Project 지침 및 하네스 설정 조사 및 수집
- [x] Codex Global/Project 지침 및 하네스 설정 조사 및 수집
- [x] 개발 컨텍스트 및 E2E 모듈 상태 문서 (`HANDOFF_CONTEXT.md`) 작성
- [x] 세션 핸드오프 정보 (`SESSION_HANDOFF.md`) 작성
- [x] 타 PC 복원용 자동화 스크립트 (`restore_env.sh`) 생성
- [x] 전역/프로젝트 지침 및 하네스 모음 백업 압축 (`AX-EP_Handoff.zip`) 생성
- [x] `.gitignore` 점검 및 Git remote `https://github.com/greeme99/AX-EP` 연동
- [x] Git commit & push 수행

## Windows 이관 및 개발 재개 (2026-08-21 완료)
- [x] Git 설정 정규화 (`core.fileMode=false`, `core.longpaths=true`, `core.autocrlf=false`) — 루트 + 모듈 하위 저장소 12개
- [x] `.gitattributes` 추가 — 기본 LF, `*.ps1`/`*.cmd`/`*.bat`만 CRLF
- [x] macOS 네이티브 의존성 제거 및 재설치 (5개 워크스페이스, `darwin-arm64` → `win32-x64`)
- [x] AX-PP_MRP Prisma Client 재생성 (`npx prisma generate`)
- [x] AX-ERP Python venv 재생성 (Windows Python 3.12) — 구버전은 `.venv.macos-bak`로 보존
- [x] Windows 런처 작성 (`start-all-servers.ps1` / `stop-all-servers.ps1`) — 경로 하드코딩 제거
- [x] 10개 서비스 전체 구동 검증 — 모두 HTTP 200
- [x] `HANDOFF_CONTEXT.md` 5장 · `README.md` Windows 절차 반영

## 미해결 (별도 과제)
- [ ] 서브모듈 gitlink 정리 — 11개 모듈이 gitlink로 커밋됐으나 `.gitmodules`가 없어 신규 clone 시 빈 디렉터리가 된다.
      6개 모듈은 remote가 없고, `AX-R&D`는 remote가 `AX-ERP.git`로 잘못 지정돼 있다.

## Step 1 — Windows E2E 기준선 잠금 (2026-11-25)
- [x] Docker 인프라 기동 — `ax-postgres`(`15432`, healthy), `ax-keycloak`(`8081`, RBAC + `seed-plm-actors.sh` 41/41 OK), `ax-gateway`(`8080`, 무토큰 401 차단 확인)
- [x] 플랫폼 백엔드 7종 Prisma Client 생성·스키마 반영 및 `/health/ready` 정상화 (`MDM 4010`, `ERP 4020`, `WMS 4030`, `PLM 4040`, `Archive 4050`, `CRM 4060`, `QMS 4070`)
- [x] `Event Archive(:4050)` A-2(멱등 `stored=1/duplicated=1`) · A-5(미등록 타입 수용) 스모크 PASS
- [x] `erp.code_rules` 채번 규칙 4종 시드 및 **C1 Order-to-Cash (`ERP 4020 ↔ WMS 4030`) Outbox HTTP 릴레이 왕복 E2E PASS** (`SO → ShipmentInstruction → OutboundOrder → Allocate/Pick/GoodsIssue → ERP issued_qty=10.000`)
- [x] `MES Web(:3000)` stale `.next` 캐시 오류 해소 (HTTP 200 확인) 및 `AX-R&D(:3007/:4080)` DB·Prisma·OIDC JWKS 정상화
- [x] `AX-MES/api(:4000)` Windows 의존성 설치·빌드·기동 및 **C3 Design-to-Release (`PLM 4040 → MES 4000`) 무우회 3인 직무분리 + SoD 403 차단 + MES 자동 반영 PASS** + `ax-gateway(:8080)` 경유 검증 완료
- [x] **최우선 A 관통 배선 완료 (2026-11-25)** — Keycloak 서비스계정 2종(`svc-plm-relay`, `svc-event-archive`) 시드 및 `.env.dev` 반영, `mdm.uoms`·`mdm.code_rules` 시드 후 **PLM → MES + MDM 위임(`source_system=PLM`) + Event Archive(`archived=t`) 3-Target 동시 관통 PASS** 및 **MES(`4000`) → PP/MRP(`3006`) + Event Archive 생산실적 롤업 PASS**
- [x] `AX-EIS Web(:3008)` 포털(`all-in-one-portal`) 카드·하단 관리/연계 모듈 추가 및 `AX-Platform_Start/Stop.bat` 반영 완료
- [x] **최우선 B 상류 계획~생산 스파인 완성 (2026-11-25)** — `SCM(4090)` `POST /api/v1/sop/approve` → `com.ax.scm.sop.approved.v1` → `PP/MRP(3006)` `PlanEntry(AUTO)` + `InboxEvent` → `com.ax.ppmrp.mps.updated.v1` → `MES(4000)` `WorkOrder(WO-MPS-85006942, 50EA, PLANNED)` + `MesInboxEvent` 원스톱 E2E PASS
- [x] **후속 C 품질·영업·경영관제 연계 완료 (2026-11-25)** —
  - C6(`MES 4000 → PP/MRP 3006 + QMS 4070` 동시 Fan-Out): `qms.processed_events` + `qms.audit_logs(IN_PROCESS_INSPECTION_NCR_TRIGGERED, defectQty=3)` PASS
  - C5(`ERP 4020 → CRM 4060`): `SO-00000002` 확정 → `crm.processed_events` + `crm.timeline_entries("수주 확정: SO-00000002")` PASS
  - `AX-EIS Backend(:4100)` `eis_db` 구축·시드·빌드·기동 완료
- [x] **RDM(R&D Hub) → PLM · Event Archive 연계 완료 (2026-11-25)** — `AX-R&D(:4080)` 문서 승인 시 `com.ax.rdm.design.approved.v1` 발행 → `PLM(:4040)` `plm.products(RDM-10012D7B, DRAFT)` + `plm.processed_events` 자동 등록 및 `archive.event_log` 보관 PASS, 연계 구성도(`svg`/`png`) 반영 완료
- [x] **AX-ERP Phase 1 (FI/CO 재무·원가 + 인쇄양식) 이식 완료 (2026-11-25)** — `finance_ext.py` 7개 API(`gl-accounts`, `ar-ap`, `ar/collect`, `ap/pay`, `statements`, `mfg-cost`, `closing`) + `PrintableDocument.tsx` + `FinancePage.tsx` 5개 탭(`FI-001/002/003/007/008`, `CO-001`) 구현, `tsc -b && vite build` 및 5개 API `HTTP 200` 검증 PASS
