#!/bin/bash
# Empaqueta un motor de runtime/ para que los clientes lo descarguen:
#   dist/packages/<nombre>.tar.xz  +  <nombre>.tar.xz.sha256
# Quita la información de depuración de las DLL (mismo código, ~60% menos peso)
# y deja rutas relativas (nada de /Users/<tú>).
set -euo pipefail
NAME="$1"
RT="$HOME/Library/Application Support/SeventySeven/runtime"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist/packages"; WORK="$ROOT/dist/package-work"
mkdir -p "$OUT"; rm -rf "$WORK/$NAME"; mkdir -p "$WORK"
# Copia (sigue el enlace de la carpeta raíz, conserva enlaces internos)
rsync -a "$RT/$NAME/" "$WORK/$NAME/"
D="$WORK/$NAME"
echo "quitando depuración de las DLL…"
PE='.*\.(dll|exe|sys|drv|ocx|cpl|acm|ax|tlb)$'
strip_dir(){ # $1 carpeta, $2 herramienta
  [ -d "$1" ] || return 0
  find -E "$1" -type f -iregex "$PE" | while read -r f; do "$2" --strip-debug "$f" 2>/dev/null || true; done
}
strip_dir "$D/lib/wine/x86_64-windows" x86_64-w64-mingw32-strip
strip_dir "$D/lib/wine/i386-windows" i686-w64-mingw32-strip
if [ -d "$D/lib/wine/dxmt-backup" ]; then
  find "$D/lib/wine/dxmt-backup" -name '*.x64.dll' | while read -r f; do x86_64-w64-mingw32-strip --strip-debug "$f" 2>/dev/null || true; done
  find "$D/lib/wine/dxmt-backup" -name '*.x86.dll' | while read -r f; do i686-w64-mingw32-strip --strip-debug "$f" 2>/dev/null || true; done
fi
# Vulkan → MoltenVK con ruta relativa al JSON
for j in "$D/share/vulkan/icd.d/"*.json; do
  [ -f "$j" ] || continue
  python3 - "$j" <<'PY'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d["ICD"]["library_path"] = "../../../lib/libMVK.dylib"
json.dump(d, open(p, "w"), indent=2)
PY
done
if grep -rlI "$HOME" "$D" >/dev/null 2>&1; then echo "AVISO: quedan rutas de esta Mac:"; grep -rlI "$HOME" "$D" | head; fi
echo "comprimiendo…"
tar -C "$WORK" -cf - "$NAME" | xz -T0 -6 > "$OUT/$NAME.tar.xz"
( cd "$OUT" && shasum -a 256 "$NAME.tar.xz" > "$NAME.tar.xz.sha256" )
du -sh "$D" "$OUT/$NAME.tar.xz"
cat "$OUT/$NAME.tar.xz.sha256"
