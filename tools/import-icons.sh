#!/bin/zsh
# Makes Sources/ControllerKit/Icons from a checkout of Universal Dynamic Input (CC0), as 256 px HEIC.
# Needs ImageMagick (brew install imagemagick). Last run on commit 72e77b516d491bfc0158fbc7f83f2af2f9e87fd4.
#
# Usage: tools/import-icons.sh <UniversalDynamicInput folder>
set -euo pipefail
from="${1:?the UniversalDynamicInput folder}/#DefaultDevices"
out="${0:A:h:h}/Sources/ControllerKit/Icons"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

save() {  # save <png> <family> <button>
  mkdir -p "$out/$2"
  # PNG32: a picture with no color would be saved as grayscale, and macOS draws a grayscale HEIC as blank.
  magick "$1" -strip -resize '256x256>' "PNG32:$tmp/icon.png"
  sips -s format heic -s formatOptions 80 "$tmp/icon.png" --out "$out/$2/$3.heic" >/dev/null
}
edged() {  # edged <png> <family> <button>
  # The pack draws its white edge along the bottom and right only, like a shadow: on a dark background the
  # top and left of a black button vanish. An even white edge all around, under the picture, as thick as the
  # pack's own along the bottom, so the top doesn't look thinner at text size.
  magick "$1" -background none -gravity center -extent 288x288 \
    \( +clone -alpha extract -threshold 50% -morphology Dilate Disk:12 -background white -alpha shape \) +swap -composite "$tmp/edged.png"
  mkdir -p "$out/$2"
  magick "$tmp/edged.png" -strip -resize '256x256>' "PNG32:$tmp/icon.png"
  sips -s format heic -s formatOptions 80 "$tmp/icon.png" --out "$out/$2/$3.heic" >/dev/null
}
family() {  # family <name> <device> <button=file>...
  local name=$1 device=$2 pair; shift 2
  for pair in "$@" "dpadUp=Pad N" "dpadDown=Pad S" "dpadLeft=Pad W" "dpadRight=Pad E"; do
    edged "$from/$device/Defaultstyle/${pair#*=}.png" $name ${pair%%=*}
  done
}

rm -rf "$out"
family xbox "XBOX ONE" "bottom=Button A" "right=Button B" "left=Button X" "top=Button Y" "l1=Shoulder L" "r1=Shoulder R" \
  "l2=Trigger L" "r2=Trigger R" "l3=Thumb L" "r3=Thumb R" select=Back start=Start
# The default LB and RB are too thin to read at 18 points: the flat ones, with the white edge the others have.
for pair in "l1=Shoulder L" "r1=Shoulder R"; do
  edged "$from/XBOX ONE/Flat/${pair#*=}.png" xbox ${pair%%=*}
done
family playStation DualShock4 bottom=Cross right=Circle left=Square top=Triangle l1=L1 r1=R1 l2=L2 r2=R2 l3=L3 r3=R3 \
  select=Share start=Options
family nintendo "Switch_Pro Controller" "bottom=Button B" "right=Button A" "left=Button Y" "top=Button X" l1=L r1=R l2=ZL r2=ZR \
  "l3=Thumb L" "r3=Thumb R" "select=Button -" "start=Button +" home=Home
family stadia Stadia "bottom=Button A" "right=Button B" "left=Button X" "top=Button Y" l1=L1 r1=R1 l2=L2 r2=R2 l3=L3 r3=R3 \
  select=Options start=Menu

# The DualSense's Create and Options, which the pack doesn't have: our own drawing in its style.
pill=(-fill '#1c1c1e' -stroke white -strokewidth 8 -draw 'roundrectangle 92,96 164,244 36,36'
      -fill none -stroke '#3c3c40' -strokewidth 5 -draw 'roundrectangle 103,107 153,233 25,25')
mark() { magick -size 256x256 xc:none "${pill[@]}" -fill none -stroke black -strokewidth 24 -draw "stroke-linecap round $1" \
  -stroke white -strokewidth 12 -draw "stroke-linecap round $1" "$tmp/mark.png"; }
mark 'path "M 128,22 L 128,62 M 84,34 L 98,68 M 172,34 L 158,68"'
save "$tmp/mark.png" playStation5 select
mark 'path "M 90,20 L 166,20 M 90,44 L 166,44 M 90,68 L 166,68"'
save "$tmp/mark.png" playStation5 start

echo "$(find "$out" -name '*.heic' | wc -l | tr -d ' ') icons, $(du -sh "$out" | cut -f1)"
