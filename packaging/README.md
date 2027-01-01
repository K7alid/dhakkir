# Packaging

Run `flutter build <platform> --release` first. Packages land in `build/installer/`.
Linux packaging needs `assets/icon/icon.png`.

- Debian/Ubuntu package: `packaging/linux/build_deb.sh [bundle] [outdir]` (needs `dpkg-dev`),
  then `sudo apt install ./build/installer/dhakkir_*.deb`.
- Without root: `packaging/linux/install_user.sh [bundle]`.
  Remove with `packaging/linux/uninstall_user.sh` (`--purge` also deletes settings).
- Windows (Inno Setup 6.4+): `iscc /DAppVersion=0.1.0 packaging\windows\dhakkir.iss`.
