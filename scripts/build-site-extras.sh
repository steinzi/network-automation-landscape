#!/bin/sh
set -eu

site_dir="${1:?Usage: sh scripts/build-site-extras.sh SITE_OUTPUT_DIR}"
sh scripts/build-research.sh "$site_dir"

# Insert site navigation after Landscape2's inline catalog and before
# its application starts. Keep repeated builds of the same output idempotent.
if ! grep -q 'id="site-navigation"' "$site_dir/index.html"; then
  temp_index=$(mktemp "$site_dir/.index.XXXXXX")
  trap 'rm -f "$temp_index"' EXIT
  awk '
    /<\/head>/ {
      print "<script id=\"site-navigation\">"
      while ((getline line < "scripts/site-navigation.js") > 0) print line
      print "</script>"
      inserted = 1
    }
    { print }
    END { if (!inserted) exit 1 }
  ' "$site_dir/index.html" > "$temp_index"
  chmod 644 "$temp_index"
  mv "$temp_index" "$site_dir/index.html"
fi
