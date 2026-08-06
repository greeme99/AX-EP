#!/usr/bin/env bash
# restore_env.sh
# 타 PC에서 AX-Portal 프로젝트를 이어 개발하기 위한 환경 복원 스크립트

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/harness_backup"

echo "======================================================"
echo "  AX-Portal 개발 환경 및 지침/하네스 자동 복원"
echo "======================================================"

if [ ! -d "$BACKUP_DIR" ]; then
    echo "오류: 백업 디렉터리($BACKUP_DIR)를 찾을 수 없습니다."
    exit 1
fi

# 1. Claude 전역 설정 복원
if [ -d "$BACKUP_DIR/global_claude" ]; then
    echo "[1/4] Claude 전역 설정 복원 중 (~/.claude)"
    mkdir -p "$HOME/.claude"
    cp -R "$BACKUP_DIR/global_claude/"* "$HOME/.claude/" 2>/dev/null || true
fi

# 2. Codex 전역 설정 복원
if [ -d "$BACKUP_DIR/global_codex" ]; then
    echo "[2/4] Codex 전역 설정 복원 중 (~/.codex)"
    mkdir -p "$HOME/.codex"
    cp -R "$BACKUP_DIR/global_codex/"* "$HOME/.codex/" 2>/dev/null || true
fi

# 3. Gemini / Antigravity 전역 설정 복원
if [ -d "$BACKUP_DIR/global_gemini" ]; then
    echo "[3/4] Gemini 전역 설정 복원 중 (~/.gemini/config)"
    mkdir -p "$HOME/.gemini/config"
    cp -R "$BACKUP_DIR/global_gemini/"* "$HOME/.gemini/config/" 2>/dev/null || true
fi

# 4. Project 하네스 초기화 스크립트 권한 부여 및 동기화
echo "[4/4] 하네스 스크립트 권한 설정 및 프로젝트 동기화"
chmod +x "$SCRIPT_DIR/init-agents.sh" "$SCRIPT_DIR/init-codex.sh" 2>/dev/null || true

if [ -f "$SCRIPT_DIR/start-all-servers.sh" ]; then
    chmod +x "$SCRIPT_DIR/start-all-servers.sh" 2>/dev/null || true
fi

echo "======================================================"
echo "  복원 완료. 다른 PC에서 개발을 이어받을 준비가 끝났습니다."
echo "======================================================"
