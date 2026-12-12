#!/usr/bin/env bash
for p in 3000 3001 3002 3003 3004 3006 3007 3008 3009 3010 4000 4010 4020 4030 4040 4050 4060 4070 4080 4090 4110 4120 4130 5183 8000; do
  fuser -k "${p}/tcp" 2>/dev/null || lsof -ti tcp:"$p" | xargs -r kill 2>/dev/null || true
done
echo "All WSL app/API ports stopped (Docker 15432/8081 preserved)."
