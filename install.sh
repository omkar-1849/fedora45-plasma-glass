#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.cache/recustomize-fedora45-backup-$(date +%Y%m%d-%H%M%S)"
SKIP_DNF=false
WITH_SYSTEM_PLUGINS=false

for arg in "$@"; do
  case "$arg" in
    --skip-dnf) SKIP_DNF=true ;;
    --with-system-plugins) WITH_SYSTEM_PLUGINS=true ;;
    -h|--help)
      echo "Usage: ./install.sh [--skip-dnf] [--with-system-plugins]"
      echo "  --skip-dnf             Skip installing Fedora RPM dependencies via dnf"
      echo "  --with-system-plugins  Install prebuilt .so KWin effects into /usr/lib64/qt6/plugins/kwin/effects/plugins/"
      exit 0
      ;;
  esac
done

echo "==> Backing up existing configs to $BACKUP_DIR"
mkdir -p "$BACKUP_DIR/config" "$BACKUP_DIR/local-share"
for item in breezerc darklyrc dolphinrc kcminputrc kdeglobals kglobalshortcutsrc konsolerc krunnerrc kscreenlockerrc ksplashrc kwinrc kwinrulesrc plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc starship.toml fastfetch fontconfig gtk-3.0 gtk-4.0 panel-colorizer systemd/user/plasma-plasmashell.service.d xsettingsd; do
  if [ -e "$HOME/.config/$item" ]; then
    mkdir -p "$BACKUP_DIR/config/$(dirname "$item")"
    cp -a "$HOME/.config/$item" "$BACKUP_DIR/config/$(dirname "$item")/"
  fi
done
for item in fonts icons/Adwaita-Cursor kio/servicemenus/open-in-terminal.desktop konsole kwin/effects kwin/tabbox plasma/desktoptheme/pill-glass plasma/plasmoids; do
  if [ -e "$HOME/.local/share/$item" ]; then
    mkdir -p "$BACKUP_DIR/local-share/$(dirname "$item")"
    cp -a "$HOME/.local/share/$item" "$BACKUP_DIR/local-share/$(dirname "$item")/"
  fi
done

if [ "$SKIP_DNF" = false ]; then
  echo "==> Installing Fedora RPM dependencies (darkly, kwin-effect-roundcorners, reversal-icon-theme)"
  sudo dnf install -y darkly kwin-effect-roundcorners reversal-icon-theme
fi

echo "==> Installing wallpaper"
mkdir -p "$HOME/Pictures/Wallpapers"
cp -a "$REPO_DIR/wallpapers/twilight-silk.jpg" "$HOME/Pictures/Wallpapers/"

echo "==> Installing ~/.config files"
mkdir -p "$HOME/.config"
cp -a "$REPO_DIR/config/"* "$HOME/.config/"
sed -i "s|__HOME__|$HOME|g" "$HOME/.config/plasmarc" "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$HOME/.config/kscreenlockerrc" "$HOME/.config/systemd/user/plasma-plasmashell.service.d/plugins.conf"

echo "==> Installing ~/.local/share assets"
mkdir -p "$HOME/.local/share" "$HOME/.icons"
cp -a "$REPO_DIR/local-share/"* "$HOME/.local/share/"
ln -sfn "$HOME/.local/share/icons/Adwaita-Cursor" "$HOME/.icons/Adwaita-Cursor"
if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f "$HOME/.local/share/fonts" || true
fi

echo "==> Installing ~/.local/lib64 plugins (org.applemenu.so)"
mkdir -p "$HOME/.local/lib64"
cp -a "$REPO_DIR/local-lib64/"* "$HOME/.local/lib64/"

if [ "$WITH_SYSTEM_PLUGINS" = true ]; then
  echo "==> Installing prebuilt Fedora 45 KWin C++ effects (requires sudo)"
  sudo cp -a "$REPO_DIR/system-plugins/"*.so /usr/lib64/qt6/plugins/kwin/effects/plugins/
fi

echo "==> Reloading systemd user units, KWin, and Plasma"
systemctl --user daemon-reload || true
if command -v qdbus6 >/dev/null 2>&1; then
  qdbus6 org.kde.KWin /KWin reconfigure || true
fi

echo "Done! Log out and log back in (or run 'kquitapp6 plasmashell && kstart plasmashell') to apply all Plasma/GTK changes."
