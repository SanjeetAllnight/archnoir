#!/bin/sh

# Ensure user binaries are in PATH
export PATH="$HOME/.local/bin:$PATH"

# Cursor
export XCURSOR_THEME="Bibata-Modern-Classic"
export XCURSOR_SIZE=24
export XCURSOR_PATH="$HOME/.config/niri:$HOME/.icons:$HOME/.local/share/icons:/usr/share/icons"

# CRITICAL ENV (FIXED)
export XDG_CURRENT_DESKTOP=niri
export XDG_SESSION_DESKTOP=niri
export XDG_SESSION_TYPE=wayland
export GTK_USE_PORTAL=1

# Export to DBus (REQUIRED)
dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP &

sh -c 'while ! busctl --user status org.gnome.Mutter.ScreenCast >/dev/null 2>&1; do sleep 0.2; done; pkill -f xdg-desktop-portal-gnome' &

# Wallpaper
"$HOME/.local/bin/set-wallpaper" --restore &

# Notifications
mako &

# Clipboard
wl-paste --watch cliphist store &

# Bar

# Polkit
/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &
# ARCHNOIR QUICKSHELL
# `-n` checks this exact configuration instead of suppressing the HUD when an
# unrelated Quickshell configuration is running.
qs -n -p "$HOME/.config/quickshell/shell.qml" >/tmp/archnoir-quickshell.log 2>&1 &
