#!/usr/bin/env bash
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

PACKAGES=(
    picom
    ghostty zed emacs librewolf
    flameshot thunar thunar-archive-plugin thunar-volman gvfs
    brightnessctl playerctl fzf dex xss-lock xwallpaper
    pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber libpulse
    networkmanager bluez bluez-utils pavucontrol
    matugen spotify-launcher polkit
    xdg-desktop-portal xdg-desktop-portal-gtk xdg-utils
    noto-fonts noto-fonts-cjk ttf-iosevka-nerd
    git base-devel wget
)

AUR_PACKAGES=(i3lock-color spicetify-cli)
AUR_COMMANDS=(i3lock spicetify)

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Installs missing packages, then symlinks the dotfiles into $HOME.

Options:
  --no-packages, -l   Only link the dotfiles
  --packages-only     Only install packages
  -h, --help          Show this help
EOF
}

is_installed() {
    pacman -Qq "$1" >/dev/null 2>&1 || pacman -Qg "$1" >/dev/null 2>&1
}

install_packages() {
    if ! command -v pacman >/dev/null 2>&1; then
        echo "warning: pacman not found; skipping package installation"
        return
    fi

    local missing=() pkg
    for pkg in "${PACKAGES[@]}"; do
        is_installed "$pkg" || missing+=("$pkg")
    done

    if ((${#missing[@]})); then
        echo "Installing: ${missing[*]}"
        sudo pacman -S --needed --noconfirm "${missing[@]}"
    else
        echo "packages: all installed"
    fi

    local aur_missing=() i
    for i in "${!AUR_PACKAGES[@]}"; do
        pkg="${AUR_PACKAGES[$i]}"
        if ! command -v "${AUR_COMMANDS[$i]}" >/dev/null 2>&1 && ! is_installed "$pkg"; then
            aur_missing+=("$pkg")
        fi
    done

    if ((${#aur_missing[@]})); then
        echo "Installing AUR: ${aur_missing[*]}"
        if command -v paru >/dev/null 2>&1; then
            paru -S --needed --noconfirm "${aur_missing[@]}"
        elif command -v yay >/dev/null 2>&1; then
            yay -S --needed --noconfirm "${aur_missing[@]}"
        else
            echo "warning: install these AUR packages manually: ${aur_missing[*]}"
        fi
    fi
}

link_pkg() {
    local src_dir="$1" dest_dir="$2"
    [ -d "$src_dir" ] || return

    while IFS= read -r -d '' src; do
        rel="${src#"$src_dir"/}"
        target="$dest_dir/$rel"

        if [ -e "$target" ] && [ "$(readlink -f "$target")" = "$(readlink -f "$src")" ]; then
            echo "ok:       $target"
            continue
        fi

        if [ -e "$target" ] || [ -L "$target" ]; then
            backup_rel="${target#"$HOME"/}"
            mkdir -p "$BACKUP/$(dirname "$backup_rel")"
            mv "$target" "$BACKUP/$backup_rel"
            echo "backed up: $target -> $BACKUP/$backup_rel"
        fi

        parent_dir="$(dirname "$target")"
        check_dir="$parent_dir"
        while [ "$check_dir" != "$HOME" ] && [ "$check_dir" != "/" ]; do
            if [ -L "$check_dir" ] && [ ! -e "$check_dir" ]; then
                rm "$check_dir"
            fi
            check_dir="$(dirname "$check_dir")"
        done
        mkdir -p "$parent_dir"
        ln -s "$src" "$target"
        echo "linked:    $target -> $src"
    done < <(find "$src_dir" -type f -print0)
}

link_dotfiles() {
    link_pkg "$DOTFILES/bash" "$HOME"
    link_pkg "$DOTFILES/i3" "$HOME/.config/i3"
    link_pkg "$DOTFILES/i3status" "$HOME/.config/i3status"
    link_pkg "$DOTFILES/i3blocks" "$HOME/.config/i3blocks"
    link_pkg "$DOTFILES/ghostty" "$HOME/.config/ghostty"
    link_pkg "$DOTFILES/emacs" "$HOME/.config/emacs"
    link_pkg "$DOTFILES/scripts" "$HOME/.local/bin"
    link_pkg "$DOTFILES/nimenu" "$HOME/.config/nimenu"
    link_pkg "$DOTFILES/thunar" "$HOME/.config/Thunar"
    link_pkg "$DOTFILES/gtk/gtk-3.0" "$HOME/.config/gtk-3.0"
    link_pkg "$DOTFILES/gtk/gtk-4.0" "$HOME/.config/gtk-4.0"
    link_pkg "$DOTFILES/zed" "$HOME/.config/zed"
    link_pkg "$DOTFILES/spicetify" "$HOME/.config/spicetify"
    link_pkg "$DOTFILES/picom" "$HOME/.config/picom"
    link_pkg "$DOTFILES/flameshot" "$HOME/.config/flameshot"
    link_pkg "$DOTFILES/fastfetch" "$HOME/.config/fastfetch"
    # librewolf/ is linked manually into the profile's chrome/ dir.
    # xorg/ installs to /etc via xorg/install.sh.
}

INSTALL_PACKAGES=1
PACKAGES_ONLY=0

for arg in "$@"; do
    case "$arg" in
        --no-packages|-l) INSTALL_PACKAGES=0 ;;
        --packages-only) PACKAGES_ONLY=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $arg" >&2; usage >&2; exit 1 ;;
    esac
done

if [ "$INSTALL_PACKAGES" -eq 1 ]; then
    install_packages
fi

if [ "$PACKAGES_ONLY" -eq 1 ]; then
    exit 0
fi

link_dotfiles
