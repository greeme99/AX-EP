#!/usr/bin/env bash

# STDIN에서 JSON 이벤트를 읽어 위험 명령어가 포함되어 있는지 확인합니다.
# 위험한 경우 2를 반환하고 차단 메시지를 출력합니다.

raw=$(cat)
if [ -z "$raw" ]; then
    exit 0
fi

# jq로 command 파싱 (jq가 없을 경우 단순 문자열 매칭으로 대체)
if command -v jq &> /dev/null; then
    cmd=$(echo "$raw" | jq -r '.tool_input.command // empty')
else
    # jq가 없을 때 대비한 원시적 방법:
    cmd=$(echo "$raw" | grep -o '"command"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/"command"[[:space:]]*:[[:space:]]*"//; s/"$//')
fi

if [ -z "$cmd" ]; then
    exit 0
fi

# 정규 표현식 배열 (PowerShell의 정규식과 유사하게 작성)
patterns=(
    "\brm[[:space:]]+-rf[[:space:]]+[/\\\\]([[:space:]]|$)"
    "\bdel[[:space:]]+/[sq][[:space:]]+[a-z]:\\\\"
    "\brmdir[[:space:]]+/s[[:space:]]+/q[[:space:]]+[a-z]:\\\\"
    "\bformat(\.com)?[[:space:]]+[a-z]:"
    "\bdiskpart\b"
    "\bgit[[:space:]]+push\b.*(--force|-f)\b"
    "\bgit[[:space:]]+reset[[:space:]]+--hard\b"
    "\bgit[[:space:]]+clean[[:space:]]+-[a-z]*f[a-z]*d"
    "\b(drop|truncate)[[:space:]]+(database|table)\b"
    "\bterraform[[:space:]]+destroy\b"
    "\bkubectl[[:space:]]+delete[[:space:]]+(namespace|ns)\b"
)

# 대소문자 구분 없이 검사
shopt -s nocasematch

for pattern in "${patterns[@]}"; do
    if [[ "$cmd" =~ $pattern ]]; then
        echo "BLOCKED: 위험 명령은 Human-in-the-loop 승인이 필요합니다: $cmd" >&2
        exit 2
    fi
done

exit 0
