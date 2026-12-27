#!/usr/bin/env bash
set -euo pipefail

# Convert a Word document (.docx) into a Markdown essay in priv/essays/
# preserving footnotes, italics, blockquotes, headings, and Works Cited.
#
# Uses local `pandoc` if installed, otherwise automatically falls back to
# the official `pandoc/core` Docker image.
#
# Usage:
#   ./scripts/import-docx.sh path/to/essay.docx
#   ./scripts/import-docx.sh path/to/essay.docx custom-slug

if [ $# -lt 1 ]; then
  echo "Usage: ./scripts/import-docx.sh <path-to-essay.docx> [optional-slug]" >&2
  exit 1
fi

INPUT_PATH="$1"
if [ ! -f "$INPUT_PATH" ]; then
  echo "Error: file not found: $INPUT_PATH" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ESSAYS_DIR="$REPO_ROOT/priv/essays"
mkdir -p "$ESSAYS_DIR"

INPUT_ABS="$(cd "$(dirname "$INPUT_PATH")" && pwd)/$(basename "$INPUT_PATH")"
INPUT_DIR="$(dirname "$INPUT_ABS")"
INPUT_FILE="$(basename "$INPUT_ABS")"
BASE_NAME="${INPUT_FILE%.*}"

if [ $# -ge 2 ]; then
  RAW_SLUG="$2"
else
  RAW_SLUG="$BASE_NAME"
fi

# Generate a clean lowercase URL slug
SLUG="$(printf '%s' "$RAW_SLUG" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')"
if [ -z "$SLUG" ]; then
  SLUG="essay-$(date +%Y-%m-%d)"
fi

OUTPUT_FILE="$ESSAYS_DIR/${SLUG}.md"
if [ -f "$OUTPUT_FILE" ]; then
  echo "Error: destination already exists: $OUTPUT_FILE" >&2
  echo "Pass a different slug as the second argument or remove the existing file first." >&2
  exit 1
fi

TODAY="$(date +%Y-%m-%d)"
TITLE_GUESS="$(printf '%s' "$BASE_NAME" | sed -E 's/[-_]+/ /g; s/  +/ /g')"

echo "Converting '$INPUT_FILE' -> 'priv/essays/${SLUG}.md'..."

TEMP_MD="$(mktemp)"
trap 'rm -f "$TEMP_MD"' EXIT

if command -v pandoc >/dev/null 2>&1; then
  pandoc "$INPUT_ABS" \
    --from=docx \
    --to=markdown-smart+footnotes \
    --wrap=none \
    --output="$TEMP_MD"
elif command -v docker >/dev/null 2>&1; then
  docker run --rm \
    -v "$INPUT_DIR:/in:ro" \
    -v "$(dirname "$TEMP_MD"):/out" \
    pandoc/core:latest \
    "/in/$INPUT_FILE" \
    --from=docx \
    --to=markdown-smart+footnotes \
    --wrap=none \
    --output="/out/$(basename "$TEMP_MD")"
else
  echo "Error: neither 'pandoc' nor 'docker' was found on PATH." >&2
  exit 1
fi

# Write YAML frontmatter + converted Markdown body
cat > "$OUTPUT_FILE" <<EOF
---
title: "${TITLE_GUESS}"
subtitle: ""
course_code: ""
course: ""
term: ""
date: ${TODAY}
citation_style: "Chicago"
tags: []
abstract: ""
draft: true
---

EOF

# Normalize common Word/Pandoc heading variants and strip trailing backslashes
sed -E \
  -e 's/^#+[[:space:]]+Works[[:space:]]+Cited[[:space:]]*$/## Works Cited/I' \
  -e 's/^#+[[:space:]]+Bibliography[[:space:]]*$/## Bibliography/I' \
  -e 's/^#+[[:space:]]+References[[:space:]]*$/## References/I' \
  -e 's/\\$//' \
  "$TEMP_MD" >> "$OUTPUT_FILE"

echo ""
echo "Done! Created: priv/essays/${SLUG}.md"
echo ""
echo "Next steps:"
echo "  1. Open priv/essays/${SLUG}.md and fill in title, course_code, course, term, tags, and abstract."
echo "  2. Preview it locally at http://localhost:4000/essays/${SLUG} (drafts show automatically in dev)."
echo "  3. Set 'draft: false' when you are ready to publish it."
