#!/usr/bin/env bash

# 인자 파싱
GOAL=""
SCOPE=""
CONSTRAINTS=""
SUCCESS=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --Goal)
      GOAL="$2"
      shift 2
      ;;
    --Scope)
      SCOPE="$2"
      shift 2
      ;;
    --Constraints)
      CONSTRAINTS="$2"
      shift 2
      ;;
    --Success)
      SUCCESS="$2"
      shift 2
      ;;
    *)
      shift # unknown option
      ;;
  esac
done

if [ -z "$GOAL" ]; then
    echo "Error: --Goal is required" >&2
    exit 1
fi

cat <<EOF
# Implementation Brief
- Goal: $GOAL
- Scope: $SCOPE
- Constraints: $CONSTRAINTS
- Success criteria: $SUCCESS
EOF
