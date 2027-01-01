#!/usr/bin/env bash
# AX-EP 전체 종료. KEEP_INFRA=1 이면 컨테이너(DB, Keycloak 등)는 유지한다.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORTS="3000 3001 3002 3003 3004 3005 3006 3007 3008 3009 3010 3014 4000 4010 4020 4030 4040 4050 4060 4070 4080 4090 4100 4110 4120 4130 4140 4150 4151 5183 5184 8000"

# 1) 포트가 없는 프로세스: 감시(watch) 프로세스는 자식을 되살리므로 먼저 종료한다.
stop_watchers() {
  for pid in $(pgrep -u "$(id -u)" -f 'nest start --watch|next dev|npm run (dev|start:dev)'); do
    case "$(readlink "/proc/$pid/cwd")/" in "$ROOT"/AX-*) kill "-$1" "$pid" 2>/dev/null ;; esac
  done
}
stop_watchers TERM
for w in ax-erp-worker ax-wms-worker ax-ehs-ingest; do pkill -x "$w" 2>/dev/null; done

# 2) 포트를 점유한 앱/API: 정상 종료를 요청하고, 남으면 강제 종료한다.
for p in $PORTS; do fuser -k -TERM "${p}/tcp" >/dev/null 2>&1; done
sleep 3
stop_watchers KILL
for p in $PORTS; do fuser -k "${p}/tcp" >/dev/null 2>&1; done
echo "All WSL app/API/worker stopped."

# 3) 컨테이너: stop만 한다. Keycloak 데이터는 컨테이너 안에 있어 rm/down 하면 사라진다.
if [ "${KEEP_INFRA:-0}" = 1 ]; then
  echo "Containers preserved (KEEP_INFRA=1)."
else
  docker stop -t 30 ax-gateway ax-mqtt ax-keycloak ax-redis ax-postgres 2>/dev/null
  echo "Containers stopped (data kept)."
fi
