#!/bin/zsh
# VirtioVGA 설정 패널(VirtioVGA.prefPane)을 만든다 (WI-9.003). 결과: build/VirtioVGA.prefPane
# 버전은 kext의 CFBundleVersion을 따른다. 서명하지 않는다(개인 사용).
set -eu
readonly ROOT=${0:A:h:h}
readonly SRC="$ROOT/prefpane"
readonly OUT="$ROOT/build/VirtioVGA.prefPane"
# 배포 대상은 scripts/macos-target.sh 한 곳에 둔다(WI-9.001).
. "$ROOT/scripts/macos-target.sh"
readonly MIN_MACOS=$VV_MACOS_MIN
version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$ROOT/kext/Info.plist")

rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
clang -fobjc-arc -Wall -Wextra -Werror -O2 -bundle -mmacosx-version-min=$MIN_MACOS \
    -framework AppKit -framework PreferencePanes -framework IOKit \
    -o "$OUT/Contents/MacOS/VirtioVGA" "$SRC/src/VVPrefPane.m"
sed -e "s/@VERSION@/$version/g" -e "s/@MIN_MACOS@/$MIN_MACOS/g" "$SRC/Info.plist" > "$OUT/Contents/Info.plist"
plutil -lint "$OUT/Contents/Info.plist" >/dev/null
for lproj in "$SRC"/Resources/*.lproj; do
    mkdir -p "$OUT/Contents/Resources/${lproj:t}"
    plutil -lint "$lproj/Localizable.strings" >/dev/null
    cp "$lproj/Localizable.strings" "$OUT/Contents/Resources/${lproj:t}/"
done
# "라이선스…" 버튼이 보여 줄 이 프로젝트의 라이선스. 패키지에는 제3자 바이너리가 없다(Mesa ICD는 들어가지 않음).
cp "$ROOT/LICENSE" "$OUT/Contents/Resources/LICENSE.txt"
print "built $OUT ($version)"
