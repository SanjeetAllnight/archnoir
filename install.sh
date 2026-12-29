#!/usr/bin/env bash
# ARCHNOIR Dotfiles Installer
# Modular installer for Arch Linux & Niri desktop environment

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config/archnoir-backups/backup-$(date +%Y%m%d_%H%M%S)-$$"

DRY_RUN=false
NON_INTERACTIVE=false
INSTALL_SDDM=false

for arg in "$@"; do
    case "$arg" in
        --dry-run|--preview) DRY_RUN=true ;;
        --sddm) INSTALL_SDDM=true ;;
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

deploy_file() {
    local src="$1"
    local dst="$2"
    if [ ! -f "$src" ] && [ ! -L "$src" ]; then
        err "Missing $src"
        exit 1
    fi

    if [ "$DRY_RUN" = true ]; then
        log "[dry-run] Would deploy file: $src -> $dst"
        return
    fi

    backup_path "$dst"
    mkdir -p "$(dirname "$dst")"
    if [ -L "$src" ]; then
        cp -PT --remove-destination "$src" "$dst"
        return
    fi
    cp --remove-destination "$src" "$dst"
    if grep -IqF '/home/sanjeet' "$dst" && [ "$HOME" != /home/sanjeet ]; then
        python3 - "$dst" <<'PYTHON'
import os, pathlib, sys
path = pathlib.Path(sys.argv[1])
path.write_bytes(path.read_bytes().replace(b'/home/sanjeet', os.fsencode(os.environ['HOME'])))
PYTHON
    fi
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
            if [[ "$p" == niri ]] && pacman -Qq niri-git &>/dev/null; then continue; fi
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

# Merge tracked files only, preserving unrelated user state such as GTK bookmarks.
deploy_tree() {
    local source="$SCRIPT_DIR/$1" destination="$2" file
    while IFS= read -r -d '' file; do
        deploy_file "$file" "$destination/${file#"$source"/}"
    done < <(find "$source" \( -type f -o -type l \) ! -name '*.pyc' -print0)
}

# Fetch the exact upstream pixel themes before changing any desktop files.
prepare_themes() {
    local revision digest relative file
    revision=$(sed -n '2p' "$SCRIPT_DIR/quickshell-lockscreen/UPSTREAM")
    [[ "$revision" =~ ^[0-9a-f]{40}$ ]] || exit 1
    THEME_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/archnoir/qylock/$revision"
    if [ "$DRY_RUN" = true ]; then
        log "Would fetch and verify Qylock themes at $revision"
        return
    fi
    while read -r digest relative; do
        file="$THEME_CACHE/$relative"
        if [[ -f "$file" && $(sha256sum < "$file") == "$digest  -" ]]; then
            continue
        fi
        mkdir -p "$(dirname "$file")"
        curl -fsSL --retry 3 "https://raw.githubusercontent.com/Darkkal44/qylock/$revision/themes/$relative" -o "$file.part.$$"
        if [[ $(sha256sum < "$file.part.$$") != "$digest  -" ]]; then
            rm -f "$file.part.$$"
            err "Checksum mismatch for $relative"
            exit 1
        fi
        mv -f "$file.part.$$" "$file"
    done < "$SCRIPT_DIR/qylock-assets.sha256"
}

deploy_all() {
    local dir active state digest relative
    local locker="$HOME/.local/share/quickshell-lockscreen"
    prepare_themes
    deploy_tree quickshell-lockscreen "$locker"
    deploy_tree qylock "$HOME/.config/qylock"
    if [ "$DRY_RUN" = false ]; then
        while read -r digest relative; do
            deploy_file "$THEME_CACHE/$relative" "$locker/themes_link/$relative"
        done < "$SCRIPT_DIR/qylock-assets.sha256"
    fi
    deploy_file "$SCRIPT_DIR/state/wallpapers.json" "$HOME/.local/state/archnoir/wallpapers.json"
    for dir in niri quickshell fuzzel ghostty fish fastfetch starship mako matugen \
               gtk-3.0 gtk-4.0 qt6ct environment.d xdg-desktop-portal wlogout \
               bottom btop cava flameshot lazygit pomoru swappy tmux zed; do
        deploy_tree "$dir" "$HOME/.config/$dir"
    done
    deploy_file "$SCRIPT_DIR/starship.toml" "$HOME/.config/starship.toml"
    deploy_tree lockscreen "$HOME/.config/niri-lock"
    deploy_tree home "$HOME"
    deploy_tree scripts "$HOME/.local/bin"
    deploy_tree wallpapers "$HOME/Pictures/wallpapers"
    active=$(<"$SCRIPT_DIR/active-wallpaper.txt")
    state="$HOME/.config/niri/current-wallpaper"
    if [[ "$active" == */* || ! -f "$SCRIPT_DIR/wallpapers/$active" ]]; then
        err "Invalid wallpaper selection"
        exit 1
    fi
    backup_path "$state"
    if [ "$DRY_RUN" = false ]; then
        printf '%s\n' "$HOME/Pictures/wallpapers/$active" > "$state.tmp.$$"
        mv -f "$state.tmp.$$" "$state"
        if [ -d "$BACKUP_DIR" ]; then ok "Safety backup created at: $BACKUP_DIR"; fi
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
    if [ "$INSTALL_SDDM" = true ]; then
        if [ "$DRY_RUN" = true ]; then
            log "Would install six SDDM themes and select Sakura"
        else
            "$HOME/.local/bin/qylock-install-sddm"
        fi
    fi
    ok "Process completed successfully."
}

main "$@"
