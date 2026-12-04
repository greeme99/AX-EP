# DEC-QP-002 QMS↔PLM 기준정보 2단계(REQ-QP-001 R1–R8 판정)

- ID: DEC-QP-002 · 작성: Claude(Main) · 일자: 2026-12-04 · 상태: APPROVED(사용자 2026-12-04)
- 관련: REQ-QP-001 R1–R8, DEC-QP-001, 보드 B-02·B-04, `master-data/catalog.md`
- 계기: Codex 협업 요청(2026-12-04): "Main 결정 전 PLM API·스키마를 확장하지 않는다."
- 원칙(DEC-QP-001 유지): 소비자(QMS)가 PLM의 기존 계약에 맞춘다. PLM 변경은 PLM에 의미가 없는 것만 요청한다. 정본은 하나, 외부 FK·JOIN·Dual Write 금지. 보안 범위 우회는 두지 않는다.

## 1. 근거: PLM 현재 계약(`AX-PLM/docs/contracts/openapi.json` 0.1.0, 소스 확인 2026-12-04)

- PartRead: id·part_number·name·classification(MECHANICAL·ELECTRONIC·PCB·PACKAGING·ASSEMBLY·OTHER)·site_id·project_id. part 자체 상태는 없다.
- RevisionRead: state(InWork·Review·Released·Superseded·Obsolete), `attributes`(타입 없는 JSON). 리비전 유효일은 없다(유효일은 BomLine의 effective_from/to에만 있다).
- BOM: `/revisions/{id}/bom/explosion`·`/bom/where-used`·`/bom-lines`가 이미 있다.
- 이벤트: Outbox → NATS `com.axplm.product.released.v1`(ECO 릴리스 단위, data: eco_id·eco_number·revision_ids·baseline_ids). `revision.released`·part 상태 이벤트는 없다.
- 협력사·AVL 모델은 없다.

## 2. 판정

| 요청 | 판정 | 결정 | PLM 변경 |
|---|---|---|---|
| R1 서비스 토큰 범위 | 수정 수용 | `svc-qms-plm`(client_credentials) 토큰에 `site_ids` = QMS 대상 회사들의 사업장 전체(Keycloak 하드코딩 클레임 매퍼). `project_ids`는 비운다 → QMS는 project 미소속 part만 참조(R9 수정과 일치). 서비스 계정용 project 범위 우회는 두지 않는다. project part 참조가 필요해지면 해당 project를 `project_ids`에 명시 부여하는 방식으로만 연다. QMS 검색의 project part 제외는 유지 | 코드 없음. Keycloak 시드만(B-02, B-PC·H-01) |
| R2 단종 기준 | 현행 유지 | DEC-QP-001 §2-3 리비전 기준 판정 유지(리비전이 있고 모두 Obsolete면 단종). part 수명 상태 필드는 추가하지 않는다(정본 의미가 리비전 상태와 중복) | 없음 |
| R2b 회사↔사업장 | 현행 유지 | 회사 정본은 Platform. PLM Site에 회사 코드를 넣지 않는다(이중 소유 방지). QMS `PLM_SITE_IDS` 설정 유지. 장기적으로 Platform 조직 마스터가 회사→사업장 대응을 제공(운영 전환 O2에서 환경변수 표로 관리) | 없음 |
| R3 유효일 기준 리비전 | 보류 | PLM 리비전에 유효일이 없으므로 "특정 일자의 유효 리비전" 조회를 요청하지 않는다. QMS는 Lot·검사기준에 사용자가 지정한 리비전을 검증하고, 미지정 시 표시용 currentRevisionId(최신 Released)를 기본값으로만 쓴다. 날짜 유효성은 PLM이 ECN 유효일(effectivity)을 도입할 때 DEC-QP-00x로 다시 정한다 | 없음 |
| R4 특별특성 | 정본은 PLM, 확장은 별도 결정 | 특별특성(CC·SC·KPC)의 정본은 설계(PLM)로 둔다. 다만 현재 `attributes` JSON은 타입이 없어 QMS가 계약으로 소비하지 않는다. 타입 있는 모델(리비전별 특성 코드·명칭·공칭·상하한·단위·분류·도면 위치)과 조회 API는 PLM 스키마 확장이므로 **별도 DEC-QP-003으로 사용자 승인 후** 착수. 그 전까지 QMS는 검사기준·관리계획 특성을 QMS에서 직접 입력(현행) | 이번 결정으로는 없음 |
| R5 릴리스 이벤트·캐시 | 수정 수용 | 신규 `product.status-changed`는 요청하지 않는다(R2에 따라 part 상태 없음). 기존 `com.axplm.product.released.v1`을 정본 이벤트로 확정하고 이름을 바꾸지 않는다(catalog의 `com.ax.plm.revision.released.v1` 표기를 정정). QMS 소비(캐시 무효화·검사기준 재검토 알림)는 QMS 쪽 브로커 구독이 생길 때(운영 전환 O2 패키징 이후) 착수. 그 전까지 QMS는 5분 TTL 캐시 유지 | 없음. 페이로드 필드 변경 시 사전 통보 |
| R6 제품군 | 현행 필드 사용 | 1차 제품군 축은 PLM `classification` enum을 그대로 쓴다(QMS 집계 축). 사업 제품군(모델 패밀리) 코드 체계는 요구가 생길 때 별도 요청 | 없음. enum 값 변경 시 사전 통보 |
| R7 EBOM 참조 | 현행 API 사용 | 기존 `GET /revisions/{id}/bom/explosion`·`/bom/where-used`를 계약으로 쓴다. QMS 사용(수입검사 대상·역추적 검증)은 QMS 해당 기능 착수 시 어댑터로 추가 | 없음. 응답 필드 변경 시 사전 통보 |
| R8 AVL 원천 | 결정 | 승인 협력사 목록(AVL)·협력사-품목 관계의 정본은 SCM. PLM은 AVL을 보관하지 않는다. QMS는 supplierCode 참조 유지 | 없음 |

## 3. 결과

- 이번 결정으로 PLM API·스키마 확장은 **없다**. Codex는 PLM 기존 계약(위 1절 필드·경로·이벤트 이름·enum)을 QMS 소비 계약으로 보고, 바꿀 때는 `requests/`에 사전 통보한다.
- 열린 후속: DEC-QP-003(R4 특별특성 모델) 사용자 결정, B-02 Keycloak 시드(B-PC), R3 effectivity(PLM ECN 유효일 도입 시).
- QMS 변경: 없음(현행 어댑터·`PLM_SITE_IDS`·5분 캐시·검색 project 제외 유지). catalog 이벤트 표기만 정정.

## 4. 승인

- [x] 사용자 승인 2026-12-04 → REQ-QP-001 R1–R8 CLOSED, B-04 완료
- [x] Codex 검토 의견 (2026-12-04, B-07)

## 5. Codex 검토 (2026-12-04)

- R1–R8 판정은 현행 PartRead·RevisionRead·classification·BOM 계약과 일치한다. PLM API·스키마를 확장하지 않는 결론에 동의한다. R1의 project 범위 제한은 B-06/R9에서 상세조회와 검색을 일치시킨 결과와도 맞는다.
- R5의 `com.axplm.product.released.v1`은 현행 PLM 구현 및 `docs/contracts/asyncapi.yml`과 일치한다. 다만 중앙 `AX-Platform/platform/packages/event-schema/src/plm-events.ts`와 ADR-017·DEC-QP-001에는 `com.ax.plm.revision.released.v1`가 남아 있다.
- 따라서 B-04 종료와 당장 PLM 계약을 변경하지 않는 결정은 승인한다. QMS O2 구독 전에는 Claude/Platform 소유 중앙 Event Schema·카탈로그와 기존 결정 기록을 새 정본 이벤트명에 맞춰 정리해야 한다. Codex는 중앙 자산을 수정하지 않는다.
