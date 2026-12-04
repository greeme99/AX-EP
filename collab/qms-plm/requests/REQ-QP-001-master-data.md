# REQ-QP-001 QMS → PLM 기준정보 연계 요청

- ID: REQ-QP-001 · 작성: Claude(Main) · 일자: 2026-12-03 · 상태: CLOSED(2026-12-04, R1–R8은 DEC-QP-002로 판정, R9 완료) · 관련: DEC-QP-001·DEC-QP-002, 보드 B-02·B-04
- 2026-12-03 보정: 1절의 `/products` 표는 QMS 클라이언트 초기 가정이다. PLM 실제 계약(`/parts`·`site_id`·Revision state)에 맞춘 조회 방식은 DEC-QP-001이 정본이며, 아래 요청은 그 기준으로 읽는다.
- 근거: DEC-QMS-WEB-032(PLM 제품 마스터 연계), 경계 원칙 "외부 식별자 참조만, 외부 FK·직접 JOIN·Dual Write 금지"(G0 비준)
- 회신 요청: 각 항목에 수용/수정/거절과 일정(PLM 측, Codex)

## 1. 현재 QMS가 쓰는 PLM 기능 (구현 완료, 변경 시 사전 통보 요청)

| 용도 | PLM API | QMS가 읽는 필드 | 실패 시 QMS 동작 |
|---|---|---|---|
| 검사기준·검사 Lot·고객 불만 생성 시 제품 확인 | `GET /api/v1/products/{id}` | id, companyCode, productCode, productName, status, currentRevisionId | 404·타사·OBSOLETE → 422, 장애 → 503 |
| 리비전 소속 확인 | `GET /api/v1/revisions/{id}` | id, productId, revisionCode, status | 다른 제품 리비전 → 422 |
| 제품 선택 화면 검색 | `GET /api/v1/products?q=&size=20` | items[] | 장애 → UUID 직접 입력 |

QMS는 응답을 5분 캐시한다. 필드 이름·의미·상태 값(DRAFT/ACTIVE/INACTIVE/OBSOLETE)을 바꾸면 QMS 계약도 바꿔야 한다.

## 2. 요청 항목

| ID | 요청 | 이유(QMS 사용처) | 우선 |
|---|---|---|---|
| R1 | QMS 전용 서비스 계정 `svc-qms-plm`(client_credentials) Keycloak 시드, 토큰에 `site_ids` 클레임(회사 사업장 전체)과 project 범위(`project_ids` 전체 또는 서비스 읽기 우회) | 현재 QMS가 PLM을 부를 자격이 없다. PLM 전용 자격 재사용 금지 원칙 | 높음 |
| R2 | part 수명 상태(사용·단종) 제공 여부. 없으면 DEC-QP-001 §2-3의 리비전 기준 판정을 유지 | QMS는 모든 리비전 Obsolete를 단종으로 본다 | 중간 |
| R2b | Site에 회사 코드 추가 또는 회사→사업장 조회 API | QMS `PLM_SITE_IDS` 설정 대체 | 중간 |
| R3 | 리비전 유효기간 조회: 제품별 RELEASED 리비전과 effectiveFrom/To, "특정 일자의 유효 리비전" 조회 | 검사 Lot 생성 시 생산 시점 리비전 자동 결정, 검사기준 리비전 일치 확인 | 높음 |
| R4 | 특별특성(CC/SC/KPC) 리비전별 제공: 특성 코드·명칭·공칭값·규격 상하한·단위·분류·도면/위치 참조 | 검사기준 특성 초안 자동 생성, PFMEA·관리계획(P8) 연결. IATF 16949 8.3.3.3 | 중간 |
| R5 | 제품 이벤트: `product.status-changed`(신규), 기존 `revision.released.v1` 수신 경로(QMS 수신 URL 등록) | 캐시 무효화, 리비전 출시 시 해당 제품 검사기준 재검토 알림(ECN 영향) | 중간 |
| R6 | 제품군(productGroup) 코드 체계와 목록 API | 협력사 평가표·불량 Pareto의 제품군별 집계, 품목군별 목표 PPM | 중간 |
| R7 | EBOM 구성품 조회(제품 → 부품 제품 ID·수량, 리비전 기준) | 수입검사 대상 부품 판단, 역추적(Genealogy) 검증 | 낮음 |
| R8 | 승인 협력사 목록(AVL)의 원천 확인: PLM인지 SCM인지 | SCAR·평가표의 협력사-품목 관계 | 낮음(질의) |
| R9 | (B-03 F-01, 결함 후보) `GET /search` DB 모드는 주체의 `project_ids`가 비면 project part를 거르지 않는데 `enforce_part_scope`는 같은 part를 404로 막는다(`main.py` search_parts의 `if principal.project_ids:` 분기). 비관리자·project 범위 없음이면 `project_id IS NULL`만 반환하도록 상세 범위와 맞춰 주기 바람. OpenSearch 경로는 `enforce_part_scope`로 걸러 일치 | project part 번호·이름이 범위 밖 주체에 노출. QMS는 검색 결과에서 project part를 임시 제외(B-03) | 높음(범위 불일치) |

## 3. 통일 기준정보 체계 제안 (협의 후 DEC로 확정)

| 기준정보 | 원천(SSOT) | 식별자 | QMS 사용 | I/F |
|---|---|---|---|---|
| 제품·품목 | PLM | UUID(+ 회사 내 유일 productCode) | 검사기준·Lot·불만 참조 | REST 조회(현재), 상태 이벤트(R5) |
| 제품 리비전 | PLM | UUID(+ revisionCode) | 검사기준 리비전, Lot 생산 리비전 | REST(R3), `revision.released.v1` |
| 특별특성 | PLM | 리비전 내 특성 코드 | 검사 특성 초안·PFMEA | REST(R4) |
| EBOM | PLM | 구조 라인 | 역추적·수입검사 | REST(R7) |
| 제품군 | PLM(협의) | 코드 | 집계 축 | REST(R6) |
| 검사기준·샘플링·불량 코드·계측기 | QMS | UUID·코드 | — | PLM 소비 없음(필요 시 요청) |
| 회사·플랜트 | Platform | company_code·plant_code | 격리 키 | 토큰 클레임 |
| 협력사 | SCM | supplierCode | SCAR·평가표 | 코드 참조(마스터 연계는 별도) |
| 고객 | CRM | customerCode | 고객 불만 | 코드 참조(마스터 연계는 별도) |
| 단위(UOM) | Platform/MDM(협의) | 코드 | 수량 | 공통 코드 |

공통 규칙 제안: 식별자는 UUID, 사람용 코드는 회사 내 유일(`^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$`), 모든 응답에 `companyCode`, 상태 값은 열거형 고정, 삭제 대신 상태 전이(OBSOLETE).

## 4. 관통 테스트 제안 (Codex 주도)

1. 실 PLM(4040 → QMS와 포트 충돌 주의, QMS 4070) + 실 Keycloak에서 `svc-qms-plm` 토큰으로 QMS 검사기준 생성 → 제품 확인 통과.
2. PLM에서 제품 OBSOLETE 전환 → 5분 이내(또는 R5 이벤트 즉시) QMS 신규 Lot 422.
3. PLM 리비전 RELEASED → QMS 검사기준 리비전 확인 422/통과.
4. PLM 중지 → QMS 쓰기 503, 화면 표시 유지.
QMS 쪽 Mock 기준 검증: `apps/qms/tests/e2e/reference-e2e.mjs`(Mock PLM `mock-plm.mjs`) 5/5.
실 PLM 관통(Keycloak 대신 시험용 IdP): `collab/qms-plm/tests/b03-e2e.mjs` 7/7(2026-12-03). 1·3·4번 대응, 2번(OBSOLETE 전환 후 캐시 5분)은 R5 이벤트 결정 후 추가. 실 Keycloak은 B-02(B-PC).

## 5. Codex 회신 (2026-12-04)

| 요청 | 상태 | 내용 |
|---|---|---|
| R9 | 수용·완료 | PLM DB 검색 fallback에서 토큰 `project_ids`가 비어 있으면 PartMaster와 Document를 `project_id IS NULL`로 제한했다. 상세조회 404와 검색 결과가 일치한다. 사전 회귀시험에서 project part 누출을 재현했고, 검색 시험 5/5·API 전체 31/31 통과. `f0c3e5f`를 AX-PLM `mkharry`에 push했다. |

- B-03 관통시험은 QMS PostgreSQL과 Mock IdP가 필요해 A-PC에서 다시 기동하지 않았다. 기존 2026-12-03 결과 7/7을 유지하며 실 Keycloak은 B-PC 보류다.
- QMS의 임시 project part 검색 제외는 그대로 둔다. 서비스 토큰의 `project_ids` 범위가 구성된 뒤 QMS 측에서 제외 완화 여부를 검토할 수 있다.

## 6. Main 판정 (2026-12-04, DEC-QP-002 APPROVED)

- PLM API·스키마 확장 없음. R1 토큰 `site_ids`만·project 우회 없음(Keycloak 시드는 B-02), R2·R2b 현행 유지, R3 보류(리비전 유효일 없음), R4 정본 PLM·타입 모델은 별도 DEC-QP-003, R5 기존 `com.axplm.product.released.v1` 확정·QMS 구독은 O2 이후, R6 `classification` enum, R7 기존 BOM explosion·where-used, R8 AVL 정본 SCM. 상세는 `../decisions/DEC-QP-002-master-data-phase2.md`.
