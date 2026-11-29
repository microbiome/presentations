#!/usr/bin/env bash
# Contact sheets of every slide of a rendered deck, for reviewing layout, readability and dark/light mode.
# Usage: scripts/preview-slides.sh <deck-name> [light|dark] [outdir]
#   needs: quarto render slides/<deck>.qmd done first; google-chrome, pdftoppm, montage
# Writes <outdir>/<deck>-<mode>-NN.png (12 slides per sheet, numbered like the slides) and prints their paths.
set -euo pipefail
deck=${1:?deck name, e.g. intro}; mode=${2:-light}; out=${3:-${TMPDIR:-/tmp}/slide-preview}
root=$(cd "$(dirname "$0")/.." && pwd); html="$root/_site/slides/$deck.html"
[ -f "$html" ] || { echo "render first: quarto render slides/$deck.qmd" >&2; exit 1; }
mkdir -p "$out"; pdf="$out/$deck-$mode.pdf"; rm -f "$out/$deck-$mode"-*.png
# ?print-pdf forces the light theme (for printing); ?force-dark overrides that for the dark preview
if [ "$mode" = dark ]; then url="file://$html?print-pdf&force-dark=1&fragments=false"; else url="file://$html?print-pdf&fragments=false"; fi
TMPDIR=/tmp google-chrome --headless=new --no-sandbox --disable-gpu --no-pdf-header-footer --run-all-compositor-stages-before-draw --virtual-time-budget=30000 \
  --print-to-pdf="$pdf" "$url" >/dev/null 2>&1
n=$(pdfinfo "$pdf" | awk '/^Pages:/{print $2}'); echo "$deck ($mode): $n pages"
pdftoppm -r 45 -png "$pdf" "$out/pg"
files=$(ls "$out"/pg-*.png | sort); i=0; sheet=1
while :; do
  chunk=$(echo "$files" | sed -n "$((i+1)),$((i+12))p"); [ -z "$chunk" ] && break
  labelled=(); k=$((i+1))
  for f in $chunk; do labelled+=(-label "$k" "$f"); k=$((k+1)); done
  montage "${labelled[@]}" -tile 3x4 -geometry +4+4 -pointsize 14 -background '#888' "$out/$deck-$mode-$(printf %02d $sheet).png"
  i=$((i+12)); sheet=$((sheet+1))
done
rm -f "$out"/pg-*.png; ls "$out/$deck-$mode"-*.png
