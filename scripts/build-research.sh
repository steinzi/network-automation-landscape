#!/bin/sh
set -eu

research_dir="${1:?Usage: sh scripts/build-research.sh SITE_OUTPUT_DIR}/research"
mkdir -p "$research_dir"

for report in docs/*-review-*.md; do
  filename=$(basename "$report" .md)
  title=$(sed -n '1s/^# //p' "$report")
  {
    printf '%s\n\n' '[Network Automation Landscape](../)'
    # Sibling reports use .md in the repository and .html on the site.
    sed -E 's@\]\(([[:alnum:]_-]+)\.md\)@](\1.html)@g' "$report"
  } | pandoc --from=gfm --to=html5 --standalone \
      --metadata "pagetitle=$title" --metadata lang=en \
      --variable maxwidth=68em --output "$research_dir/$filename.html"
done
