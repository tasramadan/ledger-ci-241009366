#!/bin/bash

target_dir="${1:-batches}"
maintainer_id="241009366"
high_value_limit=800

if [[ ! -d "$target_dir" ]]; then
    echo "Error: Directory not found: $target_dir" >&2
    exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)

if [[ ${#csv_files[@]} -eq 0 ]]; then
    echo "Error: No CSV files found in $target_dir" >&2
    exit 1
fi

total_transactions=0
approved_volume=0
issues=0
high_value=0

declare -A category_count
declare -A category_approved
declare -A category_issues

for file in "${csv_files[@]}"; do
    while IFS=',' read -r tx_id category status amount; do
        [[ -z "$tx_id" ]] && continue

        ((total_transactions++))
        ((category_count["$category"]++))

        if [[ "$status" == "APPROVED" ]]; then
            ((approved_volume += amount))
            ((category_approved["$category"] += amount))
        else
            ((issues++))
            ((category_issues["$category"]++))
        fi

        if (( amount > high_value_limit )); then
            ((high_value++))
        fi
    done < "$file"
done

echo "# Payment Ledger Audit Report"
echo
echo "-Maintainer ID: $maintainer_id"
echo
echo "-Total Transactions: $total_transactions"
echo
echo "-Approved Volume: \$$approved_volume"
echo
echo "-Flagged or Declined: $issues"
echo
echo "-High-Value Transactions (>$high_value_limit): $high_value"
echo
echo "## Breakdown by Category"
echo

for category in $(printf '%s\n' "${!category_count[@]}" | sort); do
    count=${category_count[$category]}
    approved=${category_approved[$category]:-0}
    category_issue=${category_issues[$category]:-0}

    if (( category_issue > 0 )); then
        label="REVIEW"
    else
        label="CLEAR"
    fi

    echo "-$category: $count transactions (\$$approved approved, $category_issue issues) [$label]"
    echo
done
CARD_NUMBER=4111-2222-3333-4444
