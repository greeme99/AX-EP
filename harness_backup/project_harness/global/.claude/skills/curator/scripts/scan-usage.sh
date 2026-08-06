#!/usr/bin/env bash

WORKSPACE_ROOT="${WORKSPACE_ROOT:-$HOME/Documents/Claude}"
STALE_DAYS="${STALE_DAYS:-30}"
ARCHIVE_DAYS="${ARCHIVE_DAYS:-90}"

NOW=$(date +%s)
PROJECTS_ROOT="$WORKSPACE_ROOT/Projects"

if [ ! -d "$PROJECTS_ROOT" ]; then
    exit 0
fi

# jq가 필수적으로 필요함
if ! command -v jq &> /dev/null; then
    echo "jq is required for scan-usage.sh" >&2
    exit 1
fi

for project_dir in "$PROJECTS_ROOT"/*/; do
    usage_file="${project_dir}.claude/skills/.usage.json"
    if [ ! -f "$usage_file" ]; then
        continue
    fi
    
    project_name=$(basename "$project_dir")
    
    # jq를 사용해 JSON 파싱 및 조건 검사
    jq -r 'to_entries[] | select(.value.created_by == "agent" and (.value.pinned | not) and .value.last_used_at != null) | "\(.key)|\(.value.last_used_at)"' "$usage_file" | while IFS="|" read -r skill_name last_used_at; do
        
        # ISO 8601 시간을 timestamp로 변환 (macOS date 명령어와 호환)
        # 예: 2024-03-01T12:00:00Z -> BSD date -j -f "%Y-%m-%dT%H:%M:%SZ" ...
        # 리눅스의 경우 date -d ...
        if date --version >/dev/null 2>&1; then
            # GNU date (Linux)
            last_used_ts=$(date -d "$last_used_at" +%s 2>/dev/null)
        else
            # BSD date (macOS)
            last_used_ts=$(date -j -f "%Y-%m-%dT%H:%M:%SZ" "$last_used_at" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%S" "${last_used_at%Z}" +%s 2>/dev/null)
        fi
        
        if [ -z "$last_used_ts" ]; then
            continue
        fi
        
        diff_secs=$((NOW - last_used_ts))
        diff_days=$((diff_secs / 86400))
        
        if [ "$diff_days" -ge "$ARCHIVE_DAYS" ]; then
            echo "[$project_name] $skill_name : ${diff_days}d idle -> ARCHIVE"
        elif [ "$diff_days" -ge "$STALE_DAYS" ]; then
            echo "[$project_name] $skill_name : ${diff_days}d idle -> STALE"
        fi
    done
done
