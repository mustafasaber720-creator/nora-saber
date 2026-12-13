#!/usr/bin/env bash
# Builds the notes APK with the Android SDK build-tools and no Gradle.
#
#   SDK=/path/to/android-sdk KEYSTORE=/path/to/release.jks ./build.sh
#
# Optional: KEY_ALIAS (default nady-nasser), KS_PASS / KEY_PASS, OUT (output apk).
# The tools it needs: a JDK 17 (javac), node with puppeteer (for the icon
# render), ImageMagick (magick), python3, curl.
set -euo pipefail

cd "$(dirname "$0")"

: "${SDK:?set SDK to the Android SDK}"
: "${KEYSTORE:?set KEYSTORE to the signing keystore}"
BT="${BT:-$SDK/build-tools/34.0.0}"
AJ="${AJ:-$SDK/platforms/android-34/android.jar}"
JAVAC="${JAVAC:-javac}"
ALIAS="${KEY_ALIAS:-nady-nasser}"
OUT="${OUT:-NOTES.apk}"
WORK="build"
export PATH="$(dirname "$JAVAC"):$PATH"

echo "== 1. fonts + page =="
python3 fetch-fonts.py fonts/fonts.css
mkdir -p "$WORK"
python3 - <<'PY'
src = open('index.src.html', encoding='utf-8').read()
fonts = open('fonts/fonts.css', encoding='utf-8').read()
open('build/index.html', 'w', encoding='utf-8').write(src.replace('/*FONTS*/', fonts))
print('index.html', len(src.replace('/*FONTS*/', fonts).encode()), 'bytes')
PY

echo "== 2. icons =="
mkdir -p res/mipmap-mdpi res/mipmap-hdpi res/mipmap-xhdpi res/mipmap-xxhdpi res/mipmap-xxxhdpi
node icon/render.mjs
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  d="${pair%%:*}"; s="${pair##*:}"
  magick "$WORK/icon-1024.png" -resize "${s}x${s}" "res/mipmap-$d/ic_launcher.png"
done
for pair in mdpi:108 hdpi:162 xhdpi:216 xxhdpi:324 xxxhdpi:432; do
  d="${pair%%:*}"; s="${pair##*:}"
  magick "$WORK/fg-1024.png" -resize "${s}x${s}" "res/mipmap-$d/ic_launcher_foreground.png"
done

echo "== 3. resources =="
mkdir -p "$WORK/gen" "$WORK/classes" "$WORK/dex" assets
cp "$WORK/index.html" assets/index.html
"$BT/aapt2" compile --dir res -o "$WORK/res.zip"
"$BT/aapt2" link -o "$WORK/base.apk" -I "$AJ" --manifest AndroidManifest.xml \
  -A assets --java "$WORK/gen" "$WORK/res.zip"

echo "== 4. java =="
"$JAVAC" -nowarn -source 8 -target 8 -bootclasspath "$AJ" -classpath "$AJ" \
  -d "$WORK/classes" $(find "$WORK/gen" src -name '*.java')
"$BT/d8" --lib "$AJ" --min-api 23 --output "$WORK/dex" $(find "$WORK/classes" -name '*.class')

echo "== 5. package =="
python3 - <<'PY'
import zipfile
src, dst = 'build/base.apk', 'build/withdex.apk'
with zipfile.ZipFile(src) as zi, zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as zo:
    for item in zi.infolist():
        zo.writestr(item, zi.read(item.filename))
    zo.write('build/dex/classes.dex', 'classes.dex')
PY
"$BT/zipalign" -f -p 4 "$WORK/withdex.apk" "$WORK/aligned.apk"

echo "== 6. sign =="
SIGN_ARGS=(--ks "$KEYSTORE" --ks-key-alias "$ALIAS" --v1-signing-enabled true --v2-signing-enabled true)
if [ -n "${KS_PASS:-}" ]; then SIGN_ARGS+=(--ks-pass "pass:$KS_PASS"); fi
if [ -n "${KEY_PASS:-}" ]; then SIGN_ARGS+=(--key-pass "pass:$KEY_PASS"); fi
"$BT/apksigner" sign "${SIGN_ARGS[@]}" --out "$OUT" "$WORK/aligned.apk"
"$BT/apksigner" verify --print-certs "$OUT" | head -3
ls -l "$OUT"
sha256sum "$OUT"
