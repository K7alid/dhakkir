#!/usr/bin/env bash
# Removes what install_user.sh installed.
# Usage: uninstall_user.sh [--purge]   (--purge also deletes your settings)
set -euo pipefail
export LC_ALL=C.UTF-8
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

PURGE=0
case ${1:-} in
  '') ;;
  --purge) PURGE=1 ;;
  *) die "usage: uninstall_user.sh [--purge]" ;;
esac

DATA=${XDG_DATA_HOME:-$HOME/.local/share}
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
APP=$HOME/.local/lib/dhakkir
MANIFEST=$DATA/dhakkir-install/manifest

if [[ -f $MANIFEST ]]; then
  # The app writes its own autostart entry; drop it only if it starts this copy.
  autostart=$CONFIG/autostart/$APP_ID.desktop
  if [[ -f $autostart ]] && grep -qF "$APP/dhakkir" "$autostart"; then
    rm -f "$autostart"
  fi
  while IFS= read -r path; do
    case $path in
      "$APP") rm -rf "$path" ;;
      *) rm -f "$path" ;;
    esac
  done <"$MANIFEST"
  rm -f "$MANIFEST"
  rmdir "$(dirname "$MANIFEST")" 2>/dev/null || true
  update-desktop-database "$DATA/applications" 2>/dev/null || true
  gtk-update-icon-cache -q -t "$DATA/icons/hicolor" 2>/dev/null || true
  echo "Uninstalled."
else
  echo "Nothing installed by install_user.sh."
fi

if ((PURGE)); then
  rm -rf "${DATA:?}/$APP_ID"
  echo "Settings deleted."
fi
