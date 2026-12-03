#!/bin/bash
# Copy one project folder from a drive to the shared Google Drive, then verify it.
# Double-click this file (or run ./backup-project.command). Safe to run again:
# running it twice on the same project resumes and only copies what is missing.
#
# Uses only `rclone copy` and `rclone check`. Never sync, move or delete, and the
# source drive is only read.
#
# Skip the questions with environment variables, e.g.
#   SRC="/Volumes/2 Tera Blac/Megim" YEAR=2022 NAME=MEGIM ./backup-project.command
# Add DRY_RUN=1 to only show what would be copied.

set -u
cd "$(dirname "$0")" || exit 1
REMOTE="gdrive"
LOGDIR="$PWD/logs"
mkdir -p "$LOGDIR"

say()  { printf '\n\033[1m%s\033[0m\n' "$*"; }
fail() { printf '\n\033[31m%s\033[0m\n' "$*"; read -r -p "Press Enter to close." _; exit 1; }

command -v rclone >/dev/null 2>&1 || fail "rclone is not installed. Run setup.command first."
rclone listremotes | grep -qx "$REMOTE:" || fail "Not signed in to Google Drive. Run setup.command first."

# --- 1. Source folder -------------------------------------------------------
if [ -z "${SRC:-}" ]; then
  say "Which drive?"
  vols=()
  while IFS= read -r v; do vols+=("$v"); done < <(find /Volumes -mindepth 1 -maxdepth 1 -type d ! -name "Macintosh HD" 2>/dev/null | sort)
  [ ${#vols[@]} -gt 0 ] || fail "No external drive found under /Volumes. Plug it in and run again."
  for i in "${!vols[@]}"; do
    size=$(df -h "${vols[$i]}" 2>/dev/null | awk 'NR==2{print $2" total, "$3" used"}')
    printf '  %d) %s  (%s)\n' "$((i+1))" "$(basename "${vols[$i]}")" "$size"
  done
  read -r -p "Choose: " n
  [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le ${#vols[@]} ] || fail "Not a valid choice."
  vol="${vols[$((n-1))]}"

  say "Which folder on $(basename "$vol")?"
  dirs=()
  while IFS= read -r d; do dirs+=("$d"); done < <(find "$vol" -mindepth 1 -maxdepth 1 -type d ! -name '.*' ! -name '$RECYCLE.BIN' ! -name 'System Volume Information' 2>/dev/null | sort)
  [ ${#dirs[@]} -gt 0 ] || fail "No folders on that drive."
  for i in "${!dirs[@]}"; do printf '  %d) %s\n' "$((i+1))" "$(basename "${dirs[$i]}")"; done
  read -r -p "Choose: " n
  [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le ${#dirs[@]} ] || fail "Not a valid choice."
  SRC="${dirs[$((n-1))]}"
fi
[ -d "$SRC" ] || fail "Folder not found: $SRC"

# --- 2. Destination ---------------------------------------------------------
if [ -z "${YEAR:-}" ]; then
  read -r -p "Project year (folder in Drive, e.g. 2022): " YEAR
fi
[[ "$YEAR" =~ ^[0-9]{4}$ ]] || fail "Year must be four digits, like 2022."
if [ -z "${NAME:-}" ]; then
  default_name=$(basename "$SRC" | tr '[:lower:]' '[:upper:]')
  read -r -p "Project name in Drive [$default_name]: " NAME
  NAME="${NAME:-$default_name}"
fi
[ -n "$NAME" ] || fail "Project name is empty."
DEST="$REMOTE:$YEAR/$NAME/_TO SORT"
slug=$(printf '%s' "$NAME" | tr -c 'A-Za-z0-9\n' '-' | tr '[:upper:]' '[:lower:]')
LOG="$LOGDIR/$slug-copy.log"
CHECK="$LOGDIR/$slug-check.txt"

say "Plan"
echo "  From: $SRC"
echo "  To:   $DEST"
echo "  Log:  $LOG"

say "Measuring what will be copied (read-only)"
rclone size "$SRC" --exclude-from excludes.txt || fail "Could not read the source."

if [ "${DRY_RUN:-0}" = "1" ]; then
  say "Dry run: nothing is copied"
  rclone copy "$SRC" "$DEST" --exclude-from excludes.txt --dry-run -v
  read -r -p "Press Enter to close." _; exit 0
fi

read -r -p $'\nStart copying? Keep the Mac awake and the drive plugged in. [y/N] ' go
[[ "$go" =~ ^[Yy] ]] || { echo "Cancelled. Nothing was copied."; exit 0; }

# --- 3. Copy ----------------------------------------------------------------
say "Copying (rerun this script to resume; it stops by itself at Google's daily upload limit)"
caffeinate -i rclone copy "$SRC" "$DEST" \
  --exclude-from excludes.txt \
  --transfers 4 --drive-chunk-size 256M --drive-stop-on-upload-limit \
  --progress --stats 30s \
  --log-file "$LOG" --log-level INFO
copy_rc=$?
[ $copy_rc -eq 0 ] || fail "Copy stopped (code $copy_rc). See $LOG. Run this script again to resume."

# --- 4. Verify --------------------------------------------------------------
say "Verifying (compares checksums, nothing is changed)"
echo "Source:"; rclone size "$SRC" --exclude-from excludes.txt
echo "Drive:";  rclone size "$DEST"
if rclone check "$SRC" "$DEST" --exclude-from excludes.txt --one-way --combined "$CHECK"; then
  printf '\n\033[32mVERIFIED: 0 differences.\033[0m\n'
else
  fail "Differences found. See $CHECK (lines starting with - or * need attention). Run this script again."
fi

cat <<EOF

Done. Next:
  1. A second person opens 5+ files from $DEST, including the largest.
  2. The owner sorts _TO SORT into 01_ASSET / 02_WORKING FILE / 03_OUTPUT in Drive.
  3. Upload these to 00_INFO in the shared drive and add a row to the backup log:
       $LOG
       $CHECK
  Do not wipe the source drive yet.
EOF
read -r -p $'\nPress Enter to close.' _
