#!/usr/bin/env bash
# ARCHNOIR Dotfiles Installer
# Modular installer for Arch Linux & Niri desktop environment

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config/archnoir-backups/backup-$(date +%Y%m%d_%H%M%S)"

DRY_RUN=false
NON_INTERACTIVE=false

for arg in "$@"; do
    case "$arg" in
        --dry-run|--preview) DRY_RUN=true ;;
        -y|--yes) NON_INTERACTIVE=true ;;
    esac
done

log() { printf "[\033[1;34mINFO\033[0m] %s\n" "$*"; }
ok()  { printf "[\033[1;32mOK\033[0m] %s\n" "$*"; }
warn(){ printf "[\033[1;33mWARN\033[0m] %s\n" "$*"; }
err() { printf "[\033[1;31mERR\033[0m] %s\n" "$*"; }

if [ "$EUID" -eq 0 ]; then
    err "Run installer as a standard user, not root."
    exit 1
fi

if ! command -v pacman >/dev/null 2>&1; then
    err "pacman not detected. This configuration targets Arch Linux."
    exit 1
fi

backup_path() {
    local target="$1"
    if [ -e "$target" ] || [ -L "$target" ]; then
        if [ "$DRY_RUN" = true ]; then
            log "[dry-run] Would backup: $target"
            return
        fi
        mkdir -p "$BACKUP_DIR"
        local rel="${target#"$HOME"/}"
        local dest="$BACKUP_DIR/$rel"
        mkdir -p "$(dirname "$dest")"
        cp -a "$target" "$dest"
        log "Backed up: $target -> $dest"
    fi
}

deploy_dir() {
    local src="$1"
    local dst="$2"
    if [ ! -d "$src" ]; then return; fi

    if [ "$DRY_RUN" = true ]; then
        log "[dry-run] Would deploy: $src -> $dst"
        return
    fi

    backup_path "$dst"
    mkdir -p "$(dirname "$dst")"
    rm -rf "$dst"
    cp -r "$src" "$dst"
    ok "Deployed: $dst"
}

deploy_file() {
    local src="$1"
    local dst="$2"
    if [ ! -f "$src" ]; then return; fi

    if [ "$DRY_RUN" = true ]; then
        log "[dry-run] Would deploy file: $src -> $dst"
        return
    fi

    backup_path "$dst"
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    ok "Deployed: $dst"
}

install_packages() {
    local helper=""
    if command -v yay >/dev/null 2>&1; then helper="yay";
    elif command -v paru >/dev/null 2>&1; then helper="paru"; fi

    local pacman_file="$SCRIPT_DIR/packages/pacman.txt"
    if [ -f "$pacman_file" ]; then
        mapfile -t core_pkgs < <(grep -vE '^\s*#|^\s*$' "$pacman_file")
        local missing=()
        for p in "${core_pkgs[@]}"; do
            if ! pacman -Qi "$p" >/dev/null 2>&1; then
                missing+=("$p")
            fi
        done
        if [ ${#missing[@]} -gt 0 ]; then
            log "Missing core packages: ${missing[*]}"
            if [ "$DRY_RUN" = true ]; then
                log "[dry-run] Would install: ${missing[*]}"
            else
                if [ -n "$helper" ]; then
                    "$helper" -S --needed "${missing[@]}"
                else
                    sudo pacman -S --needed "${missing[@]}"
                fi
            fi
        else
            ok "All core packages are already present."
        fi
    fi

    local aur_file="$SCRIPT_DIR/packages/aur.txt"
    if [ -f "$aur_file" ] && [ -n "$helper" ]; then
        mapfile -t aur_pkgs < <(grep -vE '^\s*#|^\s*$' "$aur_file")
        if [ "$NON_INTERACTIVE" = false ]; then
            read -r -p "Install optional packages (${aur_pkgs[*]})? [y/N]: " opt_ans
        else
            opt_ans="n"
        fi
        case "$opt_ans" in
            [yY]*)
                if [ "$DRY_RUN" = true ]; then
                    log "[dry-run] Would install optional: ${aur_pkgs[*]}"
                else
                    "$helper" -S --needed "${aur_pkgs[@]}" || warn "Some optional packages failed to install."
                fi
                ;;
        esac
    fi
}

deploy_all() {
    log "Deploying user configurations..."
    deploy_dir "$SCRIPT_DIR/niri" "$HOME/.config/niri"
    deploy_dir "$SCRIPT_DIR/quickshell" "$HOME/.config/quickshell"
    deploy_dir "$SCRIPT_DIR/fuzzel" "$HOME/.config/fuzzel"
    deploy_dir "$SCRIPT_DIR/ghostty" "$HOME/.config/ghostty"
    deploy_dir "$SCRIPT_DIR/fish" "$HOME/.config/fish"
    deploy_dir "$SCRIPT_DIR/fastfetch" "$HOME/.config/fastfetch"
    deploy_dir "$SCRIPT_DIR/lockscreen" "$HOME/.config/gtklock"

    log "Deploying scripts..."
    mkdir -p "$HOME/.local/bin"
    for s in "$SCRIPT_DIR/scripts/"*; do
        if [ -f "$s" ]; then
            local fname
            fname="$(basename "$s")"
            deploy_file "$s" "$HOME/.local/bin/$fname"
            if [ "$DRY_RUN" = false ]; then
                chmod +x "$HOME/.local/bin/$fname"
            fi
        fi
    done

    log "Deploying wallpaper..."
    mkdir -p "$HOME/Pictures/wallpapers"
    if [ -f "$SCRIPT_DIR/wallpapers/lucydark.png" ]; then
        deploy_file "$SCRIPT_DIR/wallpapers/lucydark.png" "$HOME/Pictures/wallpapers/lucydark.png"
    fi

    if [ "$DRY_RUN" = false ] && [ -f "$HOME/.config/niri/autostart.sh" ]; then
        chmod +x "$HOME/.config/niri/autostart.sh"
    fi

    if [ "$DRY_RUN" = false ] && [ -d "$BACKUP_DIR" ]; then
        ok "Safety backup created at: $BACKUP_DIR"
    fi
}

main() {
    printf "\n=== ARCHNOIR System Installer ===\n\n"
    if [ "$DRY_RUN" = true ]; then
        warn "Running in preview / dry-run mode. No modifications will be made."
    fi

    if [ "$NON_INTERACTIVE" = false ]; then
        read -r -p "Install system packages? [y/N]: " pkg_ans
        case "$pkg_ans" in
            [yY]*) install_packages ;;
        esac
    fi

    deploy_all
    ok "Process completed successfully."
}

main "$@"
