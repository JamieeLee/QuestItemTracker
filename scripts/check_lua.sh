#!/usr/bin/env bash
# The PR and tag workflows must run the same complete Lua test suite.
set -euo pipefail
mode="${1:-}"
case "$mode" in
  syntax)
    count=0
    while IFS= read -r module; do
      [[ -z "$module" ]] && continue
      luac5.3 -p "QuestItemTracker/$module"
      count=$((count + 1))
    done < <(sed -n '/\.lua$/p' QuestItemTracker/QuestItemTracker.toc)
    test "$count" -ge 10
    for test in tests/*.lua; do luac5.3 -p "$test"; done
    echo "Syntax checked $count addon modules and all Lua tests"
    ;;
  tests)
    for test in tests/*.lua; do
      case "$test" in
        tests/load_addon.lua) continue ;; # Helper, not a standalone test.
      esac
      lua5.3 "$test"
    done
    ;;
  *)
    echo "Usage: bash scripts/check_lua.sh {syntax|tests}" >&2
    exit 2
    ;;
esac
