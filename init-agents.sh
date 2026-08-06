#!/usr/bin/env bash
# init-agents.sh
# macOS / Linux 환경용 Agent 구조 설치 스크립트

set -e

WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$WORKSPACE_DIR/.agent-templates"

if [ -z "$1" ]; then
    echo "Usage: ./init-agents.sh <project_name> [domain_name]"
    echo "Example: ./init-agents.sh my_project core"
    exit 1
fi

PROJECT_NAME="$1"
DOMAIN_NAME="$2"
PROJECT_DIR="$WORKSPACE_DIR/$PROJECT_NAME"

echo "======================================================"
echo "  Agent 구조 설치/업데이트 시작: $PROJECT_NAME"
echo "======================================================"

# 복사 함수 (파일이 존재하지 않을 때만 복사)
copy_if_missing() {
    local src="$1"
    local dst="$2"
    
    # 대상 디렉터리가 없으면 생성
    mkdir -p "$(dirname "$dst")"

    if [ ! -f "$dst" ]; then
        cp "$src" "$dst"
        echo "  [생성] $dst"
        return 0
    else
        echo "  [유지] $dst (이미 존재함)"
        return 0
    fi
}

# 템플릿 치환 복사 함수 (파일이 존재하지 않을 때만 복사 + 내용 치환)
copy_template_if_missing() {
    local src="$1"
    local dst="$2"
    local placeholder="$3"
    local replacement="$4"
    
    mkdir -p "$(dirname "$dst")"

    if [ ! -f "$dst" ]; then
        sed "s|$placeholder|$replacement|g" "$src" > "$dst"
        echo "  [생성] $dst ($placeholder 치환됨)"
        return 0
    else
        echo "  [유지] $dst (이미 존재함)"
        return 0
    fi
}

# 1. 전역 CLAUDE.md (Workspace 레벨)
if [ ! -f "$WORKSPACE_DIR/CLAUDE.md" ]; then
    echo "# 전역 코딩 규칙 (Global Rules)" > "$WORKSPACE_DIR/CLAUDE.md"
    echo "이 파일은 워크스페이스 내 모든 프로젝트에 공통으로 적용되는 규칙입니다." >> "$WORKSPACE_DIR/CLAUDE.md"
    echo "  [생성] $WORKSPACE_DIR/CLAUDE.md"
else
    echo "  [유지] $WORKSPACE_DIR/CLAUDE.md (이미 존재함)"
fi

# 2. 프로젝트 폴더 생성
mkdir -p "$PROJECT_DIR"

# 3. 프로젝트 CLAUDE.md
copy_template_if_missing "$TEMPLATE_DIR/project-CLAUDE.md.tpl" "$PROJECT_DIR/CLAUDE.md" "<PROJECT_NAME>" "$PROJECT_NAME"

# 4. Agent별 폴더 및 지침 (CLAUDE.md로 저장)
copy_if_missing "$TEMPLATE_DIR/planner.md" "$PROJECT_DIR/agents/planner/CLAUDE.md"
copy_if_missing "$TEMPLATE_DIR/executor.md" "$PROJECT_DIR/agents/executor/CLAUDE.md"
copy_if_missing "$TEMPLATE_DIR/evaluator.md" "$PROJECT_DIR/agents/evaluator/CLAUDE.md"

# 5. 도메인(Domain) 구성
if [ -n "$DOMAIN_NAME" ]; then
    DOMAIN_DIR="$PROJECT_DIR/domains/$DOMAIN_NAME"
    mkdir -p "$DOMAIN_DIR"
    
    copy_template_if_missing "$TEMPLATE_DIR/domain-context.md.tpl" "$DOMAIN_DIR/context.md" "<DOMAIN_NAME>" "$DOMAIN_NAME"
    
    for empty_file in "task-plan.md" "checklist.md" "context-notes.md"; do
        if [ ! -f "$DOMAIN_DIR/$empty_file" ]; then
            touch "$DOMAIN_DIR/$empty_file"
            echo "  [생성] $DOMAIN_DIR/$empty_file"
        else
            echo "  [유지] $DOMAIN_DIR/$empty_file (이미 존재함)"
        fi
    done
fi

# 6. 전역 설정 (global/.claude) 사용자 홈 디렉터리로 복사
GLOBAL_SRC="$WORKSPACE_DIR/global/.claude"
GLOBAL_DST="$HOME/.claude"
if [ -d "$GLOBAL_SRC" ]; then
    echo "  [동기화] 전역 스킬 및 훅을 $GLOBAL_DST 로 복사합니다."
    mkdir -p "$GLOBAL_DST"
    cp -R "$GLOBAL_SRC/"* "$GLOBAL_DST/"
    # .sh 스크립트에 실행 권한 부여
    find "$GLOBAL_DST" -name "*.sh" -exec chmod +x {} \;
fi

# 7. 워크스페이스 메모리 (memory) 복사
MEMORY_SRC="$WORKSPACE_DIR/memory"
MEMORY_DST="$WORKSPACE_DIR/memory"
if [ -d "$MEMORY_SRC" ] && [ ! -d "$MEMORY_DST/.claude" ]; then
    # 자기 자신을 복사하지 않도록(이미 같은 경로인 경우 생략)
    # Windows는 별도 워크스페이스를 타겟으로 지정했으나, 현재 스크립트는 이 폴더 자체가 워크스페이스입니다.
    # 따라서 memory 안의 내용이 그대로 워크스페이스 메모리로 동작합니다.
    echo "  [유지] $WORKSPACE_DIR/memory (현재 폴더 자체가 Workspace로 사용됨)"
fi

# 8. 프로젝트 템플릿(Projects/_template) 병합
TEMPLATE_PROJ="$WORKSPACE_DIR/Projects/_template"
if [ -d "$TEMPLATE_PROJ" ]; then
    echo "  [동기화] 기존 프로젝트 템플릿(Projects/_template)의 추가 설정을 병합합니다."
    # rsync가 없어도 cp -R로 덮어쓰기 없이 복사 (기존 파일 우선은 -n 플래그 사용, 단 mac에서는 호환성 고려)
    # 안전하게 존재하는 파일은 덮어쓰지 않는 쉘 스크립트 로직:
    find "$TEMPLATE_PROJ" -type f | while read -r src_file; do
        rel_path="${src_file#$TEMPLATE_PROJ/}"
        dst_file="$PROJECT_DIR/$rel_path"
        mkdir -p "$(dirname "$dst_file")"
        if [ ! -f "$dst_file" ]; then
            cp "$src_file" "$dst_file"
            echo "  [생성] $dst_file"
        fi
    done
    # 프로젝트 내부 .sh 스크립트에 실행 권한 부여
    find "$PROJECT_DIR" -name "*.sh" -exec chmod +x {} \;
fi

echo "======================================================"
echo "  설치 완료"
echo "======================================================"
echo "프로젝트 경로: $PROJECT_DIR"
if [ -n "$DOMAIN_NAME" ]; then
    echo "도메인 경로:   $PROJECT_DIR/domains/$DOMAIN_NAME"
fi
echo ""
