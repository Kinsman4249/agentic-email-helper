#!/usr/bin/env bash
# One-time setup for agentic-email-helper. Run this yourself; it is
# NOT installed anywhere and agents should never invoke it, since it
# is the only place the raw API key ever passes through your terminal.
#
# What it does:
#   1. Installs the small `agentic-email` CLI to ~/.local/bin
#   2. Stores your SMTP2GO API key in the OS keyring (via secret-tool),
#      or a chmod 600 file if secret-tool isn't available
#   3. Stores your sender/recipient addresses in a plain (non-secret)
#      config file so the CLI script itself stays tiny
#
# All user-space, no root/sudo - safe on an immutable-OS host.

set -euo pipefail

RAW_BASE_URL="https://raw.githubusercontent.com/Kinsman4249/agentic-email-helper/main"
BIN_DIR="$HOME/.local/bin"
CONFIG_DIR="$HOME/.config/agentic-email-helper"
CONFIG_FILE="$CONFIG_DIR/config"
FALLBACK_KEY_FILE="$CONFIG_DIR/api_key"

# When run from a real clone, BASH_SOURCE[0] points at a file on disk and
# bin/agentic-email sits right next to it. When run via `curl | bash`, only
# this script's bytes ever reach the shell - there is no sibling file, so we
# fall back to fetching bin/agentic-email straight from GitHub instead.
SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
LOCAL_CLI_SOURCE="$SCRIPT_DIR/bin/agentic-email"

echo "agentic-email-helper installer"
echo "==============================="

if ! command -v curl >/dev/null 2>&1; then
  echo "error: curl is required but not found on PATH." >&2
  exit 1
fi

# When run via `curl | bash`, this script's own bytes occupy stdin, so a
# plain `read` gets EOF instead of keyboard input. Every `read` below is
# redirected from /dev/tty instead, so prompts work whether the script is
# piped in or run from a local file.
if [ ! -r /dev/tty ]; then
  echo "error: no controlling terminal (/dev/tty) available to read prompts from." >&2
  echo "Download the script and run it directly instead of piping into bash:" >&2
  echo "  curl -fsSL $RAW_BASE_URL/install.sh -o install.sh && bash install.sh" >&2
  exit 1
fi

mkdir -p "$BIN_DIR" "$CONFIG_DIR"

HAVE_KEYCHAIN=0
HAVE_SECRET_TOOL=0
if command -v security >/dev/null 2>&1; then
  HAVE_KEYCHAIN=1
  echo "Found macOS Keychain (security) - the API key will be stored there."
elif command -v secret-tool >/dev/null 2>&1; then
  HAVE_SECRET_TOOL=1
  echo "Found secret-tool - the API key will be stored in your OS keyring."
else
  echo "security and secret-tool not found - falling back to a chmod 600 file under"
  echo "$CONFIG_DIR (plaintext on disk, protected only by file permissions)."
  echo "On macOS, security is built in. On Linux, install libsecret's tools"
  echo "package (e.g. 'libsecret-tools' / 'libsecret') and re-run this installer."
fi
echo

# --- Non-secret config: sender/recipient ---
# shellcheck source=/dev/null
[ -f "$CONFIG_FILE" ] && source "$CONFIG_FILE"

read -r -p "Sender email (must be a verified sender in SMTP2GO) [${FROM_EMAIL:-}]: " input < /dev/tty
FROM_EMAIL="${input:-${FROM_EMAIL:-}}"
: "${FROM_EMAIL:?a sender email is required}"

read -r -p "Sender display name [${FROM_NAME:-Agentic Email Helper}]: " input < /dev/tty
FROM_NAME="${input:-${FROM_NAME:-Agentic Email Helper}}"

# Sane first-run default: your own git identity email, if git knows one and
# no value was already stored from a previous run of this installer.
DEFAULT_TO_EMAIL="${TO_EMAIL:-$(git config --get user.email 2>/dev/null || true)}"
read -r -p "Recipient email (where notifications get sent) [${DEFAULT_TO_EMAIL:-}]: " input < /dev/tty
TO_EMAIL="${input:-${DEFAULT_TO_EMAIL:-}}"
: "${TO_EMAIL:?a recipient email is required}"

cat > "$CONFIG_FILE" <<EOF
FROM_EMAIL="$FROM_EMAIL"
FROM_NAME="$FROM_NAME"
TO_EMAIL="$TO_EMAIL"
EOF
chmod 600 "$CONFIG_FILE"
echo "Wrote $CONFIG_FILE"
echo

# --- Secret: SMTP2GO API key ---
read -r -s -p "SMTP2GO API key (input hidden, leave blank to keep existing): " API_KEY < /dev/tty
echo
if [ -n "$API_KEY" ]; then
  if [ "$HAVE_KEYCHAIN" = "1" ]; then
    security add-generic-password -U \
      -s agentic-email-helper -a api-key \
      -l "SMTP2GO API key (agentic-email-helper)" \
      -w "$API_KEY" >/dev/null
    echo "Stored API key in the macOS Keychain."
    # Clean up any stale fallback copy so there's only one source of truth.
    rm -f "$FALLBACK_KEY_FILE"
  elif [ "$HAVE_SECRET_TOOL" = "1" ]; then
    printf '%s' "$API_KEY" | secret-tool store \
      --label="SMTP2GO API key (agentic-email-helper)" \
      service agentic-email-helper account api-key
    echo "Stored API key in the OS keyring."
    # Clean up any stale fallback copy so there's only one source of truth.
    rm -f "$FALLBACK_KEY_FILE"
  else
    printf '%s' "$API_KEY" > "$FALLBACK_KEY_FILE"
    chmod 600 "$FALLBACK_KEY_FILE"
    echo "Stored API key in $FALLBACK_KEY_FILE (chmod 600)."
  fi
else
  echo "Keeping existing API key (none entered)."
fi
unset API_KEY
echo

# --- Install the CLI script ---
if [ -f "$LOCAL_CLI_SOURCE" ]; then
  cp "$LOCAL_CLI_SOURCE" "$BIN_DIR/agentic-email"
else
  echo "Fetching bin/agentic-email from GitHub (no local copy found next to this script)..."
  curl -fsSL "$RAW_BASE_URL/bin/agentic-email" -o "$BIN_DIR/agentic-email"
fi
chmod +x "$BIN_DIR/agentic-email"
echo "Installed $BIN_DIR/agentic-email"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    echo
    echo "warning: $BIN_DIR is not on your PATH."
    echo "Add this to your shell rc file (~/.bashrc, ~/.zshrc, etc.):"
    echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
    ;;
esac

echo
echo "Done. Test it with:"
echo "  agentic-email \"Test\" \"Hello from agentic-email-helper\""
