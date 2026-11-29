#!/bin/bash
# Checks that every icon an app references exists at the size its slot needs.
# Reads only; run after tools/icons/make-icons.sh <app>. Exit 0 = all good.
# Usage: tools/icons/check-icons.sh <pos|sm>
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
NAME="${1:-}"
[ -n "$NAME" ] && [ -d "$HERE/../../packages/applications/$NAME" ] || { echo "usage: check-icons.sh <app>" >&2; exit 2; }
APP="$HERE/../../packages/applications/$NAME"
RES="$APP/android/app/src/main/res"
failures=0

fail() { echo "FAIL $1"; failures=$((failures + 1)); }
width() { sips -g pixelWidth "$1" 2>/dev/null | awk '/pixelWidth/ {print $2}'; }
expect_px() { # expect_px <file> <px>
  [ -f "$1" ] || { fail "missing ${1#"$APP"/}"; return; }
  local w; w="$(width "$1")"
  [ "$w" = "$2" ] || fail "${1#"$APP"/} is ${w}px, expected $2"
}

for spec in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  IFS=: read -r density legacy adaptive <<<"$spec"
  expect_px "$RES/mipmap-$density/ic_launcher.png" "$legacy"
  expect_px "$RES/mipmap-$density/ic_launcher_foreground.png" "$adaptive"
done
expect_px "$APP/web/favicon.png" 32
# the launch screen's mark, light and dark, where the app has a launch surface
if [ -f "$RES/values/launch_colors.xml" ]; then
  for spec in mdpi:108 hdpi:162 xhdpi:216 xxhdpi:324 xxxhdpi:432; do
    IFS=: read -r density px <<<"$spec"
    expect_px "$RES/drawable-$density/launch_mark.png" "$px"
    expect_px "$RES/drawable-night-$density/launch_mark.png" "$px"
  done
fi

# Transparency: a launcher icon's corners are clear, and the adaptive
# foreground is the mark alone on a clear layer (an opaque one hides the
# background colour and shows a blank white icon on Android 8+).
alpha_of() { python3 "$HERE/png_alpha.py" range "$1" 2>/dev/null; }
expect_clear_corner() { # expect_clear_corner <file>
  local corner _min _max
  read -r corner _min _max <<<"$(alpha_of "$1")"
  [ "${corner:-255}" = 0 ] || fail "${1#"$APP"/} has an opaque corner (alpha ${corner:-?}), expected a clear one"
}
expect_mark_on_clear() { # expect_mark_on_clear <file>
  local corner min max
  read -r corner min max <<<"$(alpha_of "$1")"
  [ "${corner:-255}" = 0 ] && [ "${max:-0}" = 255 ] || fail "${1#"$APP"/} is not a mark on a clear layer (corner ${corner:-?}, max ${max:-?})"
}
for density in mdpi xxxhdpi; do
  expect_clear_corner "$RES/mipmap-$density/ic_launcher.png"
  expect_mark_on_clear "$RES/mipmap-$density/ic_launcher_foreground.png"
done
expect_clear_corner "$APP/web/icons/Icon-512.png"
expect_clear_corner "$APP/web/favicon.png"

# every icon the web manifest names exists at the size it declares
while IFS=' ' read -r src size; do
  expect_px "$APP/web/$src" "${size%%x*}"
done < <(python3 -c '
import json, sys
for icon in json.load(open(sys.argv[1]))["icons"]:
    print(icon["src"], icon["sizes"])' "$APP/web/manifest.json")
grep -q '"purpose": "maskable"' "$APP/web/manifest.json" || fail "manifest has no maskable icon"

# every href icon in index.html exists
for href in $(grep -oE '<link rel="(icon|apple-touch-icon)"[^>]*href="[^"]+"' "$APP/web/index.html" | sed -E 's/.*href="([^"]+)"/\1/'); do
  [ -f "$APP/web/$href" ] || fail "index.html names $href, which is missing"
done

# the adaptive icon's drawables resolve
ADAPTIVE="$RES/mipmap-anydpi-v26/ic_launcher.xml"
[ -f "$ADAPTIVE" ] || fail "missing mipmap-anydpi-v26/ic_launcher.xml"
BRAND="$(tr -d '[:space:]' < "$HERE/$NAME/brand" 2>/dev/null)"
grep -qi "name=\"ic_launcher_background\">$BRAND<" "$RES/values/ic_launcher_background.xml" 2>/dev/null \
  || fail "values/ic_launcher_background.xml does not set ic_launcher_background to ${BRAND:-the brand colour}"
grep -qi "\"theme_color\": \"$BRAND\"" "$APP/web/manifest.json" || fail "manifest theme_color is not ${BRAND:-the brand colour}"

# the sign-in screen's logo is the app's own mark, not Flutter's: 256 px, its
# corners clear, and not the template's logo (whose bytes hash to this)
TEMPLATE_LOGO_MD5=63a4d93e361001e82e82e4dd51e09359
LOGO="$APP/assets/images/logo.png"
expect_px "$LOGO" 256
expect_clear_corner "$LOGO"
[ "$(md5 -q "$LOGO" 2>/dev/null)" != "$TEMPLATE_LOGO_MD5" ] || fail "assets/images/logo.png is still the Flutter template logo"

# the Flutter template icon is gone (its 512 px web icon is this exact size)
TEMPLATE_512_BYTES=8252
[ "$(wc -c < "$APP/web/icons/Icon-512.png" | tr -d ' ')" != "$TEMPLATE_512_BYTES" ] || fail "web/icons/Icon-512.png is still the Flutter template icon"

[ "$failures" -eq 0 ] && echo "check-icons: $NAME all good" || { echo "check-icons: $NAME $failures failure(s)"; exit 1; }
