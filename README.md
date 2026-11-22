# ARCHNOIR

> A restrained, smoked-glass desktop environment for Arch Linux, powered by the [Niri](https://github.com/YaLTeR/niri) scrollable tiling window manager and a custom [Quickshell](https://quickshell.outfoxxed.me/) Monolith HUD.

![Desktop Overview](assets/screenshots/desktop-overview.png)

---

## ✦ Aesthetic & Philosophy

ARCHNOIR is designed around dark smoked glass surfaces, muted sage and teal accents, Cormorant/Noto typography, and crisp stillness rather than intrusive motion.

- **Monolith Column**: A unified left-rail information deck (Clock, Hardware Telemetry, and Spotify Player) living as transparent layer surfaces beneath active windows.
- **Cinematic Music HUD**: An interactive Spotify widget with dual modes:
  - **Compact Monolith**: Minimal artwork, controls, progress, and a subtle mini audio spectrum.
  - **Expanded Cinematic**: 160px artwork with dynamic ambient halo glow, real-time LRCLIB synchronized lyrics (with auto-scroll & click-to-seek), and a 28-bar PipeWire CAVA spectrum visualizer.
- **Scrollable Tiling**: Driven by Niri's infinite horizontal ribbon workflow.
- **Zero-Friction Audio & Brightness OSDs**: Hardware volume and brightness keys report instant glass feedback via Quickshell IPC.

---

## 📸 Screenshots

| Expanded Cinematic Mode (LRCLIB Lyrics) | Compact Monolith HUD |
|:---:|:---:|
| ![Cinematic Lyrics](assets/screenshots/cinematic-lyrics.png) | ![Compact HUD](assets/screenshots/compact-hud.png) |

---

## 📦 Components & Architecture

### Essential Components
| Component | Implementation | Role |
|:---|:---|:---|
| **Window Manager** | `niri` | Infinite scrollable Wayland tiling compositor |
| **HUD & OSDs** | `quickshell` | Monolith desktop cards & transient OSD feedback |
| **Visualizer** | `cava` (PipeWire) | Real-time audio spectrum analyzer |
| **Lyrics Engine** | `LRCLIB` (Python) | Synchronized lyrics with local disk caching |
| **Application Launcher** | `fuzzel` | Minimal Wayland dmenu replacement |
| **Terminal** | `ghostty` | Fast GPU-accelerated terminal running Fish shell |
| **Shell & Prompt** | `fish` + `starship` | Modern interactive shell with custom prompt |
| **System Info** | `fastfetch` | Boxed hardware and software display |
| **Wallpaper Setter** | `swaybg` + `set-wallpaper` | Fuzzel-driven wallpaper selector with state restore |
| **Notifications** | `mako` | Clean Wayland notification daemon |
| **Clipboard** | `wl-clipboard` + `cliphist` | Wayland clipboard manager |

### Optional Components
| Component | Package | Role |
|:---|:---|:---|
| **Lock Screen** | `gtklock` | Wayland lock screen styled to match ARCHNOIR |
| **Music Streaming** | `spotify` | Desktop music player with MPRIS service |
| **File Manager** | `nautilus` | GNOME file manager with blur window rules |
| **Browser** | `brave-bin` | Privacy-focused browser |

---

## 📂 Repository Structure

```
archnoir/
├── niri/                       # Compositor layout, keybinds, autostart, window rules
│   ├── config.kdl
│   ├── keybinds.kdl
│   ├── window_rules.kdl
│   ├── basicsettings.kdl
│   └── autostart.sh
├── quickshell/                 # ARCHNOIR Monolith HUD & OSDs
│   ├── shell.qml               # Main shell window declarations
│   ├── components/             # Reusable UI widgets
│   │   ├── SpotifyWidget.qml   # Dual-mode music player component
│   │   ├── LyricsView.qml      # LRCLIB synchronized lyrics list & scrolling
│   │   ├── CavaSpectrum.qml    # PipeWire spectrum visualizer (mini & 28-bar)
│   │   ├── GlassPanel.qml      # Smoked glass container
│   │   ├── HudButton.qml       # Transport button component
│   │   └── MetricBar.qml       # Telemetry progress bar
│   ├── services/
│   │   └── cava.conf           # CAVA PipeWire configuration
│   └── styles/
│       └── Theme.qml           # Palette, fonts, and dimensions
├── fuzzel/
│   └── fuzzel.ini              # Obsidian terminal launcher theme
├── ghostty/
│   └── config                  # Ghostty terminal styling
├── fish/
│   ├── config.fish             # Fish shell config & aliases
│   ├── starship.toml           # Starship prompt configuration
│   └── conf.d/                 # Modular fish plugins (auto-ls, clock)
├── fastfetch/
│   ├── config.jsonc            # Boxed system fetch layout
│   └── arch.txt                # Custom ASCII art
├── lockscreen/
│   ├── config.ini              # Lockscreen configuration
│   ├── style.css               # Glass lockscreen theme
│   └── lock.sh                 # Launch wrapper
├── wallpapers/
│   └── lucydark.png            # Default wallpaper
├── scripts/                    # System & HUD helper utilities
│   ├── archnoir-volume         # PipeWire volume control + OSD trigger
│   ├── archnoir-brightness     # Backlight control + OSD trigger
│   ├── archnoir-media          # Spotify MPRIS media controller (play/seek/shuffle/loop)
│   ├── archnoir-lyrics         # LRCLIB lyrics parser & ambient color extractor
│   ├── set-wallpaper           # Interactive Fuzzel wallpaper switcher
│   ├── powermenu               # Shutdown/reboot/lock menu
│   └── ghostty-fastfetch       # Terminal launch wrapper
├── packages/
│   ├── pacman.txt              # Core official Arch dependencies
│   └── aur.txt                 # Optional AUR enhancements
├── assets/
│   └── screenshots/            # Visual documentation
├── install.sh                  # Interactive idempotent installer with auto-backup
└── README.md                   # System documentation
```

---

## ⚡ Installation

### Prerequisites
- Fresh or existing **Arch Linux** installation.
- Working internet connection.
- An AUR helper (`yay` or `paru`) is recommended for optional packages.

### Quick Install

```bash
# Clone the repository
git clone https://github.com/SanjeetAllnight/archnoir.git
cd archnoir

# Run the installer
./install.sh
```

The installer will:
1. Verify system prerequisites.
2. Ask if you want to install core dependencies (`pacman`) and optional packages (`yay`/`paru`).
3. Automatically back up existing configurations to `~/.config/archnoir-backups/`.
4. Deploy all configuration files and helper scripts.
5. Set permissions and default wallpapers.

---

## ⌨️ Keybindings Reference

### Applications & Launchers
| Keybinding | Action |
|:---|:---|
| `Mod + Return` | Open terminal with Fastfetch (`ghostty-fastfetch`) |
| `Alt + Return` | Open clean Ghostty terminal |
| `Mod + Space` | Open application launcher (`fuzzel`) |
| `Mod + P` | Open power menu (`powermenu`) |
| `F1` | Open wallpaper selector (`set-wallpaper`) |
| `Mod + S` | Launch Spotify |
| `Mod + E` | Open file manager (`nautilus`) |
| `Mod + B` | Open web browser (`brave`) |
| `Mod + Q` | Close focused window |
| `Mod + Shift + /` | Show Niri hotkey overlay |

### Navigation & Window Management
| Keybinding | Action |
|:---|:---|
| `Mod + Left` / `Mod + H` | Focus column to the left |
| `Mod + Right` / `Mod + L` | Focus column to the right |
| `Mod + Down` / `Mod + J` | Focus window / workspace below |
| `Mod + Up` / `Mod + K` | Focus window / workspace above |
| `Mod + Ctrl + Left` / `H` | Move column to the left |
| `Mod + Ctrl + Right` / `L`| Move column to the right |
| `Mod + Ctrl + Down` / `J` | Move window down in column |
| `Mod + Ctrl + Up` / `K`   | Move window up in column |
| `Mod + O` | Toggle workspace overview |
| `Mod + Home` / `End` | Focus first / last column |
| `Mod + Shift + Left` / `Right` | Focus monitor left / right |

### Media & Hardware Controls
| Keybinding | Action |
|:---|:---|
| `XF86AudioRaiseVolume` | Volume Up + Quickshell OSD |
| `XF86AudioLowerVolume` | Volume Down + Quickshell OSD |
| `XF86AudioMute` | Toggle Audio Mute + Quickshell OSD |
| `XF86AudioPlay` | Spotify Play / Pause toggle |
| `XF86AudioNext` | Spotify Next Track |
| `XF86AudioPrev` | Spotify Previous Track |
| `XF86MonBrightnessUp` | Brightness Up + Quickshell OSD |
| `XF86MonBrightnessDown` | Brightness Down + Quickshell OSD |

---

## 🎵 Spotify Cinematic HUD Details

The music card in Quickshell connects directly to Spotify via native MPRIS D-Bus interfaces:

- **Expand to Cinematic Mode**: Click the `⤢` button on the top-right of the Spotify card or click the album artwork. You can also trigger it programmatically via:
  ```bash
  qs ipc call archnoir-osd toggleMusicExpand
  ```
- **Synchronized Lyrics**: Powered by [LRCLIB](https://lrclib.net/). Lyrics are parsed and cached locally in `~/.cache/archnoir-lyrics/`.
- **Click to Seek**: Click any line in the lyrics column or anywhere on the seek bar to jump playback immediately.
- **Dynamic Ambient Glow**: The dominant vibrant color of the album art is extracted on the fly and rendered as a soft ambient halo that gently breathes with the track's bass energy.

---

## 🔒 Security & Privacy

This dotfiles repository contains **zero secrets, API keys, private tokens, or generated runtime caches**. All scripts resolve user paths dynamically via `$HOME` and standard XDG specifications.

---

## 📜 License

MIT License © [SanjeetAllnight](https://github.com/SanjeetAllnight)
