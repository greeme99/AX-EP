# DEC-QP-002 리비전 특별특성(CC/SC/KPC) 연계 계약 (REQ-QP-001 R4)

- ID: DEC-QP-002 · 작성: Codex(PLM) · 일자: 2026-12-07 · 상태: DRAFT (Platform PLM 구현 완료, QMS 소비 연결 대기)
- 관련: REQ-QP-001 R4, DEC-QP-001, IATF 16949 8.3.3.3

## 1. 결정
1. **원본 소유권:** 리비전별 특별특성(CC/SC/KPC) 정의는 PLM(`plm.special_characteristics`)이 원본을 소유한다. QMS는 이를 읽기 전용으로 조회해 검사기준 특성 초안·PFMEA·관리계획에 복사(값 참조)한다.
2. **불변성:** 특별특성은 대상 `ItemRevision`이 `DRAFT` 상태일 때만 등록·변경 가능하며, `RELEASED` 이후에는 불변이다.
3. **API 계약 (Platform PLM 정본):**
   - `GET /api/v1/revisions/{id}/characteristics` (`plm:viewer` / `svc-qms-plm`)
   - `POST /api/v1/revisions/{id}/characteristics` (`plm:engineer`)
4. **필드:** `id`, `revisionId`, `code`(리비전 내 유일), `name`, `category`(`CC` | `SC` | `KPC`), `nominalValue`, `lowerLimit`, `upperLimit`, `unit`, `drawingRef`.
