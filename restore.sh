#!/usr/bin/env bash
# Restore niri + DankMaterialShell (DMS) preferences on a fresh/rebuilt machine.
#
#   git clone https://github.com/jhnhnsn/niri-config.git ~/niri-config
#   cd ~/niri-config && ./restore.sh
#
# Safe to re-run: it backs up anything it overwrites to <path>.bak.<timestamp>.
# It does NOT touch per-machine files (dms/outputs.kdl, local.kdl) if you already
# have them — they are intentionally not tracked in this repo.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y-%m-%d_%H-%M-%S)"
NIRI_DST="$HOME/.config/niri"
DMS_DST="$HOME/.config/DankMaterialShell"

backup() { [ -e "$1" ] && cp -a "$1" "$1.bak.$STAMP" && echo "  backed up $1 -> $1.bak.$STAMP" || true; }

echo "==> Restoring niri config to $NIRI_DST"
mkdir -p "$NIRI_DST/dms"
backup "$NIRI_DST/config.kdl"
cp "$REPO_DIR/niri/config.kdl" "$NIRI_DST/config.kdl"
for f in "$REPO_DIR"/niri/dms/*.kdl; do
  name="$(basename "$f")"
  backup "$NIRI_DST/dms/$name"
  cp "$f" "$NIRI_DST/dms/$name"
done

# Helper scripts spawned from config.kdl (lid switch, power key, lock).
for f in "$REPO_DIR"/niri/*.sh; do
  [ -e "$f" ] || continue
  name="$(basename "$f")"
  backup "$NIRI_DST/$name"
  cp "$f" "$NIRI_DST/$name"
  chmod +x "$NIRI_DST/$name"
done

# Extra files included from config.kdl (mac-capture.kdl binds).
backup "$NIRI_DST/mac-capture.kdl"
cp "$REPO_DIR/niri/mac-capture.kdl" "$NIRI_DST/mac-capture.kdl"

# Quickshell config started by lock.sh (displays off after idle at lock screen).
mkdir -p "$NIRI_DST/lock-idle"
backup "$NIRI_DST/lock-idle/shell.qml"
cp "$REPO_DIR/niri/lock-idle/shell.qml" "$NIRI_DST/lock-idle/shell.qml"

# Per-machine: config.kdl includes dms/outputs.kdl, but monitor layout differs
# per machine, so it is not tracked. Keep an existing one; otherwise create an
# empty file (niri then auto-detects outputs). Configure it later with `niri msg outputs`.
if [ ! -f "$NIRI_DST/dms/outputs.kdl" ]; then
  : > "$NIRI_DST/dms/outputs.kdl"
  echo "  created empty $NIRI_DST/dms/outputs.kdl (niri auto-detects; customize per machine)"
else
  echo "  kept existing $NIRI_DST/dms/outputs.kdl (per-machine; not overwritten)"
fi

# Per-machine: config.kdl includes local.kdl last, for machine-specific settings
# (e.g. render-drm-device on a hybrid-GPU laptop). Same rule as outputs.kdl.
if [ ! -f "$NIRI_DST/local.kdl" ]; then
  : > "$NIRI_DST/local.kdl"
  echo "  created empty $NIRI_DST/local.kdl (per-machine overrides)"
else
  echo "  kept existing $NIRI_DST/local.kdl (per-machine; not overwritten)"
fi

echo "==> Restoring DMS settings to $DMS_DST"
mkdir -p "$DMS_DST"
backup "$DMS_DST/settings.json"
cp "$REPO_DIR/dankshell/settings.json" "$DMS_DST/settings.json"

echo "==> Restoring Ghostty config to $HOME/.config/ghostty"
mkdir -p "$HOME/.config/ghostty"
backup "$HOME/.config/ghostty/config"
cp "$REPO_DIR/ghostty/config" "$HOME/.config/ghostty/config"

# The Ghostty config sets font-family = "CaskaydiaCove Nerd Font".
echo "==> Installing CaskaydiaCove Nerd Font (ttf-cascadia-code-nerd)"
if pacman -Qi ttf-cascadia-code-nerd >/dev/null 2>&1; then
  echo "  already installed"
elif command -v pacman >/dev/null 2>&1; then
  sudo pacman -S --needed --noconfirm ttf-cascadia-code-nerd \
    || echo "  (install failed; run: sudo pacman -S ttf-cascadia-code-nerd)"
else
  echo "  (pacman not found; install CaskaydiaCove Nerd Font manually)"
fi

echo "==> Restoring herdr config to $HOME/.config/herdr"
mkdir -p "$HOME/.config/herdr"
backup "$HOME/.config/herdr/config.toml"
cp "$REPO_DIR/herdr/config.toml" "$HOME/.config/herdr/config.toml"

echo "==> Validating niri config"
if command -v niri >/dev/null 2>&1; then
  niri validate -c "$NIRI_DST/config.kdl" 2>&1 | grep -iE 'valid|error' || true
else
  echo "  (niri not found; skipped)"
fi

echo "==> Enabling DMS service (canonical autostart)"
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user enable dms.service 2>&1 || echo "  (could not enable; is the dms package installed?)"
  # Start now only if a graphical session is active; harmless otherwise.
  systemctl --user start dms.service 2>&1 || true
else
  echo "  (systemctl not found; skipped)"
fi

echo
echo "Done. If niri is already running, it hot-reloads the config."
echo "Otherwise everything takes effect on your next login."
