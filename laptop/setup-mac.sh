#!/bin/bash
# Set up a Mac for nedbot work. Safe to re-run: it skips what is already there.
#   bash laptop/setup-mac.sh
set -euo pipefail

REPO_URL="https://github.com/thened/nedbot-site.git"
REPO_DIR="${NEDBOT_DIR:-$HOME/nedbot-site}"
KEY="$HOME/.ssh/nedbot_laptop"

say() { printf '\n== %s\n' "$*"; }

if [ "$(uname -s)" != "Darwin" ]; then
  echo "This script is for macOS." >&2
  exit 1
fi

# Homebrew's installer needs your password, so it is left for you to run.
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"
if ! command -v brew >/dev/null; then
  echo "Install Homebrew first (https://brew.sh), then run this again." >&2
  exit 1
fi

say "Command-line tools"
for f in git gh python cloudflared powershell; do
  brew list --formula "$f" >/dev/null 2>&1 || brew install "$f"
done

say "Apps"
for c in claude claude-code obs tailscale-app; do
  brew list --cask "$c" >/dev/null 2>&1 || brew install --cask "$c" ||
    echo "Could not install $c (already installed another way?). Carrying on."
done

say "Repository"
if [ -d "$REPO_DIR/.git" ]; then
  echo "Already at $REPO_DIR"
else
  git clone "$REPO_URL" "$REPO_DIR"
fi

say "SSH key for this laptop"
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if [ -f "$KEY" ]; then
  echo "Already at $KEY"
else
  ssh-keygen -t ed25519 -f "$KEY" -C "nedbot-laptop"
fi

say "Done. Left for you:"
cat <<NEXT
1. Sign in: open Claude, open Tailscale, and run: gh auth login
2. To deploy from here, add this line to ~/.ssh/authorized_keys on the droplet,
   from the machine that already has access:
   $(cat "$KEY.pub")
3. Preview the site:  cd "$REPO_DIR" && python3 -m http.server 8080
4. Work with Claude:  cd "$REPO_DIR" && claude
5. Backup gateway:    bash "$REPO_DIR/laptop/gateway.sh"
NEXT
