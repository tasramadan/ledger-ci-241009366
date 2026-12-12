#!/bin/bash

failures=0

pass() {
    echo "[PASS] $1"
}

fail() {
    echo "[FAIL] $1"
    ((failures++))
}

echo "=== Phase 1: Structure Check ==="

required_paths=(
    ".github/workflows"
    "batches"
    "scripts"
    "tests/sample_batches"
    ".gitignore"
    ".github/workflows/ci.yml"
    "batches/batch1.csv"
    "batches/batch2.csv"
    "scripts/generate_ledger.sh"
    "scripts/check_ledger.sh"
    "tests/sample_batches/sample.csv"
    "tests/expected_output.txt"
)

for path in "${required_paths[@]}"; do
    if [[ -e "$path" ]]; then
        pass "$path exists"
    else
        fail "$path is missing"
    fi
done

echo "=== Phase 2: Script Hygiene ==="

for script in scripts/generate_ledger.sh scripts/check_ledger.sh; do
    if [[ -x "$script" ]]; then
        pass "$script is executable"
    else
        fail "$script is not executable"
    fi

    if bash -n "$script"; then
        pass "$script syntax is valid"
    else
        fail "$script syntax error"
    fi
done

echo "=== Phase 3: Secret Scan ==="

if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches scripts; then
    fail "Potential secret pattern found"
else
    pass "No secret patterns found"
fi

echo "=== Phase 4: CSV Validation ==="

csv_files=(batches/*.csv)

if [[ ! -e "${csv_files[0]}" ]]; then
    fail "No CSV files in batches"
else
    for file in "${csv_files[@]}"; do
        if [[ ! -s "$file" ]]; then
            fail "$file is empty"
            continue
        fi

        line_num=0
        file_failed=0

        while IFS=',' read -r tx_id category status amount extra; do
            ((line_num++))

            if [[ -n "$extra" || -z "$tx_id" || -z "$category" || ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ || ! "$amount" =~ ^[0-9]+$ ]]; then
                fail "$file line $line_num has invalid CSV data"
                file_failed=1
            fi
        done < "$file"

        if [[ $file_failed -eq 0 ]]; then
            pass "$file checked"
        fi
    done
fi

echo "=== Phase 5: Functional Test ==="

if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    pass "Generated report matches expected output"
else
    fail "Generated report does not match expected output"
fi

if (( failures == 0 )); then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED." >&2
    exit 1
fi
