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
  # The pack draws its white edge unevenly (thick along the bottom, thin or missing at the top), so on a dark
  # background a black button looks cut off. Keeps the button alone, then draws one even white edge around it.
  magick "$1" -strip -background none -gravity center -extent 288x288 "PNG32:$tmp/src.png"
  # The button's shape: opaque and not white, with the holes inside (white letters) filled. The pack's white
  # edge touches the outside, so the flood fill from the corner takes it away with the background.
  magick "$tmp/src.png" \( +clone -alpha extract -threshold 50% \) \
    \( -clone 0 -alpha off -colorspace HSL -channel B -separate +channel -threshold 85% -negate \) \
    -delete 0 -compose multiply -composite -compose over -bordercolor black -border 1 \
    -fill gray50 -draw "color 0,0 floodfill" -shave 1x1 \
    -fill white +opaque gray50 -fill black -opaque gray50 -morphology Open Disk:1.5 "$tmp/mask.png"
  magick "$tmp/src.png" \( -clone 0 -alpha extract \) \( "$tmp/mask.png" -blur 0x0.6 \) \
    \( -clone 1,2 -compose multiply -composite \) -delete 1,2 -compose CopyOpacity -composite "$tmp/body.png"
  magick "$tmp/mask.png" -morphology Dilate Disk:11 -blur 0x0.8 "$tmp/edge.png"
  magick -size 288x288 xc:white "$tmp/edge.png" -alpha off -compose CopyOpacity -composite \
    "$tmp/body.png" -compose over -composite -trim +repage "$tmp/trimmed.png"
  local side=$(magick "$tmp/trimmed.png" -format '%[fx:max(w,h)]' info:)
  magick "$tmp/trimmed.png" -background none -gravity center -extent ${side}x${side} "$tmp/edged.png"
  mkdir -p "$out/$2"
  magick "$tmp/edged.png" -resize 256x256 "PNG32:$tmp/icon.png"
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
