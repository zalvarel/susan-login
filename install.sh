#!/usr/bin/env bash
# Pakai: bash install.sh preview | install | uninstall
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${ROOT:-}"                       # hanya untuk pengujian
SUDO="${SUDO-sudo}"
NAME=susan-login
DEST="$ROOT/usr/share/sddm/themes/$NAME"
DROPIN="$ROOT/etc/sddm.conf.d/zz-$NAME.conf"
MAIN="$ROOT/etc/sddm.conf"
BACKUP="$MAIN.before-$NAME"

case "${1:-}" in
  preview)
    command -v sddm-greeter-qt6 >/dev/null || { echo "sddm-greeter-qt6 tidak ada. Tema ini butuh SDDM versi Qt6."; exit 1; }
    sddm-greeter-qt6 --test-mode --theme "$DIR"
    ;;
  install)
    [ -n "$ROOT" ] || command -v sddm-greeter-qt6 >/dev/null || { echo "sddm-greeter-qt6 tidak ada, batal memasang."; exit 1; }
    $SUDO rm -rf "$DEST"
    $SUDO mkdir -p "$DEST" "$(dirname "$DROPIN")"
    $SUDO cp -r "$DIR/Main.qml" "$DIR/metadata.desktop" "$DIR/theme.conf" "$DIR/assets" "$DIR/fonts" "$DIR"/preview-*.png "$DEST/"
    $SUDO chmod -R u=rwX,go=rX "$DEST"
    printf '[Theme]\nCurrent=%s\n' "$NAME" | $SUDO tee "$DROPIN" >/dev/null
    $SUDO chmod 644 "$DROPIN"
    # /etc/sddm.conf menang atas sddm.conf.d, jadi ikut diganti kalau mengatur tema
    if [ -f "$MAIN" ] && grep -qE '^[[:space:]]*Current[[:space:]]*=' "$MAIN"; then
      [ -f "$BACKUP" ] || $SUDO cp -p "$MAIN" "$BACKUP"
      $SUDO sed -i -E "s|^[[:space:]]*Current[[:space:]]*=.*|Current=$NAME|" "$MAIN"
    fi
    echo "Terpasang. Tema muncul setelah logout atau restart."
    ;;
  uninstall)
    $SUDO rm -rf "$DEST" "$DROPIN"
    if [ -f "$BACKUP" ]; then $SUDO mv "$BACKUP" "$MAIN"; fi
    echo "Dihapus. Tema lama aktif lagi."
    ;;
  *) echo "Pakai: bash install.sh preview | install | uninstall"; exit 1 ;;
esac
