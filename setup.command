#!/bin/bash
# One-time setup for a Mac that backs up drives to the shared Google Drive.
# Double-click this file (or run ./setup.command). Safe to run again.
#
# It installs rclone, signs rclone in to the shared drive, and tests the link.
# Nothing is copied or changed in Google Drive.

set -u
cd "$(dirname "$0")" || exit 1

# Shared drive "Archieved Project Rhaya". Override with: SHARED_DRIVE_ID=... ./setup.command
SHARED_DRIVE_ID="${SHARED_DRIVE_ID:-0AOJxuxyVw803Uk9PVA}"
REMOTE="gdrive"

say()  { printf '\n\033[1m%s\033[0m\n' "$*"; }
fail() { printf '\n\033[31m%s\033[0m\n' "$*"; read -r -p "Press Enter to close." _; exit 1; }

say "1/4  Checking this Mac"
[ "$(uname)" = "Darwin" ] || fail "This setup is for macOS only."

say "2/4  rclone"
if command -v rclone >/dev/null 2>&1; then
  echo "rclone already installed: $(rclone version | head -1)"
else
  command -v brew >/dev/null 2>&1 || fail "Homebrew is missing. Install it from https://brew.sh, then run this again."
  brew install rclone || fail "rclone install failed."
fi

say "3/4  Sign in to Google Drive"
if rclone listremotes | grep -qx "$REMOTE:"; then
  echo "Remote '$REMOTE' already exists."
  read -r -p "Keep it? [Y/n] " keep
  if [[ "$keep" =~ ^[Nn] ]]; then
    rclone config delete "$REMOTE" || fail "Could not remove the old remote."
  fi
fi

if ! rclone listremotes | grep -qx "$REMOTE:"; then
  cat <<'EOF'

rclone needs its own Google OAuth client (Google is retiring rclone's shared one).
Ask the admin for the Client ID and Client secret of the "rclone backup" OAuth client
(Google Cloud Console > APIs & Services > Credentials), or create one:
  - Enable the Google Drive API
  - Credentials > Create credentials > OAuth client ID > Desktop app
Then paste them below. The secret is stored only in ~/.config/rclone/rclone.conf.

EOF
  read -r -p "Client ID: " client_id
  read -r -s -p "Client secret (hidden): " client_secret; echo
  [ -n "$client_id" ] && [ -n "$client_secret" ] || fail "Both values are required."

  echo
  echo "A browser window opens next. Sign in with your agency Google account and click Allow."
  rclone config create "$REMOTE" drive \
    client_id="$client_id" client_secret="$client_secret" \
    scope=drive team_drive="$SHARED_DRIVE_ID" \
    || fail "Sign-in failed. Run setup again."
  unset client_id client_secret
fi

say "4/4  Testing the link"
if rclone lsd "$REMOTE:" ; then
  echo
  printf '\033[32mReady.\033[0m The shared drive top level is listed above.\n'
  echo "Next: double-click backup-project.command to copy a project."
else
  fail "Could not read the shared drive. Check that your account is a member of it, then run setup again."
fi

echo
read -r -p "Press Enter to close." _
