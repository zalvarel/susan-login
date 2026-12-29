#!/usr/bin/env bash
# Tekstur kecil untuk animasi ilustrasi (resolusi 2x satuan desain). Blur dibuat di sini, bukan saat jalan.
# Tiap tekstur dibuat sebagai masker abu-abu lalu diberi satu warna (-alpha shape), jadi tepinya bebas fringe gelap.
set -euo pipefail
OUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/assets"
shape() { magick - -alpha off -background "$1" -alpha shape -strip "$OUT/$2"; }
# Awan lembut 260x110: gumpalan lingkaran di atas dasar datar
magick -size 260x110 xc:black -fill white \
  -draw "circle 70,70 70,38  circle 120,55 120,12  circle 175,62 175,26  circle 215,76 215,52  roundrectangle 40,62 240,96 17,17" \
  -blur 0x7 -evaluate multiply 0.85 png:- | shape white fx-cloud.png
# Bintang 24x24: inti tajam + cahaya lembut
magick -size 24x24 radial-gradient:white-black -evaluate pow 2.2 -evaluate multiply 0.55 \
  \( -size 24x24 xc:black -fill white -draw "circle 12,12 12,9.6" -blur 0x0.8 \) -compose Lighten -composite png:- | shape white fx-star.png
# Cahaya lentera 220x220: jingga hangat, memudar ke tepi
magick -size 220x220 radial-gradient:white-black -evaluate pow 1.8 png:- | shape '#ffb460' fx-glow.png
# Bintang jatuh 200x14: kepala di kiri, ekor memudar ke kanan
magick \( -size 14x200 gradient:white-black -rotate -90 -evaluate pow 1.5 \) \
  \( -size 200x14 gradient:black-white -function Sinusoid 1,-90 -evaluate pow 1.5 \) -compose Multiply -composite \
  \( -size 200x14 xc:black -fill white -draw "circle 7,7 7,2.5" -blur 0x1.4 \) -compose Lighten -composite png:- | shape white fx-meteor.png
# Kilau air 64x8: elips tipis
magick -size 64x8 xc:black -fill white -draw "ellipse 32,4 28,1.6 0,360" -blur 0x1.6 png:- | shape white fx-glint.png
