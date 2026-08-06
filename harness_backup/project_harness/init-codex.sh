#!/usr/bin/env bash
# Claude 자산을 건드리지 않고 Codex 프로젝트 지침만 초기화하는 스크립트
set -e

SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_DIR="$SOURCE_DIR"
TEMPLATE_DIR="$WORKSPACE_DIR/.codex-templates"

if [ -z "${1:-}" ]; then
    echo "Usage: ./init-codex.sh <project_name> [domain_name]"
    echo "Example: ./init-codex.sh AX-WMS core"
    exit 1
fi

PROJECT_NAME="$1"
DOMAIN_NAME="${2:-core}"

if [[ ! "$PROJECT_NAME" =~ ^[A-Za-z0-9._-]+$ ]] || [[ ! "$DOMAIN_NAME" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "Error: project_name and domain_name may contain only letters, numbers, dot, underscore, and hyphen."
    exit 1
fi

PROJECT_DIR="$WORKSPACE_DIR/$PROJECT_NAME"
TEMPLATE_FILE="$TEMPLATE_DIR/project-AGENTS.md.tpl"
TARGET_FILE="$PROJECT_DIR/AGENTS.md"

if [ ! -f "$TEMPLATE_FILE" ]; then
    echo "Error: missing template $TEMPLATE_FILE"
    exit 1
fi

mkdir -p "$PROJECT_DIR"

if [ ! -f "$TARGET_FILE" ]; then
    sed -e "s|<PROJECT_NAME>|$PROJECT_NAME|g" -e "s|<DOMAIN_NAME>|$DOMAIN_NAME|g" "$TEMPLATE_FILE" > "$TARGET_FILE"
    echo "[생성] $TARGET_FILE"
else
    echo "[유지] $TARGET_FILE (이미 존재함)"
fi

echo "[비간섭] Claude 자산과 사용자 전역 설정은 변경하지 않았습니다."
