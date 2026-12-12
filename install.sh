#!/usr/bin/env bash
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

PACKAGES=(
    sway swaybg swayidle swaylock waybar mako wofi
    grim slurp wl-clipboard kanshi wlr-randr
    xdg-desktop-portal-wlr polkit-gnome
    qt5-wayland qt6-wayland xwayland
    ghostty zed emacs librewolf
    thunar thunar-archive-plugin thunar-volman gvfs
    brightnessctl playerctl fzf
    pipewire pipewire-pulse pipewire-alsa pipewire-jack wireplumber libpulse
    networkmanager network-manager-applet bluez bluez-utils pavucontrol
    matugen spotify-launcher polkit
    xdg-desktop-portal xdg-desktop-portal-gtk xdg-utils
    noto-fonts noto-fonts-cjk ttf-iosevka-nerd
    zsh capitaine-cursors papirus-icon-theme
    git base-devel wget
)

AUR_PACKAGES=(spicetify-cli papirus-folders)
AUR_COMMANDS=(spicetify papirus-folders)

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

setup_zsh() {
    command -v git >/dev/null 2>&1 || {
        echo "warning: git not found; skipping oh-my-zsh/plugin setup"
        return
    }

    local zsh_dir="$HOME/.oh-my-zsh"
    if [ ! -d "$zsh_dir" ]; then
        git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$zsh_dir"
    fi

    local plugin
    for plugin in zsh-autosuggestions zsh-completions zsh-syntax-highlighting; do
        [ -d "$zsh_dir/custom/plugins/$plugin" ] ||
            git clone --depth=1 "https://github.com/zsh-users/$plugin.git" \
                "$zsh_dir/custom/plugins/$plugin"
    done

    [ -d "$zsh_dir/custom/themes/powerlevel10k" ] ||
        git clone --depth=1 https://github.com/romkatv/powerlevel10k.git \
            "$zsh_dir/custom/themes/powerlevel10k"
}

set_papirus_color() {
    command -v papirus-folders >/dev/null 2>&1 || return

    local theme
    for theme in Papirus Papirus-Dark; do
        [ -d "/usr/share/icons/$theme" ] || continue
        sudo papirus-folders -C teal --theme "$theme" >/dev/null
        echo "papirus:  $theme folders -> teal"
    done
}

link_file() {
    local src="$1" target="$2"

    if [ -e "$target" ] && [ "$(readlink -f "$target")" = "$(readlink -f "$src")" ]; then
        echo "ok:       $target"
        return
    fi

    if [ -e "$target" ] || [ -L "$target" ]; then
        local backup_rel="${target#"$HOME"/}"
        mkdir -p "$BACKUP/$(dirname "$backup_rel")"
        mv "$target" "$BACKUP/$backup_rel"
        echo "backed up: $target -> $BACKUP/$backup_rel"
    fi

    local parent_dir check_dir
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
}

link_pkg() {
    local src_dir="$1" dest_dir="$2"
    [ -d "$src_dir" ] || return

    while IFS= read -r -d '' src; do
        link_file "$src" "$dest_dir/${src#"$src_dir"/}"
    done < <(find "$src_dir" -type f -print0)
}

link_dotfiles() {
    link_pkg "$DOTFILES/bash" "$HOME"
    link_pkg "$DOTFILES/zsh" "$HOME"
    # Kept for XWayland apps that still read the X cursor resource.
    link_file "$DOTFILES/xorg/.Xresources" "$HOME/.Xresources"
    link_pkg "$DOTFILES/sway" "$HOME/.config/sway"
    link_pkg "$DOTFILES/waybar" "$HOME/.config/waybar"
    link_pkg "$DOTFILES/wofi" "$HOME/.config/wofi"
    link_pkg "$DOTFILES/mako" "$HOME/.config/mako"
    link_pkg "$DOTFILES/swaylock" "$HOME/.config/swaylock"
    link_pkg "$DOTFILES/ghostty" "$HOME/.config/ghostty"
    link_pkg "$DOTFILES/emacs" "$HOME/.config/emacs"
    link_pkg "$DOTFILES/scripts" "$HOME/.local/bin"
    link_pkg "$DOTFILES/nimenu" "$HOME/.config/nimenu"
    link_pkg "$DOTFILES/thunar" "$HOME/.config/Thunar"
    link_pkg "$DOTFILES/xfce4" "$HOME/.config/xfce4"
    link_pkg "$DOTFILES/icons/TealClay" "$HOME/.local/share/icons/TealClay"
    link_pkg "$DOTFILES/gtk/gtk-3.0" "$HOME/.config/gtk-3.0"
    link_pkg "$DOTFILES/gtk/gtk-4.0" "$HOME/.config/gtk-4.0"
    link_pkg "$DOTFILES/zed" "$HOME/.config/zed"
    link_pkg "$DOTFILES/spicetify" "$HOME/.config/spicetify"
    link_pkg "$DOTFILES/fastfetch" "$HOME/.config/fastfetch"
    # librewolf/ is linked manually into the profile's chrome/ dir.
    # Legacy i3/X11 configs stay in the repo but are not linked on this branch.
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
    setup_zsh
    set_papirus_color
fi

if [ "$PACKAGES_ONLY" -eq 1 ]; then
    exit 0
fi

link_dotfiles
