#!/bin/zsh
# Makes Sources/ControllerKit/Icons from a checkout of Universal Dynamic Input (CC0), as 256 px HEIC: its
# Simple-Default style, white outlines with an even edge, which apps draw as templates in the text's color.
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
family() {  # family <name> <device> <button=file>...
  local name=$1 device=$2 pair; shift 2
  for pair in "$@" "dpadUp=Pad N" "dpadDown=Pad S" "dpadLeft=Pad W" "dpadRight=Pad E"; do
    save "$from/$device/Simple-Default/${pair#*=}.png" $name ${pair%%=*}
  done
}

rm -rf "$out"
family xbox "XBOX ONE" "bottom=Button A" "right=Button B" "left=Button X" "top=Button Y" "l1=Shoulder L" "r1=Shoulder R" \
  "l2=Trigger L" "r2=Trigger R" "l3=Thumb L" "r3=Thumb R" select=Back start=Start
family playStation DualShock4 bottom=Cross right=Circle left=Square top=Triangle l1=L1 r1=R1 l2=L2 r2=R2 l3=L3 r3=R3 \
  select=Share start=Options
family nintendo "Switch_Pro Controller" "bottom=Button B" "right=Button A" "left=Button Y" "top=Button X" l1=L r1=R l2=ZL r2=ZR \
  "l3=Thumb L" "r3=Thumb R" "select=Button -" "start=Button +" home=Home
family stadia Stadia "bottom=Button A" "right=Button B" "left=Button X" "top=Button Y" l1=L1 r1=R1 l2=L2 r2=R2 l3=L3 r3=R3 \
  select=Options start=Menu

# The DualSense's Create and Options, which the pack doesn't have: our own drawing in its style.
pill=(-fill none -stroke white -strokewidth 12 -draw 'roundrectangle 92,96 164,244 36,36')
mark() { magick -size 256x256 xc:none "${pill[@]}" -fill none -stroke white -strokewidth 12 -draw "stroke-linecap round $1" "$tmp/mark.png"; }
mark 'path "M 128,22 L 128,62 M 84,34 L 98,68 M 172,34 L 158,68"'
save "$tmp/mark.png" playStation5 select
mark 'path "M 90,20 L 166,20 M 90,44 L 166,44 M 90,68 L 166,68"'
save "$tmp/mark.png" playStation5 start

# The controllers themselves, for lists. Xbox's picture has its logo, a trademark: the generic one has its shape.
mkdir -p "$out/controllers"
for pair in "generic=Generic" "playStation=DualShock4" "nintendo=Switch_Pro Controller"; do
  magick "$from/${pair#*=}/Device/Icon-Simple.png" -strip "PNG32:$tmp/icon.png"
  sips -s format heic -s formatOptions 80 "$tmp/icon.png" --out "$out/controllers/${pair%%=*}.heic" >/dev/null
done

echo "$(find "$out" -name '*.heic' | wc -l | tr -d ' ') icons, $(du -sh "$out" | cut -f1)"
