# AX-EP 통합·표준 기준정보 정의서 v1.5

| 항목 | 내용 |
|---|---|
| 문서 | `docs/orchestrator/MASTER_DATA_STANDARD.md` |
| 상태 | v1.5 (2026-12-14). 전사 100% PostgreSQL 단일화 완료(PASS 59 / FAIL 0), `ADR-026`/`027` 반영(EIS Next.js 전환, WMS Rust 독립 전환, EHS 신규 온보딩 등록) |
| 정본 근거 | ADR-025 · `Project_document/32_전사_기준정보_동기화_확장설계서_v1.md` (EDP-MDM-032), ADR-007(MDM SSOT), ADR-016(DB 직접 JOIN 금지), ADR-023(PLM→MDM 위임), STD-ARC-11(company_code=AX) |
| 1단계 범위 | ERP(:4020, Proto :8000) · CRM(:4060) · PLM(:4040) · MES(:4000) · QMS(:4070) · SCM(:4090) · FP/PP-MRP(:3006), 보조로 WMS(:4030) |
| 2단계 범위 | AX-Portal · IMP · AMP · HRP · EIS · PM · R&D (§9) |

본 문서는 32번 설계서를 대체하지 않는다. 32번은 동기화 **방식**의 정본이고, 본 문서는 그 위에서 **무엇을 어떤 키·코드값으로 맞추는지**(표준값)와 **모듈별 실측 매핑·준수 현황**을 정의한다.

---

## 1. 원칙

1. **단일 쓰기(SSOT).** 기준정보는 소유 모듈의 API로만 생성·변경한다. 소비 모듈은 읽기 전용 Projection을 둔다. DB 직접 JOIN, 외부 FK, Dual Write는 금지한다(ADR-016).
2. **이중 키.** 소비 모듈은 비즈니스 코드(`itemCode` 등)와 MDM UUID(`mdmItemId` 등)를 **함께** 저장한다. 로컬 PK(Int/cuid/uuid)는 자유이지만 외부 연계에 쓰지 않는다.
3. **계약으로만 연결.** CloudEvents(`@ax/event-schema`)와 내부 수신 엔드포인트(`/internal/events/*`, `X-Internal-Event-Secret`)를 쓴다. 이벤트 추가는 minor, 필드 삭제·의미 변경은 breaking으로 보고 승인 후에만 반영한다.
4. **소비자 4대 불변식.** 멱등(eventId), 이중 키 Upsert, 단조 버전 가드(`NOOP_STALE`), Pull 부트스트랩(`GET /api/v1/mdm/snapshot`). 출처는 32번 §3.2.
5. **증거로 판정.** 준수 여부는 `scripts/verify-master-sync.sh` 대사 결과로만 판정한다.

## 2. 기준정보 영역별 SSOT

| # | 영역 | SSOT(쓰기) | 표준 조인 키 | 이벤트 | 1단계 소비자 |
|---|---|---|---|---|---|
| 1 | 품목 | PLM(설계 원천) → MDM 위임 → **MDM 단일 발행** | `mdmItemId`(uuid v7) + `itemCode` | `com.ax.mdm.item.{created,updated,deactivated}.v1` | ERP·ERP-Proto·CRM·MES·QMS·SCM·FP·WMS |
| 2 | EBOM | **MDM** (PLM 위임은 Phase 2) | `mdmBomId` + `parentItemCode` + `version` | `com.ax.mdm.bom.released.v1` | MES·FP·ERP-Proto |
| 3 | 거래처 | **MDM**(공통) → ERP(신용·결제) | `mdmPartnerId` + `partnerCode`. 고객 ID는 MDM=ERP=CRM 동일 UUID | `com.ax.mdm.partner.{created,updated}.v1`, `com.ax.erp.customer.updated.v1` | ERP·ERP-Proto·CRM·FP·QMS |
| 4 | 회사·사업장 | **MDM** `mdm.companies`·`mdm.plants` (결정 1) | `companyCode` + `plantCode` | `com.ax.mdm.org.updated.v1` (`PUT /api/v1/org/companies/:code[/plants/:plantCode]`) | FP(`Site`). 나머지는 snapshot Pull·JWT `company_code` |
| 5 | 단위·공통코드 | **MDM** `mdm.uoms`·`mdm.code_values` | `uomCode`, (`codeType`,`code`) | 이벤트 없음. `GET /api/v1/mdm/snapshot`의 `uoms`·`codeValues`로 Pull (구독자 생기면 이벤트 추가) | 전 모듈 |
| 6 | 창고·로케이션 | **WMS** | `companyCode` + `warehouseCode` | `com.ax.wms.warehouse.synced.v1` | ERP·ERP-Proto·FP |
| 7 | 공정·설비 | **MES** | `workCenterCode`, `machineCode` | `com.ax.mes.resource.synced.v1` | FP(QMS는 2단계) |
| 8 | 인사·조직(부서) | **HRP** → AMP/Keycloak | `empNo`, `deptCode`, `keycloakUserId` | `com.ax.hrp.{employee,department}.synced.v1` | MES(작업자). 나머지는 2단계 |

## 3. 표준 코드값

| 항목 | 표준값 | 비고 |
|---|---|---|
| `companyCode` | **`AX`** 단일 | STD-ARC-11. JWT `company_code` 클레임과 일치해야 한다. 컬럼은 `varchar(10)` 이상 |
| `plantCode` | **`P01`** | 다사업장은 결정 1 이후 org 마스터에서 채번 |
| UoM | `EA, SET, KG, G, M, MM, L, ML, HR, MIN` | `mdm.uoms`가 정본. 소비 모듈은 문자열로 보관하되 이 집합 밖 값을 쓰지 않는다 |
| 품목유형 | `PRODUCT, SEMI_PRODUCT, RAW_MATERIAL, COMPONENT, CONSUMABLE` | 3분류 모듈(FP·ERP-Proto)의 매핑 고정: `PRODUCT→FG`, `SEMI_PRODUCT→SF`, 그 외 `→RM` |
| 상태 | `DRAFT, ACTIVE, INACTIVE, OBSOLETE` | 소비 모듈의 boolean `isActive` = (status = `ACTIVE`) |
| 거래처 역할 | `CUSTOMER, VENDOR` (FP는 `BOTH` 허용) | |
| 품목코드 채번 | `{TYPE:2}-{SEQ:6}` (MDM `code_rules`) | Golden Master는 `PRD/SEMI/RM-E2E-NNN` 예외 |
| 거래처코드 채번 | `PT-{SEQ:5}` | Golden Master는 `CUST/VEND-E2E-NNN` 예외 |
| 코드 길이 | 품목·거래처 코드는 최대 50자 | 수신 컬럼이 이보다 짧으면 안 된다 |

## 4. 모듈별 매핑과 준수 현황 (2026-12-13 실측)

| 모듈 | 실행 위치 / DB | 품목 Projection | 거래처 | BOM | 회사코드 | 판정 |
|---|---|---|---|---|---|---|
| MDM | `AX-Platform/platform/apps/mdm` / `axedp.mdm` | 원장 `items`(uuid, item_code) | 원장 `partners`+`partner_roles` | 원장 `boms`/`bom_lines` | AX | 준수 |
| ERP | `apps/erp` / `axedp.erp` | `item_references(item_id=MDM id)` | `customers(id=MDM partner id)` | — | AX | 준수 |
| ERP-Proto | `AX-ERP/prototype` / PG `erp_proto` | `material.code` + `mdm_entity_map` | `customer`/`vendor`(code 포함) + map | `bom` | 자체 `KR01` 등 | PG 전환 완료 (자체 org 코드는 Phase 3 수렴) |
| CRM | `AX-CRM/services/ax-crm`(Rust) / `axedp.crm` | `item_projections(item_id)` | `account_projections(erp_customer_id=MDM id)` | — | AX (정리 완료) | 준수 |
| PLM | `apps/plm` / `axedp.plm` | 원천 `products` → MDM 위임 | — | `product_structures` | AX (정리 완료) | **미준수**: 위임 실패(릴레이 토큰 401) |
| MES | `AX-MES/api` / `mes_db` | `Item(itemCode, mdmItemId)` ← 이번에 추가 | — | `Bom`/`BomLine` | 컬럼 없음 | 준수(품목·BOM) |
| QMS | `apps/qms` / `axedp.qms` | `item_references(item_id)` | `partner_references(partner_id)` ← 추가 | — | AX (정리 완료) | 준수 |
| SCM | `AX-SCM/apps/api` / PG `axedp.scm` | `scm.item_references` | `scm.partner_references` | — | AX | 준수 (PG 전환 완료) |
| FP | `AX-FPnMRP` / `axedp.ppmrp` | `Item(code, mdmItemId)` | `Partner(code, mdmPartnerId)` ← 추가 | `BomLine`(버전 없음) | `Site` ← org 이벤트 | 준수 |
| WMS | `AX-WMS/`(Rust 6-Crate 전환 중, 현행 `apps/wms`) / `axedp.wms` | `item_references` (item_code 비유일) | — | — | AX | 준수 (`ADR-027` 무수정 승계) |

## 5. 연계 계약 (1단계)

- 발행·라우팅: MDM Outbox → `mdm.outbox_deliveries` 대상별 배달 → `MDM_RELAY_MAP`(`start-wsl-all.sh`). 품목은 8개 대상(wms·erp·erp-proto·mes·fpnmrp·scm·qms·crm), 거래처는 4개(erp·crm·erp-proto·fpnmrp), BOM은 3개(mes·fpnmrp·erp-proto)로 보낸다.
- 수신 엔드포인트: `POST /api/v1/internal/events/mdm-{item-upserted,item-deactivated,partner-upserted,bom-released}`. MES와 FP는 `/api/internal/...`를 쓴다.
- 부트스트랩: `GET /api/v1/mdm/snapshot?companyCode=AX&since=` (인증 필요)
- Golden Master: `AX-Platform/platform/infra/seeds/e2e-golden-master/` (v1.1, AX/P01, 품목 3·BOM 1·거래처 2·창고 2·작업장 2·사원 4)

## 6. 검증 기준

`scripts/verify-master-sync.sh`의 항목은 다음과 같다. 이번에 [3b] 섹션을 추가했다.

1. Outbox 미배달 0건
2. 품목 3종이 MDM·WMS·ERP·QMS·CRM·SCM·ERP-Proto·FP에 존재
3. 고객 ID가 MDM=ERP=CRM으로 통일
4. **[3b]** MES 품목·`mdmItemId`·BOM, FP 거래처·BOM 전개, MDM 공급사 역할, PLM→MDM 위임, 회사코드 AX 준수
5. 창고·공정자원 동기화, Redis Streams

## 7. 발견 불일치와 조치

| # | 불일치 | 조치 | 상태 |
|---|---|---|---|
| G1 | SCM 품목 캐시가 인메모리라 재기동하면 유실됨 (대사 FAIL) | 파일 영속 캐시 + 재기동 테스트 | **해결** (AX-SCM 브랜치) |
| G2 | MES가 MDM UUID를 저장하지 않음 | `Item.mdmItemId` 컬럼, DDL 003, consumer 저장 | **해결** (AX-MES 브랜치) |
| G3 | PLM·QMS 이벤트 수신 시 회사코드 기본값 `"1000"` | 기본값 `"AX"` | **해결** (AX-Platform 브랜치) |
| G4 | 개발 DB의 PLM·QMS·CRM 9개 테이블 56행이 회사코드 1000/C200 | 일괄 UPDATE. `scripts/ops/20261213_company_code_ax.sql`, 롤백 `..._rollback.sql`, 백업 `ops_backup.cc20261213`. 감사로그(`*.audit_logs`)는 불변 이력이라 제외 | **해결** |
| G5 | PLM→MDM 위임 0건. `svc-plm-relay` 토큰 발급 401 | 사용자 secret 갱신 → PLM 재기동 → 미전달 29건 재전송(`ops_backup.plm_outbox_redrive_20261213`) → MDM PLM 원천 품목 24건 | **해결** |
| G6 | 회사·사업장 마스터에 SSOT 없음. ERP-Proto는 KR01/KR11 사용 | MDM `companies`·`plants`(DDL 005) + `org.updated` 이벤트 + snapshot 확장. ERP-Proto 자체 org 코드는 Phase 3 수렴 | **해결** (ERP-Proto 제외) |
| G7 | QMS 거래처 참조 없음, FP `Partner`에 MDM id 없음 | `qms.partner_references`(DDL 003) + 소비자, `Partner.mdmPartnerId`(DDL 002) | **해결** |
| G8 | FP Rust(`services/ax-fpnmrp`, `fpnmrp` 스키마)와 Next(`ppmrp`) 마스터 이원화 | 수렴 대상 지정 필요 | Phase 3 |
| G9 | CRM 스키마 소유자 이원화(Rust 운영, `apps/crm` 미기동) | `apps/crm` 폐기 또는 동결 표기 | Phase 3 |
| G10 | 불량코드·검사특성 코드 마스터 부재(MES·QMS 자유문자열) | QMS `defect_catalog_items`·`characteristic_catalog_items` SSOT + `quality-codes` API + Outbox Fan-Out → MES Projection 구축 | **해결** (3단계) |

## 8. 사용자 결정 사항

1. **회사·사업장·공통코드 SSOT = MDM** (2026-12-13 승인). 32번 §2 #4의 "ERP/AMP 소유"를 대체한다. 이벤트는 추가만 했다(`@ax/event-schema` 0.11.0, 비파괴).
2. **개발 DB 회사코드 AX 일괄 정리** (2026-12-13 승인, 실행 완료). 운영 DB에는 적용하지 않았다.

## 9. 2단계 (나머지 모듈) — 실측과 조치

| 모듈 | 실측 (2026-12-13) | 조치 | 상태 |
|---|---|---|---|
| AX-HRP (:4130, `AX-Platform/services/ax-hrp`) | `hrp` 스키마 미적용으로 DB 기능 503. `publish-sync`는 `companyCode`만 담은 빈 이벤트 1건을 Archive에만 보냄 | 스키마 적용 + DDL 003(`company_code`=AX, 부서 `updated_at`). `publish-sync`를 사원·부서 **행 단위** `employee/department.synced.v1` 발행으로 교체(`version`=updated_at ms). `HRP_RELAY_MAP`으로 AMP·MES Fan-Out, Archive 독립 적재. 부서 Upsert `PUT /departments/:code`, 사원 등록 시 `empNo` 지정 허용 | 완료 (대사 PASS) |
| AX-AMP (:4120, `services/ax-amp`) | 스키마 미적용. `sync-hr`이 HRP 소스 이벤트를 대신 만들어 MES로 재발행(소유권 위반) | 스키마 적용 + DDL 003(`hr_user_sync` 표준 컬럼·`hr_dept_sync`·`processed_events`). Inbox `POST /api/v1/internal/events/hrp-{employee,department}-synced`(멱등·버전 가드·내부 시크릿). `sync-hr`은 Pull 대사만, 대리 재발행 제거 | 완료 (대사 PASS) |
| AX-IMP (:4110) | 기준정보 없음(SSO 정책·인터페이스 카탈로그). 스키마 미적용 | 스키마 적용. 기준정보 연계 대상 아님 | 완료 |
| AX-Portal (:3010) | 작업 기본값 `P100`/`P200`/`P300`, 회사 `2000`, 대체값 `1000` | 기본값·프리셋을 `AX`/`P01`, 창고 `WH-FG-01`/`WH-RM-01`, 라인 `WC-ASSY-01`/`WC-SMT-01`로 표준화 | 완료 |
| AX-R&D (:4080, DB `axplatform`) | `company_code` 기본값 `DY`, MDM 품목·거래처 미연계 | 기본값 AX + 마이그레이션 + `mdm_item_references`/`mdm_partner_references` DDL 및 MDM 이벤트 멱등 수신(`MdmSyncModule`) | 완료 (대사 PASS) |
| MES | HRP 사원 수신 + QMS 불량·검사특성 코드 미연계 | HRP 직접 Fan-Out + QMS G10 불량·검사특성 코드 Projection 수신(`mes_defect_code_refs`, `mes_characteristic_code_refs`) | 완료 (대사 PASS) |
| AX-EIS (:4100/:3008, `axedp.eis`) | 백엔드 미기동. 자체 차원 `ALL/ELEC/CONS`, `P1/P2` | `axedp.eis` 스키마 + `dim_*` 표준 확장 + `EisMdmSyncModule` + `AX-EIS/eis-web`(Next.js 16 standalone `:3008`, `ADR-026`) 실연동 | 완료 (대사 PASS) |
| AX-PM (:3005, PG `axedp.pm`) | SQLite 세션 데모, 조직 컬럼·기준정보 연계 없음 | PG `axedp.pm` 전환(18개 테이블) + `projects` 표준 컬럼 + `pm.pm_item_references`/`pm.pm_hr_references` + MDM/HRP 이벤트 수신 | 완료 (대사 PASS) |
| AX-EHS (:4150/:3014, PG `axedp.ehs`) | 신규 모듈 (`REQ-EHS-01`, `ADR-027`) | MDM(조직·품목·거래처), MES(공정·설비), HRP(부서·사원) 읽기 전용 Projection 소비자(`ehs-master-sync` Crate) + EHS 자체 SoR 구축 착수 | 착수 (온보딩) |

2·3단계 대사 항목은 `scripts/verify-master-sync.sh`의 `[2단계]`·`[3단계]` 섹션이다. 중형 E2E 통합 샘플 마스터 데이터 정본은 `AX-Platform/platform/infra/seeds/e2e-golden-master/e2e-sample-master.json`이며, `SEED_FILE=.../e2e-sample-master.json bash .../seed-golden-master.sh`로 멱등 적재한다.
