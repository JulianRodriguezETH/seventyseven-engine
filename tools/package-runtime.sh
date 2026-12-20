#!/bin/bash
# Packages an engine from runtime/ for customers to download:
#   dist/packages/<nombre>.tar.xz  +  <nombre>.tar.xz.sha256
# Strips debug info from the DLLs (same code, ~60% smaller)
# and leaves only relative paths (no /Users/<you>).
set -euo pipefail
NAME="$1"
RT="$HOME/Library/Application Support/SeventySeven/runtime"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist/packages"; WORK="$ROOT/dist/package-work"
mkdir -p "$OUT"; rm -rf "$WORK/$NAME"; mkdir -p "$WORK"
# Copy (follows the root folder link, keeps internal links)
rsync -a "$RT/$NAME/" "$WORK/$NAME/"
D="$WORK/$NAME"
echo "stripping debug info from the DLLs…"
PE='.*\.(dll|exe|sys|drv|ocx|cpl|acm|ax|tlb)$'
strip_dir(){ # $1 folder, $2 strip tool
  [ -d "$1" ] || return 0
  find -E "$1" -type f -iregex "$PE" | while read -r f; do "$2" --strip-debug "$f" 2>/dev/null || true; done
}
strip_dir "$D/lib/wine/x86_64-windows" x86_64-w64-mingw32-strip
strip_dir "$D/lib/wine/i386-windows" i686-w64-mingw32-strip
if [ -d "$D/lib/wine/dxmt-backup" ]; then
  find "$D/lib/wine/dxmt-backup" -name '*.x64.dll' | while read -r f; do x86_64-w64-mingw32-strip --strip-debug "$f" 2>/dev/null || true; done
  find "$D/lib/wine/dxmt-backup" -name '*.x86.dll' | while read -r f; do i686-w64-mingw32-strip --strip-debug "$f" 2>/dev/null || true; done
fi
# Vulkan → MoltenVK with a path relative to the JSON
for j in "$D/share/vulkan/icd.d/"*.json; do
  [ -f "$j" ] || continue
  python3 - "$j" <<'PY'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d["ICD"]["library_path"] = "../../../lib/libMVK.dylib"
json.dump(d, open(p, "w"), indent=2)
PY
done
if grep -rlI "$HOME" "$D" >/dev/null 2>&1; then echo "WARNING: paths from this Mac remain:"; grep -rlI "$HOME" "$D" | head; fi
echo "compressing…"
tar -C "$WORK" -cf - "$NAME" | xz -T0 -6 > "$OUT/$NAME.tar.xz"
( cd "$OUT" && shasum -a 256 "$NAME.tar.xz" > "$NAME.tar.xz.sha256" )
du -sh "$D" "$OUT/$NAME.tar.xz"
cat "$OUT/$NAME.tar.xz.sha256"
