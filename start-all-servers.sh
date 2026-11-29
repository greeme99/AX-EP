#!/bin/bash
# AX 전체 시스템 일괄 구동 스크립트
set -e

WS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$WS/.server-logs"
mkdir -p "$LOG_DIR"

echo "================================================"
echo " AX 통합 포털 — 전체 서버 구동"
echo "================================================"
echo ""

# ─── 헬퍼: 포트 사용 여부 확인 ───
port_in_use() {
  lsof -ti tcp:"$1" >/dev/null 2>&1
}

# ─── 1. All-in-One 포털 (3010) — python3 static ───
if port_in_use 3010; then
  echo "[SKIP] All-in-One 포털 이미 실행 중 (3010)"
else
  echo "[START] All-in-One 포털 (3010)..."
  cd "$WS/AX-Platform/platform/apps/all-in-one-portal"
  nohup python3 -m http.server 3010 > "$LOG_DIR/eis.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 2. MES 포털 (3000) — Next.js npm ───
if port_in_use 3000; then
  echo "[SKIP] MES 포털 이미 실행 중 (3000)"
else
  echo "[START] MES 포털 (3000)..."
  cd "$WS/AX-MES/mes-portal"
  nohup npm run dev > "$LOG_DIR/mes.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 3. PLM 워크벤치 (3001) — Next.js npm ───
if port_in_use 3001; then
  echo "[SKIP] PLM 워크벤치 이미 실행 중 (3001)"
else
  echo "[START] PLM 워크벤치 (3001)..."
  cd "$WS/AX-Platform/platform/apps/plm-web"
  nohup npm run dev > "$LOG_DIR/plm.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 4. WMS 워크벤치 (3002) — Next.js npm ───
if port_in_use 3002; then
  echo "[SKIP] WMS 워크벤치 이미 실행 중 (3002)"
else
  echo "[START] WMS 워크벤치 (3002)..."
  cd "$WS/AX-Platform/platform/apps/wms-web"
  nohup npm run dev > "$LOG_DIR/wms.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 5. CRM 워크벤치 (3003) — Next.js npm ───
if port_in_use 3003; then
  echo "[SKIP] CRM 워크벤치 이미 실행 중 (3003)"
else
  echo "[START] CRM 워크벤치 (3003)..."
  cd "$WS/AX-Platform/platform/apps/crm-web"
  nohup npm run dev > "$LOG_DIR/crm.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 6. QMS 워크벤치 (3004) — Next.js npm ───
if port_in_use 3004; then
  echo "[SKIP] QMS 워크벤치 이미 실행 중 (3004)"
else
  echo "[START] QMS 워크벤치 (3004)..."
  cd "$WS/AX-Platform/platform/apps/qms-web"
  nohup npm run dev > "$LOG_DIR/qms.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 7. PP/MRP (3006) — Next.js npm -p 3006 ───
if port_in_use 3006; then
  echo "[SKIP] PP/MRP 이미 실행 중 (3006)"
else
  echo "[START] PP/MRP (3006)..."
  cd "$WS/AX-FPnMRP"
  nohup npm run dev -- -p 3006 > "$LOG_DIR/ppmrp.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 8. R&D Web (3007) — Next.js pnpm -p 3007 ───
if port_in_use 3007; then
  echo "[SKIP] R&D Web 이미 실행 중 (3007)"
else
  echo "[START] R&D Web (3007)..."
  cd "$WS/AX-R&D/apps/web"
  nohup npm run dev -- -p 3007 > "$LOG_DIR/rnd.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 9. SCM Web (3009) — Next.js npm (포트 package.json에 고정) ───
if port_in_use 3009; then
  echo "[SKIP] SCM Web 이미 실행 중 (3009)"
else
  echo "[START] SCM Web (3009)..."
  cd "$WS/AX-SCM/apps/web"
  nohup npm run dev > "$LOG_DIR/scm.log" 2>&1 &
  echo "  PID: $!"
fi

# ─── 10. ERP FastAPI + Vite (8000) ───
if port_in_use 8000; then
  echo "[SKIP] ERP 이미 실행 중 (8000)"
else
  echo "[START] ERP (FastAPI 8000)..."
  cd "$WS/AX-ERP/prototype"
  source .venv/bin/activate 2>/dev/null || true
  nohup uvicorn app.main:app --host 127.0.0.1 --port 8000 > "$LOG_DIR/erp.log" 2>&1 &
  echo "  PID: $!"
fi

echo ""
echo "================================================"
echo " 서버 준비 대기 중 (최대 20초)..."
echo "================================================"

# 모든 서버 준비 대기
sleep 5

PORTS=(3000 3001 3002 3003 3004 3006 3007 3009 3010 8000)
NAMES=("MES" "PLM" "WMS" "CRM" "QMS" "PP/MRP" "R&D" "SCM" "All-in-One" "ERP")
URLS=("http://localhost:3000" "http://localhost:3001" "http://localhost:3002" "http://localhost:3003" "http://localhost:3004" "http://localhost:3006" "http://localhost:3007" "http://localhost:3009" "http://localhost:3010" "http://localhost:8000")

echo ""
echo "================================================"
echo " 구동 결과"
echo "================================================"

READY_URLS=()
for i in "${!PORTS[@]}"; do
  port="${PORTS[$i]}"
  name="${NAMES[$i]}"
  url="${URLS[$i]}"
  if port_in_use "$port"; then
    echo "  ✅ $name → $url"
    READY_URLS+=("$url")
  else
    echo "  ⏳ $name → 아직 시작 중... ($url)"
  fi
done

echo ""
echo "================================================"
echo " Chrome으로 열기..."
echo "================================================"

# Chrome에서 모든 URL 열기
for url in "${READY_URLS[@]}"; do
  open -a "Google Chrome" "$url"
  sleep 0.3
done

echo ""
echo "로그 위치: $LOG_DIR"
echo "완료!"
