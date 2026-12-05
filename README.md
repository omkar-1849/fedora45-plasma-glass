# Recustomize Fedora 45 Desktop

A macOS / Liquid Glass-inspired **KDE Plasma 6 (Wayland)** desktop setup for **Fedora 45**. Includes custom KWin window animations, 3D task switchers, floating translucent panels, Dynamic Island, Liquid Glass dock effects, `Darkly` window/widget styling, custom GTK CSS, and a matching Konsole profile.

## Screenshots

| Desktop Overview | Custom Right-Click Menu |
| :---: | :---: |
| ![Desktop Overview](screenshots/Screenshot_20261129_004619.png) | ![Desktop Right-Click Menu](screenshots/Screenshot_20261129_004537.png) |
| *Dynamic Island, Apple Desktop Hero, Liquid Glass Dock, Kickoff & Reversal-dark icons* | *Translucent `org.applemenu` desktop context menu* |

| Konsole (`AppleGlass`) & Darkly Window |
| :---: |
| ![Konsole AppleGlass](screenshots/Screenshot_20261129_004823.png) |
| *`AppleGlass` Konsole profile with Darkly traffic-light buttons & squircle corners* |

---

## What's Customized

### 1. Window Animations, Transitions & Effects ([`config/kwinrc`](config/kwinrc))
Global animation speed is tuned via `AnimationDurationFactor=0.85` in [`config/kdeglobals`](config/kdeglobals).

- **Popups & Open/Close:** `applepopups` (instant blur-on-open with `80ms` close fade), `kwin4_effect_closegenie` (290ms), `glide` (160ms), `sheet` (enabled), `dropclose` (included, disabled by default).
- **Minimize & Window Physics:** `magiclamp` (175ms), `wobblywindows` (`Stiffness=22`, `Drag=86`), `translucency` (`MoveResize=88`), `slide` (`HorizontalGap=40`), `slideback`, `islandminimize` (included, disabled by default).
- **Corners, Blur, Cube & Gestures:** `kwin4_effect_shapecorners` (squircle corners, `Size=20`, `Squircleness=0.65`), `blur` (`BlurStrength=11`, `NoiseStrength=5`), `cube` (MilkyWay skybox), `kwin4_effect_threefinger`, `mouseclick`.

### 2. Task Switcher ([`config/kwinrc`](config/kwinrc) & [`local-share/kwin/tabbox/`](local-share/kwin/tabbox/))
- **Primary (`Alt+Tab`):** `ring3d` — 3D circular ring carousel (`DelayTime=0`).
- **Alternative:** `coverswitch` — 3D coverflow carousel (`DelayTime=40`).
- **Included:** `flipswitch` — 3D flip-stack switcher.

### 3. Panels, Taskbar & Desktop Widgets
- **Bottom Dock (`Panel 2`):** Floating translucent panel (`thickness=70`) with `org.kde.plasma.kickoff`, `org.kde.plasma.icontasks`, [`luisbocanegra.panel.colorizer`](local-share/plasma/plasmoids/luisbocanegra.panel.colorizer/) (`Liquid Glass` preset), [`com.liquidglass.dockfx`](local-share/plasma/plasmoids/com.liquidglass.dockfx/) (hover lift, elastic stretch & neighbor wave), network monitor, system tray, digital clock, and peek-at-desktop.
- **Top Bar (`Panel 32`):** Floating capsule (`thickness=52`) hosting [`com.ifny75.dynamicisland`](local-share/plasma/plasmoids/com.ifny75.dynamicisland/) / [`com.nezeryxs.dynamicisland`](local-share/plasma/plasmoids/com.nezeryxs.dynamicisland/) (clock, media, notifications, downloads, CPU/RAM).
- **Desktop Widgets & Effects:** [`com.apple.desktophero`](local-share/plasma/plasmoids/com.apple.desktophero/) (Sonoma-style hero clock/greeting/stats), [`luisbocanegra.audio.visualizer`](local-share/plasma/plasmoids/luisbocanegra.audio.visualizer/) (CAVA audio visualizer), [`luisbocanegra.desktop.wallpaper.effects`](local-share/plasma/plasmoids/luisbocanegra.desktop.wallpaper.effects/) (active blur & wallpaper effects), and [`com.jaxparrow07.macoswidgets.*`](local-share/plasma/plasmoids/) (`clock-square`, `clock-analog`, `music`, `weather`, `weatherpanel`, `calendar`, `timer`).

### 4. Right-Click Menu & File Manager
- **Desktop Context Menu:** Configured with `org.applemenu` / `org.kde.contextmenu` in [`config/plasma-org.kde.plasma.desktop-appletsrc`](config/plasma-org.kde.plasma.desktop-appletsrc).
- **Dolphin:** Compact/icon sizing, copy/move context menu, hidden menu bar ([`config/dolphinrc`](config/dolphinrc)), and custom **Open in Terminal** action ([`local-share/kio/servicemenus/open-in-terminal.desktop`](local-share/kio/servicemenus/open-in-terminal.desktop)).

### 5. Theme, Icons, GTK, Konsole & Window Rules
- **Plasma Theme:** [`pill-glass`](local-share/plasma/desktoptheme/pill-glass/) (Breeze Dark with translucent pill-shaped floating panels).
- **Widget Style & Window Decorations:** `Darkly` (`darkly` RPM, borderless window frames, traffic-light buttons, `MenuOpacity=54` in [`config/darklyrc`](config/darklyrc)).
- **Icons, Cursor & Fonts:** `Reversal-dark` icons, `Adwaita-Cursor` ([`local-share/icons/Adwaita-Cursor/`](local-share/icons/Adwaita-Cursor/)), `Adwaita Sans` UI font, `Noto Sans Mono` monospace font.
- **GTK 3 & GTK 4:** Dark theme + custom CSS/colors/window decorations in [`config/gtk-3.0/`](config/gtk-3.0/) and [`config/gtk-4.0/`](config/gtk-4.0/).
- **Konsole & Terminal:** `AppleGlass` profile & colorscheme ([`config/konsolerc`](config/konsolerc), [`local-share/konsole/`](local-share/konsole/)), Powerline pill [`starship.toml`](config/starship.toml), custom [`fastfetch`](config/fastfetch/config.jsonc), and `JetBrainsMono` font ([`local-share/fonts/`](local-share/fonts/)).
- **Window Rules:** Server-side native titlebars for `antigravity` and `Chatgpt` ([`config/kwinrulesrc`](config/kwinrulesrc)).
- **Wallpaper:** [`wallpapers/twilight-silk.jpg`](wallpapers/twilight-silk.jpg).

---

## Repository File Map

| Path | Target on System | Purpose |
| :--- | :--- | :--- |
| `config/kwinrc` | `~/.config/kwinrc` | KWin effects, animations, TabBox, Darkly, squircle corners, tiling |
| `config/kwinrulesrc` | `~/.config/kwinrulesrc` | Per-app window titlebar rules (`antigravity`, `Chatgpt`) |
| `config/kdeglobals` | `~/.config/kdeglobals` | Dark color palette, `Darkly` widget style, `Reversal-dark` icons, fonts |
| `config/darklyrc` | `~/.config/darklyrc` | Darkly theme settings (traffic-light buttons, blur, opacity, corner radius) |
| `config/breezerc` | `~/.config/breezerc` | Menu opacity (`82`), shadow size, borderless window decorations |
| `config/kcminputrc` | `~/.config/kcminputrc` | Touchpad natural scroll/factor & `Adwaita-Cursor` |
| `config/kglobalshortcutsrc` | `~/.config/kglobalshortcutsrc` | Global KDE & KWin keyboard shortcuts |
| `config/krunnerrc` | `~/.config/krunnerrc` | Free-floating KRunner / Spotlight launcher |
| `config/kscreenlockerrc` | `~/.config/kscreenlockerrc` | Lock screen wallpaper (`twilight-silk.jpg`) |
| `config/ksplashrc` | `~/.config/ksplashrc` | Disables Plasma splash screen (`Engine=none`) |
| `config/plasmarc` | `~/.config/plasmarc` | Active Plasma theme (`pill-glass`) and wallpaper path |
| `config/plasmashellrc` | `~/.config/plasmashellrc` | Floating panel geometry, opacity, visibility, thickness |
| `config/plasma-org.kde.plasma.desktop-appletsrc` | `~/.config/plasma-org.kde.plasma.desktop-appletsrc` | Full panel/dock layout, widgets, and right-click containment actions |
| `config/panel-colorizer/` | `~/.config/panel-colorizer/` | `Liquid Glass` preset for Panel Colorizer |
| `config/dolphinrc` | `~/.config/dolphinrc` | Dolphin icon sizes, copy/move menu, hidden menubar |
| `config/konsolerc` | `~/.config/konsolerc` | Sets `AppleGlass.profile` as default Konsole profile |
| `config/starship.toml`, `config/fastfetch/` | `~/.config/{starship.toml,fastfetch/}` | Powerline pill Starship prompt & Fedora Fastfetch config |
| `config/gtk-3.0/`, `config/gtk-4.0/` | `~/.config/gtk-{3,4}.0/` | GTK dark mode, `gtk.css`, `colors.css`, `window_decorations.css` |
| `config/fontconfig/`, `config/xsettingsd/` | `~/.config/{fontconfig,xsettingsd}/` | Font rendering (`hintslight`, `rgb`) and XSettings/GTK DPI & theme bridge |
| `config/systemd/user/plasma-plasmashell.service.d/` | `~/.config/systemd/user/plasma-plasmashell.service.d/` | `QT_PLUGIN_PATH` drop-in (`plugins.conf`) so Plasma loads `org.applemenu.so` |
| `local-share/kwin/effects/` | `~/.local/share/kwin/effects/` | Custom JS/QML KWin effects (`applepopups`, `dropclose`, `islandminimize`) |
| `local-share/kwin/tabbox/` | `~/.local/share/kwin/tabbox/` | Custom QML task switchers (`ring3d`, `coverswitch`, `flipswitch`) |
| `local-share/plasma/desktoptheme/pill-glass/` | `~/.local/share/plasma/desktoptheme/pill-glass/` | Custom `pill-glass` Plasma theme SVGs & colors |
| `local-share/plasma/plasmoids/` | `~/.local/share/plasma/plasmoids/` | Dynamic Island (v1 & v2), Desktop Hero, Dock FX, Panel Colorizer, Audio Visualizer, Wallpaper Effects, macOS widgets |
| `local-share/kio/servicemenus/` | `~/.local/share/kio/servicemenus/` | Dolphin `open-in-terminal.desktop` service menu |
| `local-share/konsole/` | `~/.local/share/konsole/` | `AppleGlass.profile` and `AppleGlass.colorscheme` |
| `local-share/fonts/` | `~/.local/share/fonts/` | `JetBrainsMono` font family |
| `local-share/icons/` | `~/.local/share/icons/` | `Adwaita-Cursor` theme & `antigravity-girl-cutout.png` |
| `local-lib64/` | `~/.local/lib64/` | Compiled `org.applemenu.so` desktop right-click menu plugin |
| `system-plugins/` | `/usr/lib64/qt6/plugins/kwin/effects/plugins/` | Prebuilt Fedora 45 x86_64 `.so` effects (`closegenie`, `threefinger`) |
| `src/` | — | C++ source code for `apple-desktop-menu`, `kwin-close-genie`, and `kwin-3finger-gestures` |
| `wallpapers/` | `~/Pictures/Wallpapers/` | `twilight-silk.jpg` |
| `install.sh` | — | Automated backup + restore script |

---

## Installation (Fedora 45 KDE)

1. **Clone the repository:**
   ```bash
   git clone https://github.com/omkar-1849/fedora45-plasma-glass.git
   cd fedora45-plasma-glass
   chmod +x install.sh
   ```

2. **Run the installer** (automatically backs up your current configs to `~/.cache/recustomize-fedora45-backup-*`):
   ```bash
   ./install.sh
   ```
   - Optional flags:
     - `--with-system-plugins` — also installs the prebuilt Fedora 45 `.so` effects (`closegenie`, `threefinger`) to `/usr/lib64/qt6/plugins/kwin/effects/plugins/` (requires `sudo`; ABI-matched to Fedora 45 KWin).
     - `--skip-dnf` — skips installing `darkly`, `kwin-effect-roundcorners`, and `reversal-icon-theme`.

3. **Log out and log back in** (recommended on Wayland) so Plasma, KWin, and GTK reload all themes cleanly.

---

## How to Use & Configure the Plugins

All custom plugins are already bundled in `local-share/` (and `system-plugins/` for C++ KWin effects) and are installed automatically by `install.sh`. After logging back in:

- **Window & Desktop Effects:** Open **System Settings → Window Management → Desktop Effects** to toggle or tune `Apple Popups`, `Close Genie` (requires `--with-system-plugins`), `Magic Lamp`, `Wobbly Windows`, `Desktop Cube`, `Rounded Corners` (`shapecorners`), `Three-Finger` gestures, `Drop Close`, or `Dynamic Island Minimize`.
- **Task Switcher (`Alt+Tab`):** Open **System Settings → Window Management → Task Switcher** — `ring3d` is active for primary switching and `coverswitch` for alternative switching (`flipswitch` is also installed).
- **Dynamic Island & Dock FX:** Both are pre-placed in the top/bottom panels via `plasma-org.kde.plasma.desktop-appletsrc`. Right-click a panel or the desktop → **Enter Edit Mode** to configure `Dynamic Island`, `Liquid Glass Dock FX`, `Apple Desktop Hero`, or add any `macoswidgets.*` widget.
- **Panel Colorizer:** Open **Panel Colorizer** settings in Edit Mode and select the bundled `Liquid Glass` preset (`~/.config/panel-colorizer/presets/`).
- **Konsole & Dolphin:** Konsole opens with the `AppleGlass` profile by default; Dolphin includes the **Open in Terminal** right-click action.
