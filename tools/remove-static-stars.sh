#!/usr/bin/env bash
# Menghapus bintang jatuh yang diam dari day.png dan night.png.
# Sumber selalu tools/original/ (gambar asli), hasil ke assets/.
# 1. Di dalam pita lebar (atau seluruh pita, untuk malam) sepanjang bintang, piksel yang lebih terang dari langit
#    sekitarnya ditandai, lalu diperlebar sedikit (masker).
# 2. Masker diisi dari langit di luar masker (normalized convolution).
# 3. Alpha asli (sudut membulat) disalin kembali tanpa perubahan.
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="${STARS_TMP:-$(mktemp -d)}"; [ -n "${STARS_TMP:-}" ] || trap 'rm -rf "$TMP"' EXIT
clean() {  # clean <file> <pita draw> <kepala draw> <ambang %> <blur isi>
  local f=$1 band=$2 head=$3 thr=$4 blur=$5 src="$D/tools/original/$1"
  local wh; wh=$(magick identify -format '%wx%h' "$src")
  magick -size $wh xc:black -alpha off -fill white -stroke white -draw "$band" "$TMP/band.png"
  magick "$src" -alpha off -colorspace gray "$TMP/g.png"
  # ambang 0 = seluruh pita diganti (untuk bintang yang punya tepi gelap dan cahaya)
  if [ "$thr" = 0 ]; then cp "$TMP/band.png" "$TMP/det.png"; else
  magick "$TMP/g.png" \( "$TMP/g.png" -blur 0x16 \) -compose Minus_Src -composite \
    -threshold $thr% "$TMP/band.png" -compose Multiply -composite "$TMP/det.png"; fi
  magick "$TMP/det.png" \
    \( -size $wh xc:black -alpha off -fill white -stroke white -draw "$head" \) -compose Lighten -composite \
    -morphology Dilate Disk:4 -alpha off "$TMP/m.png"
  magick "$TMP/m.png" -negate "$TMP/keep.png"
  magick "$src" -alpha off "$TMP/keep.png" -compose Multiply -composite -blur 0x$blur "$TMP/A.png"
  magick "$TMP/keep.png" -blur 0x$blur "$TMP/W.png"
  magick "$TMP/A.png" "$TMP/W.png" -fx 'v>0.0001 ? u/v : u' "$TMP/fill.png"
  magick "$TMP/m.png" -morphology Dilate Disk:2 -blur 0x2 "$TMP/mf.png"
  magick "$src" -alpha extract -alpha off "$TMP/alpha.png"
  magick "$src" -alpha off "$TMP/fill.png" "$TMP/mf.png" -compose Over -composite -alpha off \
    "$TMP/alpha.png" -compose CopyOpacity -composite -strip "$D/assets/$f"
}
# day: kepala (150,215) -> ekor (~585,38)
clean day.png "stroke-width 44 line 140,222 600,30" "circle 150,215 166,215" 1.5 22
# night: kepala bercahaya (263,97) -> ekor keluar tepi atas (~450,-5)
clean night.png "stroke-width 50 line 255,103 470,-10" "circle 262,98 296,98" 0 30
