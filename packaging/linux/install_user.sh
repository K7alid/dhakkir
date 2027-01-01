#!/usr/bin/env bash
# Installs into ~/.local without root.
# Usage: install_user.sh [bundle-dir]
set -euo pipefail
export LC_ALL=C.UTF-8
umask 022
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

BUNDLE=${1:-$PROJECT_DIR/build/linux/x64/release/bundle}
check_inputs "$BUNDLE"

DATA=${XDG_DATA_HOME:-$HOME/.local/share}
APP=$HOME/.local/lib/dhakkir
BIN=$HOME/.local/bin/dhakkir
MANIFEST=$DATA/dhakkir-install/manifest

# Never take over something this script did not put there.
if [[ ! -f $MANIFEST ]]; then
  [[ ! -e $APP ]] || die "$APP already exists and was not installed by this script"
  [[ ! -e $BIN && ! -L $BIN ]] || die "$BIN already exists and was not installed by this script"
fi

mkdir -p "$(dirname "$MANIFEST")" "$(dirname "$BIN")" "$DATA/applications"
# Written first, so that an interrupted install can still be removed.
{
  echo "$APP"
  echo "$BIN"
  echo "$DATA/applications/$APP_ID.desktop"
  for n in $ICON_SIZES; do echo "$DATA/icons/hicolor/${n}x$n/apps/$APP_ID.png"; done
} >"$MANIFEST"

rm -rf "$APP"
mkdir -p "$APP"
cp -R "$BUNDLE/." "$APP/"
chmod 755 "$APP/dhakkir"
ln -sfn "$APP/dhakkir" "$BIN"
write_desktop "$DATA/applications/$APP_ID.desktop" "$BIN"
for n in $ICON_SIZES; do
  dir=$DATA/icons/hicolor/${n}x$n/apps
  mkdir -p "$dir"
  resize_icon "$n" "$dir/$APP_ID.png"
done
update-desktop-database "$DATA/applications" 2>/dev/null || true
gtk-update-icon-cache -q -t "$DATA/icons/hicolor" 2>/dev/null || true

command -v pw-play paplay gst-play-1.0 ffplay >/dev/null ||
  echo "warning: no audio player found; install pipewire-bin" >&2
echo "Installed. Start it from the applications menu or run: $BIN"
