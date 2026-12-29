#!/usr/bin/env bash
# Membuat assets/fog-1.png dan assets/fog-2.png: kabut putih transparan yang
# bersambung tanpa patah ke kiri-kanan (blur dibuat di sini, bukan saat tema jalan).
set -euo pipefail
OUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/assets"
fog() {  # fog <file> <seed> <lebar kecil> <tinggi kecil> <blur> <alpha maks %>
  local f=$1 seed=$2 w=$3 h=$4 blur=$5 amax=$6
  magick -size ${w}x${h} xc: -seed $seed +noise Random -channel G -separate +channel \
    -virtual-pixel tile -blur 0x$blur -auto-level \
    -virtual-pixel tile -filter Gaussian -distort Resize 1024x320 +repage \
    -sigmoidal-contrast 4,55% \
    \( -size 1024x320 gradient:black-white -function Sinusoid 1,-90 -evaluate pow 1.6 \) \
    -compose Multiply -composite -evaluate multiply 0.$amax \
    -background white -alpha shape \
    -define png:color-type=4 -strip "$OUT/$f"
}
fog fog-1.png 11 128 40 6 70
fog fog-2.png 29 96 30 5 55
