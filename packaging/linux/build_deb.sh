#!/usr/bin/env bash
# Builds a .deb from a Flutter Linux release bundle.
# Usage: build_deb.sh [bundle-dir] [output-dir]
set -euo pipefail
export LC_ALL=C.UTF-8
umask 022
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

BUNDLE=${1:-$PROJECT_DIR/build/linux/x64/release/bundle}
OUT=${2:-$PROJECT_DIR/build/installer}
check_inputs "$BUNDLE"
BUNDLE=$(cd "$BUNDLE" && pwd)
for tool in dpkg-deb dpkg-shlibdeps objdump; do
  command -v $tool >/dev/null || die "$tool not found (install dpkg-dev and binutils)"
done

VERSION=$(sed -n 's/^version:[[:space:]]*//p' "$PROJECT_DIR/pubspec.yaml" | tr -d '\r"'"'")
[[ -n $VERSION ]] || die "no version in pubspec.yaml"
case $(objdump -f "$BUNDLE/dhakkir") in
  *x86-64*) ARCH=amd64 ;;
  *aarch64*) ARCH=arm64 ;;
  *) die "unsupported architecture" ;;
esac

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
ROOT=$WORK/root
mkdir -p "$ROOT"/{DEBIAN,opt/dhakkir,usr/bin,usr/share/applications,usr/share/doc/dhakkir}
cp -R "$BUNDLE/." "$ROOT/opt/dhakkir/"
chmod -R u=rwX,go=rX "$ROOT"
find "$ROOT/opt/dhakkir" -type f -exec chmod 644 {} +
chmod 755 "$ROOT/opt/dhakkir/dhakkir"
ln -s /opt/dhakkir/dhakkir "$ROOT/usr/bin/dhakkir"

write_desktop "$ROOT/usr/share/applications/$APP_ID.desktop" /usr/bin/dhakkir
for n in $ICON_SIZES; do
  dir=$ROOT/usr/share/icons/hicolor/${n}x$n/apps
  mkdir -p "$dir"
  resize_icon "$n" "$dir/$APP_ID.png"
done

cat >"$ROOT/usr/share/doc/dhakkir/copyright" <<COPY
Dhakkir, copyright K7alid.
License: GPL-3.0-or-later; see /usr/share/common-licenses/GPL-3.
COPY

# dpkg-shlibdeps wants to run beside a debian/control file.
mkdir -p "$WORK/deps/debian"
printf 'Source: dhakkir\n\nPackage: dhakkir\nArchitecture: any\n' >"$WORK/deps/debian/control"
elfs=("$ROOT/opt/dhakkir/dhakkir" "$ROOT"/opt/dhakkir/lib/*.so)
DEPENDS=$(cd "$WORK/deps" && dpkg-shlibdeps -O --ignore-missing-info \
  -l"$ROOT/opt/dhakkir/lib" "${elfs[@]/#/-e}" | sed -n 's/^shlibs:Depends=//p')
[[ $DEPENDS == *libgtk-3* ]] || die "dependency detection failed: '$DEPENDS'"

cat >"$ROOT/DEBIAN/control" <<CONTROL
Package: dhakkir
Version: $VERSION
Architecture: $ARCH
Maintainer: K7alid <88140317+K7alid@users.noreply.github.com>
Installed-Size: $(du -sk --exclude=DEBIAN "$ROOT" | cut -f1)
Depends: $DEPENDS
Recommends: pipewire-bin | pulseaudio-utils | gstreamer1.0-plugins-base-apps | ffmpeg
Suggests: gnome-shell-extension-appindicator
Section: education
Priority: optional
Description: Audio adhkar reminders and Hisn al-Muslim
 Dhakkir reminds you of adhkar with sound and a popup while it runs in the
 background, and includes the text of Hisn al-Muslim.
CONTROL

mkdir -p "$OUT"
DEB=$OUT/dhakkir_${VERSION}_$ARCH.deb
dpkg-deb --root-owner-group --build "$ROOT" "$DEB" >/dev/null
echo "$DEB"
