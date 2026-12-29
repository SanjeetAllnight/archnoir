"""Publish the HUD's validated Matugen colors to the desktop."""
import colorsys
import os
from pathlib import Path
import re
import signal
import subprocess
import tempfile

config = Path.home() / ".config"


def write(name, text):
    path = (config / name).resolve()
    if path.exists() and path.read_text() == text:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", dir=path.parent, delete=False) as tmp:
        tmp.write(text)
    try:
        if path.exists():
            os.chmod(tmp.name, path.stat().st_mode & 0o777)
        os.replace(tmp.name, path)
    finally:
        Path(tmp.name).unlink(missing_ok=True)
    return True


def reload_terminals():
    # Only signal Ghostty processes that have registered a reload handler.
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid() or (proc / "comm").read_text().strip() != "ghostty":
                continue
            mask = (proc / "status").read_text().split("SigCgt:")[1].split()[0]
            if int(mask, 16) & (1 << (signal.SIGUSR2 - 1)):
                os.kill(int(proc.name), signal.SIGUSR2)
        except (OSError, IndexError):
            continue


def system_accent(hex_color):
    # GNOME exposes a fixed set of accent names to applications.
    rgb = [int(hex_color[i:i+2], 16) / 255 for i in (1, 3, 5)]
    hue, saturation, _ = colorsys.rgb_to_hsv(*rgb)
    if saturation < 0.08:
        return "slate"
    hues = dict(red=0, orange=28, yellow=55, green=120, teal=175,
                blue=218, purple=268, pink=325)
    return min(hues, key=lambda k: abs((hue * 360 - hues[k] + 180) % 360 - 180))


def apply(colors):
    if not all(re.fullmatch(r"#[0-9a-fA-F]{6}", value) for value in colors.values()):
        raise ValueError("Invalid desktop palette")
    accent, secondary, third = colors["primary"], colors["secondary"], colors["tertiary"]
    bg, fg = colors["surface"], colors["on_surface"]
    muted, error = colors["on_surface_variant"], colors["error"]
    panel = colors["surface_container"]
    raised = colors["surface_container_high"]
    selection = colors["primary_container"]
    selected = colors["on_primary_container"]
    ink = colors["on_primary"]

    terminal = f"""background = {bg}
foreground = {fg}
cursor-color = {accent}
cursor-text = {ink}
selection-background = {selection}
selection-foreground = {selected}
palette = 0={panel}
palette = 1={error}
palette = 4={accent}
palette = 5={third}
palette = 6={secondary}
palette = 7={fg}
palette = 8={colors['outline']}
palette = 12={selected}
palette = 13={colors['on_tertiary_container']}
palette = 14={colors['on_secondary_container']}
"""
    ghost_changed = write("ghostty/archnoir.conf", terminal)
    prompt = config / "starship/starship.toml"
    # Replace only the six managed entries, preserving custom prompt edits.
    prompt_text = prompt.read_text()
    header = "[palettes.archnoir]"
    before, marker, after = prompt_text.partition(header)
    if marker:
        table, section, rest = after.partition("\n[")
        entries = dict(panel=raised, text=fg, accent=accent, secondary=secondary,
                       third=third, danger=error)
        for key, value in entries.items():
            table = re.sub(rf'(?m)^{key} = "#[0-9a-fA-F]{{6}}"', f'{key} = "{value}"', table)
        write("starship/starship.toml", before + marker + table + section + rest)
    write("fuzzel/archnoir.ini", f"""[colors]
background={bg[1:]}e6
text={fg[1:]}ff
prompt={accent[1:]}ff
placeholder={muted[1:]}ff
input={fg[1:]}ff
match={accent[1:]}ff
selection={selection[1:]}ff
selection-text={selected[1:]}ff
selection-match={accent[1:]}ff
counter={muted[1:]}ff
border={accent[1:]}99
""")
    mako_changed = write("mako/archnoir.conf", f"""background-color={panel}ee
text-color={fg}
border-color={accent}cc
progress-color=over {selection}

[hidden]
text-color={muted}

[urgency=low]
border-color={secondary}aa

[urgency=normal]
border-color={accent}cc

[urgency=high]
border-color={error}
background-color={raised}f5
""")
    write("niri/archnoir.kdl", f"""overview {{
    backdrop-color "{bg}"
}}
layout {{
    focus-ring {{
        active-color "{accent}"
        inactive-color "{raised}"
    }}
    tab-indicator {{
        active-color "{accent}"
        inactive-color "{secondary}"
    }}
}}
""")
    gtk = f"""@define-color accent_color {accent};
@define-color accent_bg_color {accent};
@define-color accent_fg_color {ink};
@define-color theme_selected_bg_color {accent};
@define-color theme_selected_fg_color {ink};
@define-color theme_bg_color {panel};
@define-color theme_base_color {bg};
@define-color theme_fg_color {fg};
@define-color theme_text_color {fg};
"""
    write("gtk-3.0/archnoir.css", gtk)
    write("gtk-4.0/archnoir.css", f""":root {{
    --accent-color: {accent};
    --accent-bg-color: {accent};
    --accent-fg-color: {ink};
    --window-bg-color: {bg};
    --window-fg-color: {fg};
    --view-bg-color: {bg};
    --view-fg-color: {fg};
    --headerbar-bg-color: {panel};
    --headerbar-fg-color: {fg};
    --popover-bg-color: {raised};
    --popover-fg-color: {fg};
}}
""")
    write("wlogout/archnoir.css", f"""@define-color panel {panel};
@define-color text {fg};
@define-color hover {selection};
@define-color accent {accent};
@define-color secondary {secondary};
@define-color third {third};
@define-color danger {error};
""")
    # Qt's QPalette roles, from WindowText through PlaceholderText.
    roles = [fg, raised, muted, secondary, bg, panel, fg, fg, fg, bg, panel,
             bg, accent, ink, accent, third, raised, fg, raised, fg, muted]
    qt = "[ColorScheme]\n"
    for group in ("active", "inactive", "disabled"):
        values = roles.copy()
        if group == "disabled":
            for i in (0, 6, 8, 12):
                values[i] = colors["outline"]
        qt += group + "_colors=" + ", ".join("#ff" + v[1:] for v in values) + "\n"
    write("qt6ct/colors/archnoir.conf", qt)
    if ghost_changed:
        reload_terminals()
    if mako_changed:
        subprocess.run(["makoctl", "reload"], timeout=4, stdout=subprocess.DEVNULL)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "accent-color",
                    system_accent(accent)], timeout=4, stdout=subprocess.DEVNULL)
