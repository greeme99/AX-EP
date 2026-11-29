# AX-EP WSL2 Ubuntu Handoff Context (LAPTOP-MK)
- Workspace: /home/summm1/workspace/AX-EP (17 submodules on main)
- Infra: Docker ax-postgres(:15432), ax-keycloak(:8081) + SSO/RBAC seeded
- Rust: rustc 1.100.0, CARGO_TARGET_DIR=$HOME/cargo-target, CARGO_BUILD_JOBS=4 (ax-imp/amp/hrp/fpnmrp tests pass)
- Node/Python: Node v22.23.5 (fnm), pnpm 12.23.0 (dangerously-allow-all-builds=true), AX-ERP/prototype/app/.venv
- WSL Fixes Applied:
  1. Do NOT run Windows AX-EP_Start.bat from UNC (\\wsl.localhost) path; use ./start-wsl-all.sh inside WSL.
  2. Port 3010 -> AX-Platform/platform/apps/all-in-one-portal; Port 3008 -> AX-EIS.
  3. AX-MES/mes-portal & api -> symlinked @ax/{auth,design-system,api-client,config,event-schema} to AX-Platform/platform/packages/*.
  4. "AX-R&D" -> always quote in bash due to '&'; run apps/api via `node dist/main.js` on :4080.
  5. AX-ERP/prototype -> run uvicorn `app.main:app` from `AX-ERP/prototype` dir on :8000.
  6. AX-FPnMRP -> symlink `node_modules/.prisma` for Next.js 16 Turbopack on :3006.
- Next: Verify :3006 and :4090, authenticate `codex login` / `claude` / `agy`, start worktree orchestration.
