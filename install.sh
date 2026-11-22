#!/usr/bin/env bash
# ==============================================================================
# ARCHNOIR Dotfiles Installer
# A clean, minimal, smoked-glass desktop setup for Arch Linux & Niri
# ==============================================================================

set -euo pipefail

# Visual formatting
BOLD='\033[1m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

info() { printf "${BLUE}[INFO]${NC} %s\n" "$*"; }
success() { printf "${GREEN}[OK]${NC} %s\n" "$*"; }
warn() { printf "${YELLOW}[WARN]${NC} %s\n" "$*"; }
error() { printf "${RED}[ERR]${NC} %s\n" "$*"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config/archnoir-backups/backup-$(date +%Y%m%d_%H%M%S)"

# ------------------------------------------------------------------------------
# Package Lists
# ------------------------------------------------------------------------------
CORE_PKGS=(
    niri
    quickshell
    cava
    fuzzel
    ghostty
    fish
    starship
    fastfetch
    swaybg
    mako
    cliphist
    wl-clipboard
    grim
    pipewire
    wireplumber
    brightnessctl
    python-pillow
    polkit-gnome
    noto-fonts
    ttf-jetbrains-mono-nerd
)

OPTIONAL_PKGS=(
    gtklock
    spotify
    nautilus
    brave-bin
)

# ------------------------------------------------------------------------------
# Functions
# ------------------------------------------------------------------------------
print_banner() {
    printf "\n${BOLD}${GREEN}"
    cat << 'EOF'
     ___    ____  ________  ___   ______  ________
    /   |  / __ \/ ____/ / / / | / / __ \/  _/ __ \
   / /| | / /_/ / /   / /_/ /  |/ / / / // // /_/ /
  / ___ |/ _, _/ /___/ __  / /|  / /_/ // // _, _/ 
 /_/  |_/_/ |_|\____/_/ /_/_/ |_/\____/___/_/ |_|  
EOF
    printf "${NC}\n"
    printf " Personal Arch Linux + Niri + Quickshell Desktop Setup\n\n"
}

check_environment() {
    if [ "$EUID" -eq 0 ]; then
        error "Please run this script as a normal user (not root)."
        exit 1
    fi

    if ! command -v pacman >/dev/null 2>&1; then
        error "pacman was not found. This installer is designed for Arch Linux."
        exit 1
    fi
}

detect_aur_helper() {
    if command -v yay >/dev/null 2>&1; then
        echo "yay"
    elif command -v paru >/dev/null 2>&1; then
        echo "paru"
    else
        echo ""
    fi
}

install_packages() {
    info "Checking core packages..."
    local to_install=()
    for pkg in "${CORE_PKGS[@]}"; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            to_install+=("$pkg")
        fi
    done

    local aur_helper
    aur_helper="$(detect_aur_helper)"

    if [ ${#to_install[@]} -gt 0 ]; then
        info "Installing missing core packages: ${to_install[*]}"
        if [ -n "$aur_helper" ]; then
            "$aur_helper" -S --needed "${to_install[@]}"
        else
            sudo pacman -S --needed "${to_install[@]}"
        fi
        success "Core packages installed."
    else
        success "All core packages are already installed."
    fi

    # Optional packages prompt
    read -r -p "Do you want to install optional packages (gtklock, spotify, nautilus, brave)? [y/N]: " opt_choice
    case "$opt_choice" in
        [yY]|[yY][eE][sS])
            if [ -n "$aur_helper" ]; then
                info "Installing optional packages via $aur_helper..."
                "$aur_helper" -S --needed "${OPTIONAL_PKGS[@]}" || warn "Some optional packages could not be installed."
            else
                warn "AUR helper (yay/paru) not found. Skipping AUR optional packages."
            fi
            ;;
        *)
            info "Skipping optional packages."
            ;;
    esac
}

backup_target() {
    local target="$1"
    if [ -e "$target" ] || [ -L "$target" ]; then
        mkdir -p "$BACKUP_DIR"
        local rel_path="${target#"$HOME"/}"
        local dest="$BACKUP_DIR/$rel_path"
        mkdir -p "$(dirname "$dest")"
        cp -a "$target" "$dest"
        info "Backed up $target -> $dest"
    fi
}

deploy_configs() {
    info "Deploying configurations..."
    mkdir -p "$HOME/.config" "$HOME/.local/bin" "$HOME/Pictures/wallpapers"

    local configs=(
        "niri"
        "quickshell"
        "fuzzel"
        "ghostty"
        "fish"
        "starship"
        "fastfetch"
        "gtklock"
    )

    for cfg in "${configs[@]}"; do
        local src="$SCRIPT_DIR/config/$cfg"
        local dst="$HOME/.config/$cfg"

        if [ -d "$src" ]; then
            backup_target "$dst"
            rm -rf "$dst"
            cp -r "$src" "$dst"
            success "Deployed ~/.config/$cfg"
        fi
    done

    # Deploy helper scripts
    info "Deploying helper binaries to ~/.local/bin..."
    for bin in "$SCRIPT_DIR/bin/"*; do
        if [ -f "$bin" ]; then
            local name
            name="$(basename "$bin")"
            local dst="$HOME/.local/bin/$name"
            backup_target "$dst"
            cp "$bin" "$dst"
            chmod +x "$dst"
            success "Deployed ~/.local/bin/$name"
        fi
    done

    # Ensure niri autostart is executable
    if [ -f "$HOME/.config/niri/autostart.sh" ]; then
        chmod +x "$HOME/.config/niri/autostart.sh"
    fi

    # Deploy default wallpaper
    if [ -f "$SCRIPT_DIR/assets/wallpapers/lucydark.png" ]; then
        local wall_dst="$HOME/Pictures/wallpapers/lucydark.png"
        if [ ! -f "$wall_dst" ]; then
            cp "$SCRIPT_DIR/assets/wallpapers/lucydark.png" "$wall_dst"
            success "Copied default wallpaper to ~/Pictures/wallpapers/lucydark.png"
        fi
        # Set current wallpaper pointer if missing
        mkdir -p "$HOME/.config/niri"
        if [ ! -f "$HOME/.config/niri/current-wallpaper" ]; then
            echo "$wall_dst" > "$HOME/.config/niri/current-wallpaper"
        fi
    fi

    if [ -d "$BACKUP_DIR" ]; then
        success "Previous configurations safely archived in: $BACKUP_DIR"
    fi
}

finish_message() {
    printf "\n${GREEN}${BOLD}ARCHNOIR installation completed successfully!${NC}\n\n"
    printf "Next steps:\n"
    printf "  1. Launch or reload Niri (Mod+Shift+E to exit or log in from greetd/sddm).\n"
    printf "  2. Quickshell ARCHNOIR HUD will start automatically.\n"
    printf "  3. Press ${BOLD}F1${NC} to select a wallpaper with Fuzzel.\n"
    printf "  4. Press ${BOLD}Mod+Return${NC} for Ghostty terminal.\n"
    printf "  5. Press ${BOLD}Mod+Space${NC} for Fuzzel application launcher.\n"
    printf "  6. Click the Spotify HUD widget to open Expanded Cinematic Mode.\n\n"
}

# ------------------------------------------------------------------------------
# Entry Point
# ------------------------------------------------------------------------------
main() {
    print_banner
    check_environment

    echo "This script will deploy the ARCHNOIR dotfiles to your system."
    echo "Existing configuration files will be automatically backed up."
    echo ""
    read -r -p "Proceed with installation? [y/N]: " confirm
    case "$confirm" in
        [yY]|[yY][eE][sS])
            ;;
        *)
            warn "Installation aborted by user."
            exit 0
            ;;
    esac

    read -r -p "Install packages now? [y/N]: " install_pkgs_choice
    case "$install_pkgs_choice" in
        [yY]|[yY][eE][sS])
            install_packages
            ;;
        *)
            info "Skipping package installation."
            ;;
    esac

    deploy_configs
    finish_message
}

main "$@"
