![Archnoir — Arch Linux, Niri and Quickshell](assets/showcase/archnoir.png)

<p align="center">
  <a href="#gallery">Gallery</a> &nbsp; · &nbsp;
  <a href="#the-cats">The cats</a> &nbsp; · &nbsp;
  <a href="#install">Install</a> &nbsp; · &nbsp;
  <a href="#shortcuts">Shortcuts</a> &nbsp; · &nbsp;
  <a href="#inside-archnoir">Inside Archnoir</a>
</p>

**Archnoir** is my Arch Linux desktop built around [Niri](https://github.com/YaLTeR/niri) and [Quickshell](https://quickshell.outfoxxed.me/). A frosted clock and quick controls sit on the left. The rest belongs to the wallpaper and three wandering pixel cats.

[![Autumn forest with the Monolith clock, quick controls and three cats](assets/showcase/autumn.webp)](assets/showcase/autumn.webp)

## Gallery

Press **F1** to choose a wallpaper or click the dot beside **ARCHNOIR** to revisit a recent palette. Matugen samples the image and Quickshell carries the colors through to the terminal, launcher, notifications and window accents.

| [Moonlit forest](wallpapers/78425.jpg) · `#C6BFFF` | [Green room](wallpapers/forestgirl.png) · `#93D5AA` |
|:---:|:---:|
| [![Moonlit treehouse and lavender controls](assets/showcase/night.webp)](assets/showcase/night.webp) | [![Fuzzel with a mint selection against a green room](assets/showcase/grove.webp)](assets/showcase/grove.webp) |
| [Winter](wallpapers/forest_dark_winter.jpg) · `#C1C1FF` | [Autumn](wallpapers/387367.jpg) · `#FFB4A8` |
| [![Recent wallpapers with thumbnail and swatches](assets/showcase/winter.webp)](assets/showcase/winter.webp) | [![Coral accents against red foliage](assets/showcase/autumn.webp)](assets/showcase/autumn.webp) |

*Open a screenshot for the full 1920 × 1080 view. Captured in an isolated Niri session with sample connection labels and slider values.*

## The cats

![A tuxedo cat reaches for a Mako notification](assets/showcase/cat.gif)

The tuxedo cat paws at notifications. The ginger cat sways by the clock when music plays, and the silver cat paces when the CPU gets busy. Leave them alone and they chase fireflies before settling down for a nap.

[Sprite artwork](quickshell/CatSprite.qml) · [Movement](quickshell/DesktopCat.qml) · [System activity](quickshell/CatActivity.qml) · [Fireflies](quickshell/Firefly.qml)

## Install

This snapshot uses Niri 26.04 and Quickshell 0.3.2. Review [install.sh](install.sh) and the [package lists](packages/) first. The first installer command previews changes. The second installs the desktop and sets Sakura as the SDDM login theme. **Omit `--sddm` to keep your existing login screen.**

On a fresh Arch installation, install Git and an AUR helper such as yay or paru. Run as your regular user with internet access.

```sh
git clone https://github.com/SanjeetAllnight/archnoir.git
cd archnoir
./install.sh --dry-run --yes --sddm
./install.sh --sddm
```

Accept the desktop package prompts. The installer merges files, adjusts home paths, backs up replaced user files under `~/.config/archnoir-backups` and restores the selected wallpaper and recent palettes. Use `--yes` for files only when dependencies are installed. The optional `--sddm` step uses sudo to install all six pixel themes and select Sakura in `/etc/sddm.conf.d/90-qylock.conf`. It replaces matching system theme files. Omit it to configure just the desktop and session locker.

The modified [Qylock](https://github.com/Darkkal44/qylock) wrapper uses the gtklock PAM service. The installer downloads the six theme directories from the revision in `quickshell-lockscreen/UPSTREAM` and verifies each file against `qylock-assets.sha256`. Super+Alt+L locks the session. Super+Alt+R toggles recording on eDP-1. Change the output in `~/.local/bin/lucid-record` for different hardware.

On a fresh machine using SDDM, enable the services and reboot into Niri. Review `system/keyd/katana.conf` for your keyboard before installing the optional hardware mappings.

```sh
sudo systemctl enable NetworkManager bluetooth sddm
```

The desktop installer uses the current packages from Arch and the AUR. The full native and foreign package lists and recorded versions in `packages/` are for rebuilding additional applications. Keep private data, login credentials, browser profiles and AI models in a separate backup.

## Shortcuts

| Keys | Action |
|---|---|
| `Super + Return` | Open Ghostty with Fastfetch and Fish |
| `Super + Space` | Launch an application with Fuzzel |
| `F1` | Choose a wallpaper from `~/Pictures/wallpapers` |
| `Super + O` | Toggle the workspace overview |
| `Super + H / L` | Focus the previous or next column |
| `Super + ↑ / ↓` | Switch workspaces |
| `Super + Alt + L` | Lock with Qylock |
| `Super + Alt + R` | Start or stop recording |
| `Super + Shift + /` | Show the Niri shortcuts overlay |

[All keyboard bindings](niri/keybinds.kdl)

## Inside Archnoir

| Area | Where to start |
|---|---|
| Desktop | [Clock and overlays](quickshell/shell.qml) · [Frosted panels](quickshell/GlassPanel.qml) · [80% window opacity](niri/window_rules.kdl) |
| Quick controls | [Volume and brightness](quickshell/QuickControls.qml) · [Wi-Fi and Bluetooth](quickshell/ConnectionMenu.qml) |
| Wallpaper | [Setter](scripts/set-wallpaper) · [Palette](quickshell/WallpaperPalette.qml) · [History](quickshell/wallpaper_history.py) · [Application colors](quickshell/desktop_palette.py) |
| Terminal | [Ghostty](ghostty/) · [Fish](fish/) · [Starship](starship/) · [Fastfetch](fastfetch/) |
| Session | [Autostart](niri/autostart.sh) · [Fuzzel](fuzzel/) · [Mako](mako/) · [Qylock](scripts/qylock) |

Maintained by [SanjeetAllnight](https://github.com/SanjeetAllnight). Archnoir configuration is MIT licensed. The [Qylock wrapper](quickshell-lockscreen/LICENSE) and third-party artwork retain their respective licenses.
