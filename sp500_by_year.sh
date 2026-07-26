#!/usr/bin/env bash
# sp500_by_year.sh - Downloads S&P 500 companies CSV and prints sorted by founding year

set -euo pipefail

# Ensure Unix tools are preferred over Windows binaries (e.g. sort)
export PATH="/usr/bin:/bin:$PATH"

# 1. Determine URL (use first argument if provided, otherwise default URL)
URL="${1:-https://raw.githubusercontent.com/datasets/s-and-p-500-companies/refs/heads/main/data/constituents.csv}"

# 2. Download the CSV content
# We try curl first, then fallback to wget. If both fail or output is empty, exit non-zero.
if command -v curl >/dev/null 2>&1; then
    csv_data=$(curl -sL "$URL")
elif command -v wget >/dev/null 2>&1; then
    csv_data=$(wget -qO- "$URL")
else
    echo "Error: Neither curl nor wget is available." >&2
    exit 1
fi

if [ -z "$csv_data" ]; then
    echo "Error: Failed to download CSV or downloaded content is empty." >&2
    exit 1
fi

# 3. Process the CSV pipeline
# - Print the header row
# - Parse CSV fields properly using awk with FPAT to handle quoted commas correctly
# - Extract the leading 4-digit founding year as a sort key
# - Sort by the extracted year (ascending)
# - Format the sorted output back into CSV format
echo "Company,Location,Founded"

echo "$csv_data" | awk -v FPAT='([^,]*)|("[^"]*")' '
    NR > 1 {
        # Extract fields
        company = $2
        location = $5
        founded = $8

        # Extract leading 4-digit year for sorting from the founded field
        # Strip outer quotes first to easily match digits
        clean_founded = founded
        gsub(/^"|"$/, "", clean_founded)
        if (match(clean_founded, /[0-9]{4}/)) {
            year = substr(clean_founded, RSTART, RLENGTH)
        } else {
            year = "9999" # Default year if none found, to sort it last
        }

        # Print year and original columns separated by a tab to preserve fields
        print year "\t" company "\t" location "\t" founded
    }
' | \
sort -t$'\t' -k1,1n -k2,2 | \
awk -F'\t' '
    BEGIN { OFS = "," }
    {
        # Output: Company, Location, Founded (fields 2, 3, and 4)
        print $2, $3, $4
    }
'
