#!/usr/bin/env bash
# The PR and tag workflows must run the same complete Lua test suite.
set -euo pipefail
mode="${1:-}"
case "$mode" in
  syntax)
    count=0
    while IFS= read -r module; do
      [[ -z "$module" ]] && continue
      luac5.1 -p "QuestItemTracker/$module"
      luac5.3 -p "QuestItemTracker/$module"
      count=$((count + 1))
    done < <(sed -n '/\.lua$/p' QuestItemTracker/QuestItemTracker.toc)
    test "$count" -ge 10
    for test in tests/*.lua; do luac5.3 -p "$test"; done
    echo "Syntax checked $count addon modules under Lua 5.1 and 5.3; all Lua tests under 5.3"
    ;;
  tests)
    passes="${QIT_TEST_PASSES:-1}"
    if ! [[ "$passes" =~ ^[1-9][0-9]?$ ]]; then
      echo "QIT_TEST_PASSES must be 1-99" >&2
      exit 2
    fi
    for ((pass=1; pass<=passes; pass++)); do
      # Each pass gets a reproducible but distinct randomized fixture seed.
      export QIT_STRESS_SEED=$((20261128 + pass - 1))
      echo "=== Complete regression pass $pass/$passes (stress seed $QIT_STRESS_SEED) ==="
      for test in tests/*.lua; do
        case "$test" in
          tests/load_addon.lua) continue ;; # Helper, not a standalone test.
        tests/real_questiedb.lua|tests/real_questiedb_contract6.lua) continue ;; # Dedicated QuestieDB integrations
        esac
        lua5.3 "$test"
      done
    done
    ;;
  real)
    cd "${QIT_QUESTIEDB_DIR:-QuestieDB}"
    personas="$(lua5.1 ../tests/real_questiedb.lua --list-personas)"
    test -n "$personas"
    while IFS= read -r persona; do
      [[ -n "$persona" ]] || continue
      echo "=== Real QuestieDB Forever integration: $persona ==="
      QIT_TEST_PERSONA="$persona" lua5.1 ../tests/real_questiedb.lua
    done <<< "$personas"
    ;;
  *)
    echo "Usage: bash scripts/check_lua.sh {syntax|tests|real}" >&2
    exit 2
    ;;
esac
