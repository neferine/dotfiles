#!/usr/bin/env bash
# Install the tracked Xorg snippets into the system config directory.
#
# The normal dotfiles install.sh only links files into $HOME; Xorg does not
# read InputClass sections from there, so this separate script handles the
# root-owned files in xorg/etc/.
#
# Usage:
#   ./xorg/install.sh              install (sudo)
#   ./xorg/install.sh --uninstall  remove (sudo)
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$DOTFILES/xorg/etc/X11/xorg.conf.d/30-mouse.conf"
DEST="/etc/X11/xorg.conf.d/30-mouse.conf"

if [ ! -f "$SRC" ]; then
    echo "error: missing $SRC" >&2
    exit 1
fi

case "${1:-}" in
    ""|--install)
        sudo install -Dm644 "$SRC" "$DEST"
        echo "installed: $DEST"
        echo "Restart X (log out of ly, or reboot) for the pointer settings to apply."
        ;;
    --uninstall)
        sudo rm -f "$DEST"
        echo "removed: $DEST"
        echo "Restart X (log out of ly, or reboot) to fall back to the defaults."
        ;;
    -h|--help)
        sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
        ;;
    *)
        echo "usage: $0 [--install|--uninstall]" >&2
        exit 2
        ;;
esac
