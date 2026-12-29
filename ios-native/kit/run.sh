#!/bin/bash
# Atom Kit: rebuild the shared Atom layer on the latest Reading and Math files.
# Usage: bash run.sh <Reading index.html> <Reading sw.js> <Math index.html> [output folder]
set -e
KIT="$(cd "$(dirname "$0")" && pwd)"
READ_HTML="$1"; READ_SW="$2"; MATH_HTML="$3"
OUTDIR="${4:-$PWD/atom-build}"; mkdir -p "$OUTDIR"; OUTDIR="$(cd "$OUTDIR" && pwd)"
WORK="$(mktemp -d)"
python3 "$KIT/prep.py" "$READ_HTML" "$READ_SW" "$MATH_HTML" "$WORK"
PORT=$((20000 + RANDOM % 20000))
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$WORK/serve" >/dev/null 2>&1 &
SRV=$!; sleep 1
env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy node "$KIT/extract.js" "http://127.0.0.1:$PORT" "$WORK"
kill $SRV 2>/dev/null || true
ATOM_WORK="$WORK" python3 -W ignore "$KIT/build.py" "$WORK"
# Seasons follow the Adams 12 quarters. Must run before atom_rocket.py.
python3 "$KIT/quarters.py" "$WORK/out/site"
# Rocket Atom (Dec 2026): new pictures, gear spots and colors.
base64 -d "$KIT/atom-rocket.webp.b64" > "$WORK/atom-rocket.webp"
python3 "$KIT/atom_rocket.py" "$WORK/out/site" "$WORK/atom-rocket.webp"
# Speed, smoothness and gear art (Dec 2026). MUST run last. See POLISH.md.
python3 "$KIT/polish.py" "$WORK/out/site"
mkdir -p "$OUTDIR"; rm -f "$OUTDIR"/*.zip
# learnwithatom.org (the one app): main page + read/ + math/ (only the files the kit makes)
(cd "$WORK/out/site" && zip -q "$OUTDIR/learnwithatom-update.zip" index.html sw.js manifest.json atom.png mascot.png atom-hi.webp atom-rocket.png atom-rocket.webp atom-rocket-body.webp atom-head-c.webp atom-head-b.webp version.json read/mascot.png read/atom-rocket.png read/index.html read/sw.js math/index.html math/launch-pad-sw.js)
# the old addresses (read. and math.learnwithatom.org): same app files; they show the "moved" screen
(cd "$WORK/out/math" && zip -q "$OUTDIR/old-math-address.zip" index.html)
(cd "$WORK/out/read" && zip -q "$OUTDIR/old-reading-address.zip" index.html sw.js)
cp "$WORK/out/keys.json" "$OUTDIR/keys.json"
cp -r "$WORK/out" "$OUTDIR/files"
echo "Done. Zips are in $OUTDIR"
