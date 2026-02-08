#!/usr/bin/env bash
set -euo pipefail

# sync-from-home.sh
# Syncs only files that already exist in .claude/ from ~/.claude,
# respecting .gitignore files.
#
# Usage:
#   ./sync-from-home.sh [--dry-run]
#
# Options:
#   --dry-run   Show what would be synced without copying

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$HOME/.claude"
DEST_DIR="$SCRIPT_DIR/.claude"

DRY_RUN=false
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=true
fi

if [[ ! -d "$SOURCE_DIR" ]]; then
  echo "Error: Source directory not found: $SOURCE_DIR"
  exit 1
fi

if [[ ! -d "$DEST_DIR" ]]; then
  echo "Error: Destination directory not found: $DEST_DIR"
  exit 1
fi

echo "Syncing from: $SOURCE_DIR"
echo "Syncing to:   $DEST_DIR"
echo ""

# Build list of files to ignore from .gitignore files
is_ignored() {
  local file="$1"
  local file_dir="$(dirname "$file")"

  # Check .gitignore in each parent directory
  local check_dir="$DEST_DIR/$file_dir"
  while [[ "$check_dir" == "$DEST_DIR"* ]]; do
    local gitignore="$check_dir/.gitignore"
    if [[ -f "$gitignore" ]]; then
      local relative_to_gitignore="${file#${check_dir#$DEST_DIR/}}"
      relative_to_gitignore="${relative_to_gitignore#/}"

      while IFS= read -r pattern || [[ -n "$pattern" ]]; do
        [[ -z "$pattern" || "$pattern" == \#* ]] && continue
        # Simple glob matching (handles trailing slash for dirs)
        pattern="${pattern%/}"
        local basename="$(basename "$file")"
        if [[ "$basename" == $pattern || "$relative_to_gitignore" == $pattern* ]]; then
          return 0  # ignored
        fi
      done < "$gitignore"
    fi

    # Move up one directory
    check_dir="$(dirname "$check_dir")"
  done

  return 1  # not ignored
}

# Find all files in destination (excluding .git and .gitignore files themselves)
SYNCED=0
SKIPPED=0

while IFS= read -r -d '' dest_file; do
  # Get path relative to DEST_DIR
  relative_path="${dest_file#$DEST_DIR/}"
  source_file="$SOURCE_DIR/$relative_path"

  # Skip .gitignore files
  if [[ "$(basename "$relative_path")" == ".gitignore" ]]; then
    continue
  fi

  # Check if ignored
  if is_ignored "$relative_path"; then
    ((SKIPPED++)) || true
    if $DRY_RUN; then
      echo "[skip] $relative_path (gitignored)"
    fi
    continue
  fi

  # Check if source exists
  if [[ ! -f "$source_file" ]]; then
    ((SKIPPED++)) || true
    if $DRY_RUN; then
      echo "[skip] $relative_path (not in source)"
    fi
    continue
  fi

  # Sync the file
  if $DRY_RUN; then
    echo "[sync] $relative_path"
  else
    cp "$source_file" "$dest_file"
    echo "Synced: $relative_path"
  fi
  ((SYNCED++)) || true

done < <(find "$DEST_DIR" -type f -not -path "*/.git/*" -print0)

echo ""
if $DRY_RUN; then
  echo "[dry-run] Would sync $SYNCED file(s), skip $SKIPPED file(s)"
else
  echo "Synced $SYNCED file(s), skipped $SKIPPED file(s)"
fi
