#!/usr/bin/env bash
# A-PC H-10 번들(qms-web 9개 커밋) 검증 및 B-PC 브랜치 적용 스크립트다(collab/pc-handoff/hold-list.md H-10).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="${1:-$(find "$ROOT" -maxdepth 3 -name 'AX-Platform-H-10-*.bundle' 2>/dev/null | head -n 1 || true)}"

if [ -z "$BUNDLE" ] || [ ! -f "$BUNDLE" ]; then
  echo "[WAIT] H-10 번들 파일이 아직 이 PC에 없습니다."
  echo "  A-PC에서 '_bundles/AX-Platform-H-10-2026-12-03.bundle'을 '$ROOT/_bundles/'로 복사한 뒤 다시 실행하세요."
  echo "  사용법: ./scripts/apply-h10-bundle.sh [번들경로]"
  exit 1
fi

echo "=== [1/4] 번들 무결성 검증: $BUNDLE ==="
cd "$ROOT/AX-Platform"
git bundle verify "$BUNDLE"

echo "=== [2/4] 번들 커밋 fetch (bpc/H-10-qms-web 브랜치) ==="
git fetch "$BUNDLE" mkharry:bpc/H-10-qms-web --force
git log --oneline origin/mkharry..bpc/H-10-qms-web

echo "=== [3/4] qms-web 타입체크·빌드 검증 ==="
git checkout bpc/H-10-qms-web
(cd platform/apps/qms-web && pnpm run typecheck && pnpm run build)

echo "=== [4/4] 완료 ==="
echo "검증 통과 시 아래 명령으로 원격 mkharry에 푸시하세요:"
echo "  cd $ROOT/AX-Platform && git push origin bpc/H-10-qms-web:mkharry"
