# Shared by build_deb.sh and install_user.sh. Source it, do not run it.

APP_ID=dev.dhakkir.dhakkir
ICON_SIZES="16 24 32 48 64 128 256 512"
PROJECT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
ICON=${ICON:-$PROJECT_DIR/assets/icon/icon.png}

die() { echo "error: $*" >&2; exit 1; }

check_inputs() { # bundle
  [[ -x $1/dhakkir && -d $1/lib && -d $1/data ]] ||
    die "no Linux release bundle at '$1' (run: flutter build linux --release)"
  [[ -f $ICON ]] || die "icon not found: $ICON (expected assets/icon/icon.png)"
}

resize_icon() { # size output
  if command -v magick >/dev/null; then
    magick "$ICON" -resize "$1x$1" "PNG32:$2"
  elif command -v convert >/dev/null; then
    convert "$ICON" -resize "$1x$1" "PNG32:$2"
  elif python3 -c 'import PIL' 2>/dev/null; then
    python3 -c 'import sys; from PIL import Image
n = int(sys.argv[3])
Image.open(sys.argv[1]).convert("RGBA").resize((n, n), Image.LANCZOS).save(sys.argv[2])' "$ICON" "$2" "$1"
  elif command -v ffmpeg >/dev/null; then
    ffmpeg -loglevel error -y -i "$ICON" -vf "scale=$1:$1:flags=lanczos" -frames:v 1 "$2"
  else
    die "resizing the icon needs ImageMagick, python3-pil or ffmpeg"
  fi
}

# The Exec value, quoted and escaped as the Desktop Entry Specification asks.
desktop_exec() { # executable
  local s=$1 c
  for c in '\' '"' '`' '$'; do s=${s//"$c"/"\\$c"}; done
  s=${s//'\'/'\\'}
  s=${s//'%'/'%%'}
  printf '"%s"' "$s"
}

write_desktop() { # output executable
  cat >"$1" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ذَكِّر
Comment=Audio adhkar reminders and Hisn al-Muslim
Comment[ar]=تذكير صوتي بالأذكار وحصن المسلم
Exec=$(desktop_exec "$2")
Icon=$APP_ID
Terminal=false
Categories=Education;
Keywords=adhkar;dhikr;islam;أذكار;ذكر;
StartupWMClass=$APP_ID
DESKTOP
}
