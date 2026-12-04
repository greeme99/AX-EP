# 통일 기준정보 카탈로그 (QMS ↔ PLM)

- 작성: Claude · 일자: 2026-12-03 · 근거: DEC-QP-001(DRAFT), REQ-QP-001 3절 · 변경은 DEC로만

| 기준정보 | 정본 | 정본 식별자 | PLM 필드 → QMS 필드 | QMS 사용처 | I/F |
|---|---|---|---|---|---|
| 제품·부품 | PLM `PartMaster` | UUID `id` | id→productId, part_number→productCode, name→productName, classification, site_id(회사 판정) | 검사기준·검사 Lot·고객 불만 | REST `GET /api/v1/parts/{id}`, 검색 `/api/v1/search` |
| 제품 리비전 | PLM `PartRevision` | UUID `id` | id→productRevisionId, part_master_id(소속 확인), revision→revisionCode, state(InWork·Review·Released·Superseded·Obsolete) | 검사기준 리비전, Lot 생산 리비전 | REST `GET /api/v1/revisions/{id}`, `/parts/{id}/revisions`; 이벤트 `com.ax.plm.revision.released.v1`(2단계) |
| 사업장 | PLM `Site` | UUID `id`(+code) | site_id ↔ QMS `PLM_SITE_IDS` 설정의 회사별 목록 | 회사 격리 | 설정(1단계), 회사 코드 API(R2b) |
| 회사 | Platform | `company_code` | — | QMS 격리 키 | 토큰 클레임 |
| BOM | PLM | 구조 라인 | — | 역추적·수입검사(R7) | REST `/revisions/{id}/bom/explosion` |
| 특별특성 | PLM(협의) | 리비전 내 코드 | 리비전 `attributes`에 둘지 별도 모델일지 협의 | 검사 특성 초안·PFMEA(P8) | R4 |
| 검사기준·샘플링·불량 코드·계측기·감사·조치 | QMS | UUID·코드 | — | — | PLM 소비 없음 |
| 협력사 / 고객 | SCM / CRM | supplierCode / customerCode | — | SCAR·평가표 / 고객 불만 | 코드 참조 |

공통 규칙: 식별자는 UUID, 사람용 코드는 사업장·회사 내 유일, 삭제 대신 상태 전이(Obsolete), 시스템 간 FK·JOIN·Dual Write 금지.
