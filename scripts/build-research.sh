#!/bin/sh
set -eu

site_dir="${1:?Usage: sh scripts/build-research.sh SITE_OUTPUT_DIR}"
research_dir="$site_dir/research"
export LANDSCAPE_BASE_JSON="$site_dir/data/base.json"
mkdir -p "$research_dir"

for report in docs/*-review-*.md; do
  filename=$(basename "$report" .md)
  title=$(sed -n '1s/^# //p' "$report")
  set --
  if [ "$filename" = "practical-tools-review-2026-12" ] && [ -f "$LANDSCAPE_BASE_JSON" ]; then
    set -- --lua-filter=scripts/field-guide-links.lua
  fi
  {
    printf '%s\n\n' '[Network Automation Landscape](../)'
    # Sibling reports use .md in the repository and .html on the site.
    sed -E 's@\]\(([[:alnum:]_-]+)\.md\)@](\1.html)@g' "$report"
  } | pandoc "$@" --from=gfm --to=html5 --standalone \
      --metadata "pagetitle=$title" --metadata lang=en \
      --variable maxwidth=68em --output "$research_dir/$filename.html"
done
