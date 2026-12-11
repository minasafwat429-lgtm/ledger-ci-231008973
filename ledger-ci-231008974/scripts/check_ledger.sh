#!/usr/bin/env bash
# 5-phase CI quality gate. Exits 0 only if every phase passes.

failures=0

fail() {
  echo "[FAIL] $1"
  failures=$((failures + 1))
}

# Phase 1 - required directories and files exist
check_structure() {
  echo "== Phase 1: Structure =="
  local dir
  for dir in batches scripts tests/sample_batches; do
    if [[ -d "$dir" ]]; then
      echo "[PASS] directory $dir exists"
    else
      fail "missing directory: $dir"
    fi
  done
  if [[ -f tests/expected_output.txt ]]; then
    echo "[PASS] tests/expected_output.txt exists"
  else
    fail "missing file: tests/expected_output.txt"
  fi
}

# Phase 2 - shebang, executable bit, and syntax of every script
check_scripts() {
  echo "== Phase 2: Script hygiene & syntax =="
  local script first_line
  for script in scripts/*.sh; do
    first_line=$(head -n 1 "$script")
    if [[ "$first_line" == "#!/usr/bin/env bash" || "$first_line" == "#!/bin/bash" ]]; then
      echo "[PASS] $script has a valid shebang"
    else
      fail "$script: bad or missing shebang"
    fi

    if [[ -x "$script" ]]; then
      echo "[PASS] $script is executable"
    else
      fail "$script: not executable"
    fi

    if bash -n "$script"; then
      echo "[PASS] $script syntax OK"
    else
      fail "$script: syntax errors"
    fi
  done
}

# Phase 3 - no secrets in batches/ or scripts/
check_secrets() {
  echo "== Phase 3: Secret scan =="
  local matches
  matches=$(grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/)
  if [[ -n "$matches" ]]; then
    echo "$matches"
    fail "possible secret found in batches/ or scripts/"
  else
    echo "[PASS] no secrets found"
  fi
}

# Phase 4 - CSV schema validation
check_batches() {
  echo "== Phase 4: CSV schema validation =="
  local file tx_id category status amount extra line_no
  for file in batches/*.csv; do
    if [[ ! -s "$file" ]]; then
      fail "$file is empty or missing"
      continue
    fi

    line_no=0
    while IFS=, read -r tx_id category status amount extra; do
      line_no=$((line_no + 1))

      if [[ -z "$tx_id" || -z "$category" || -z "$status" || -z "$amount" || -n "$extra" ]]; then
        fail "$file:$line_no: row must have exactly 4 non-empty columns"
        continue
      fi
      if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
        fail "$file:$line_no: invalid status '$status'"
      fi
      if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
        fail "$file:$line_no: invalid amount '$amount'"
      fi
    done < "$file"
    echo "[INFO] checked $file ($line_no rows)"
  done
}

# Phase 5 - functional test against the known fixture
check_functional_test() {
  echo "== Phase 5: Functional test =="
  if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[PASS] generated report matches expected_output.txt"
  else
    fail "generated report differs from tests/expected_output.txt"
  fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECK(S) FAILED!" >&2
  exit 1
fi
