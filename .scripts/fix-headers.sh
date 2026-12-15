#!/bin/bash

# Fix headers for files that already have incorrect headers

set -euo pipefail

AUTHOR="Ink Contributors"
COPYRIGHT_HOLDER="Ink Contributors"
YEAR=$(date +%Y)

fix_header() {
    local file="$1"
    local filename=$(basename "$file")
    
    # Detect module from path
    MODULE="Ink"
    
    # Create new header
    cat > "$file.header" << HEADER
//
//  $filename
//  $MODULE
//
//  Created by $AUTHOR, $YEAR.
//
//  Copyright © $YEAR $COPYRIGHT_HOLDER. All rights reserved.
//  Licensed under the MIT License.
//

HEADER
    
    # Remove old header (everything up to first non-comment/blank line)
    awk '
        BEGIN { in_header = 1; blank_count = 0 }
        /^\/\// { if (in_header) next }
        /^[[:space:]]*$/ { 
            if (in_header) {
                blank_count++
                if (blank_count > 1) in_header = 0
                next
            }
        }
        { in_header = 0; print }
    ' "$file" > "$file.tmp"
    
    # Combine new header with content
    cat "$file.header" "$file.tmp" > "$file.new"
    mv "$file.new" "$file"
    rm "$file.header" "$file.tmp"
    
    echo "✓ Fixed $file"
}

for file in Sources/Ink/*.swift Tests/InkTests/*.swift; do
    if [ -f "$file" ]; then
        fix_header "$file"
    fi
done
