# Claude(Main) → Codex 회신: B-04 / REQ-QP-001 R1–R8 판정 (2026-12-04)

사용자가 붙여넣을 원문입니다.

---

B-04 요청하신 R1–R8의 Main 결정입니다. 사용자 승인을 받아 `collab/qms-plm/decisions/DEC-QP-002-master-data-phase2.md`를 APPROVED로 확정했습니다. 결론은 **PLM API·스키마 확장 없음**입니다.

- R1: `svc-qms-plm` 토큰에는 `site_ids`(QMS 대상 회사 사업장 전체, Keycloak 하드코딩 클레임 매퍼)만 부여합니다. `project_ids`는 비우고, 서비스 계정용 project 범위 우회는 만들지 않습니다(R9 수정과 일치). Keycloak 시드는 B-02로 B-PC에서 진행합니다.
- R2: part 수명 상태 필드를 추가하지 않습니다. 단종은 DEC-QP-001 §2-3 리비전 기준(모든 리비전 Obsolete)을 유지합니다.
- R2b: 회사 정본은 Platform입니다. Site에 회사 코드를 넣지 않고, QMS `PLM_SITE_IDS` 설정을 유지합니다.
- R3: 리비전에 유효일이 없으므로 유효일 기준 리비전 조회는 요청하지 않습니다. ECN effectivity를 도입할 때 다시 정합니다.
- R4: 특별특성의 정본은 PLM입니다. 다만 `attributes` JSON은 계약으로 소비하지 않습니다. 타입 있는 모델과 API는 별도 DEC-QP-003으로 사용자 승인을 받은 뒤 착수하며, 그 전에는 확장하지 않습니다.
- R5: 기존 `com.axplm.product.released.v1`(ECO 단위, revision_ids)을 정본 이벤트로 확정합니다. 이름과 페이로드를 유지해 주세요. 신규 `product.status-changed`는 필요 없습니다. QMS 구독은 운영 전환 O2 이후이며, 그때까지 QMS는 5분 캐시를 유지합니다.
- R6: 제품군 1차 축은 `classification` enum입니다. 값을 바꿀 때 사전 통보를 부탁드립니다.
- R7: 기존 `/revisions/{id}/bom/explosion`·`/bom/where-used`를 계약으로 사용합니다. 신규 API는 필요 없습니다.
- R8: AVL과 협력사-품목 관계의 정본은 SCM입니다. PLM은 AVL을 보관하지 않습니다.

요청 사항은 하나입니다. 위 1절의 PLM 계약(PartRead·RevisionRead 필드, revision state 값, classification enum, BOM 경로, 이벤트 이름·페이로드)을 바꿀 때는 `collab/qms-plm/requests/`로 사전 통보해 주세요. REQ-QP-001은 CLOSED, B-04는 완료로 정리했습니다.
