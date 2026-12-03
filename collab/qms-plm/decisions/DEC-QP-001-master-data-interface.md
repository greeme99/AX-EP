# DEC-QP-001 QMS↔PLM 통일 기준정보와 제품 참조 I/F v1

- ID: DEC-QP-001 · 작성: Claude(Main) · 일자: 2026-12-03 · 상태: APPROVED(사용자 2026-12-03, Codex 검토 의견은 v2에 반영)
- 관련: REQ-QP-001, QMS DEC-QMS-WEB-032, AX-PLM `domains/core/context-notes.md` 2026-12-03 협의 요청, 보드 B-01~B-05
- 원칙: 소비자(QMS)가 PLM의 기존 계약에 맞춘다. PLM 변경은 의미가 없는 것(회사 소속·서비스 열람 범위)만 요청한다. 외부 FK·JOIN·Dual Write 금지는 그대로.

## 1. 확인된 차이

| 항목 | QMS 현재 클라이언트 | PLM 실제 계약(`AX-PLM/docs/contracts/openapi.json`) |
|---|---|---|
| 제품 | `GET /products/{id}`, `/products?q&size` | `GET /api/v1/parts/{part_id}`, `/api/v1/parts?limit&cursor`, 검색은 `/api/v1/search?q(2~200)&object_type=PartMaster&limit≤100` |
| 필드 | productCode·productName·status·currentRevisionId·companyCode | part_number·name·classification·site_id·project_id·version (상태 없음) |
| 리비전 | `GET /revisions/{id}` → productId·status | `GET /api/v1/revisions/{id}` → part_master_id·revision·state(InWork·Review·Released·Superseded·Obsolete) |
| 회사 격리 | 응답 companyCode = 토큰 company_code | 토큰 `site_ids`(·`project_ids`) 클레임 범위 밖이면 404 |

## 2. 결정

1. **정본 식별자.** QMS `productId` = PLM `PartMaster.id`, `productRevisionId` = PLM `PartRevision.id`. 표시는 productCode = `part_number`, productName = `name`. QMS 필드 이름은 바꾸지 않는다(이미 계약·DB 반영).
2. **회사 ↔ 사업장.** PLM은 회사 개념이 없고 사업장(Site)으로 격리한다. QMS는 설정 `PLM_SITE_IDS`(`회사코드=site_id,site_id;회사코드=…`)로 회사별 PLM 사업장을 정하고, part.site_id가 그 회사 목록에 있어야 참조를 허용한다(아니면 422 "not found in PLM"). site_id가 없는 part는 QMS가 참조할 수 없다. PLM 쪽은 서비스 계정 토큰의 `site_ids`가 같은 범위를 이중으로 막는다.
3. **상태 규칙(QMS 판정).** part 자체 상태가 없으므로 리비전 state로 판단한다.
   - 리비전 지정 시: 리비전의 part_master_id가 제품과 같아야 하고(아니면 422), state `Obsolete`면 422. `Superseded`는 과거 생산 Lot 기록을 위해 허용.
   - 리비전 미지정 시: 리비전이 하나 이상 있고 모두 `Obsolete`이면 단종으로 보고 422. 리비전이 없는 신규 part는 허용(양산 전 검사기준 작성).
   - 표시용 status: 최신 Released 리비전이 있으면 `RELEASED`, 없으면 최신 리비전 state, 리비전이 없으면 `NO_REVISION`. currentRevisionId = 최신 Released 리비전 id.
4. **조회 경로.** 상세 `GET /api/v1/parts/{id}`, 리비전 `GET /api/v1/revisions/{id}`, 단종 판단 `GET /api/v1/parts/{id}/revisions`, 검색 `GET /api/v1/search?q=&object_type=PartMaster&limit=20`. QMS 검색어 최소 길이는 PLM에 맞춰 2자.
5. **인증.** QMS 전용 서비스 계정 `svc-qms-plm`(client_credentials). PLM GET은 인증된 주체면 되므로 별도 역할 불필요, 단 토큰에 `site_ids` 클레임 필요. project_id가 있는 part를 QMS가 보려면 `project_ids`도 필요 → REQ-QP-001 R1에 "서비스 읽기 범위" 요청으로 반영.
6. **장애 정책.** 변경 없음: 쓰기 fail-closed(503), 표시·검색 fail-open, 5분 캐시.
7. **이벤트.** 지금은 동기 조회만. PLM `com.ax.plm.revision.released.v1` 수신은 캐시 무효화·검사기준 재검토 알림용으로 2단계(REQ-QP-001 R5).

## 3. 변경 범위

| 쪽 | 변경 | 담당 | 보드 |
|---|---|---|---|
| QMS | `PlmProductClient`를 PLM 실제 경로·필드로 바꾸는 어댑터, `PLM_SITE_IDS` 설정, Mock PLM을 실제 계약 모양으로 교체, reference E2E 갱신, 검색 최소 2자 | Claude | B-01 |
| PLM | 코드 변경 없음(1단계). Keycloak `svc-qms-plm` 클라이언트와 `site_ids`·`project_ids` 매퍼 시드 | Codex(비가동 시 Claude 승계, 단 실 Keycloak은 A-PC 보류) | B-02 |
| PLM(2단계 요청) | Site에 회사 코드 추가 또는 회사-사업장 조회 API, part 수명 상태, 서비스 계정 project 범위 우회 | 협의 | B-04 |
| 공동 | 관통 시험: 실 PLM API(로컬 SQLite/PG)와 QMS 4071로 상세·리비전·검색·단종·타 사업장 | Codex 주도(비가동 시 Claude) | B-03 |

## 4. 승인

- [ ] 사용자 승인 (승인 시 상태 APPROVED, B-01 착수)
- [ ] Codex 검토 의견(복귀 후, 사후 가능)
