#!/bin/bash
# SeventySeven Engine — compila Wine desde el código fuente de CrossOver (LGPL).
#
# Uso:  ./build.sh configure | build | install | all
#
# Se compila como x86_64 (corre en Apple Silicon con Rosetta 2), en modo wow64
# (--enable-archs=i386,x86_64) para soportar juegos de 32 y 64 bits.
#
# Librerías: para compilar se usan los encabezados de Homebrew/código CrossOver;
# para enlazar y correr, las .dylib x86_64 de deps/lib (freetype, gnutls, MoltenVK, SDL2).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
CX_VERSION="26.3.0"
SRC="$ROOT/src/sources/wine"
BUILD="$ROOT/build/wine-$CX_VERSION"
PREFIX="$ROOT/dist/seventyseven-engine-cx$CX_VERSION"
DEPS="$ROOT/deps"
SDK=/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk
JOBS=$(sysctl -n hw.ncpu)

export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
unset SDKROOT
export PATH="/opt/homebrew/opt/bison/bin:/opt/homebrew/bin:$PATH"
export MACOSX_DEPLOYMENT_TARGET=13.0

CC="clang -arch x86_64 -isysroot $SDK"
CXX="clang++ -arch x86_64 -isysroot $SDK"

# Encabezados (independientes de la arquitectura) y librerías x86_64
HB=/opt/homebrew/opt
export FREETYPE_CFLAGS="-I$ROOT/src/sources/freetype/include"
export FREETYPE_LIBS="-L$DEPS/lib -lfreetype"
export GNUTLS_CFLAGS="-I$HB/gnutls/include"
export GNUTLS_LIBS="-L$DEPS/lib -lgnutls"
export SDL2_CFLAGS="-I$HB/sdl2/include/SDL2"
export SDL2_LIBS="-L$DEPS/lib -lSDL2"
export VULKAN_CFLAGS="-I$HB/vulkan-headers/include -I$HB/molten-vk/include"
export VULKAN_LIBS="-L$DEPS/lib -lMoltenVK"
export CPPFLAGS="-I$HB/vulkan-headers/include -I$HB/molten-vk/include"
export LDFLAGS="-L$DEPS/lib -Wl,-rpath,@loader_path/../../ -Wl,-rpath,@loader_path/../lib"

step_deps() {
  mkdir -p "$DEPS/lib"
  local from="$HOME/Library/Application Support/SeventySeven/runtime/wine-sikarugir-10.0_6/lib"
  # Todas las .dylib x86_64 del motor de referencia (freetype, gnutls y sus dependencias: z, png, bz2, nettle...)
  cp -a "$from/"*.dylib "$DEPS/lib/" 2>/dev/null || true
  rm -f "$DEPS/lib/libMoltenVK.dylib"; cp "$DEPS/lib/libMVK.dylib" "$DEPS/lib/libMoltenVK.dylib"
  install_name_tool -id @rpath/libMoltenVK.dylib "$DEPS/lib/libMoltenVK.dylib" 2>/dev/null; codesign -f -s - "$DEPS/lib/libMoltenVK.dylib" 2>/dev/null
  ln -sf libSDL2-2.0.0.dylib "$DEPS/lib/libSDL2.dylib"
  # Nombres internos con ruta (@rpath/archivo-real): configure los usa para saber qué cargar con dlopen.
  for f in "$DEPS/lib/"*.dylib; do
    [ -L "$f" ] && continue
    id=$(otool -D "$f" | tail -1)
    case "$id" in */*) ;; *) install_name_tool -id "@rpath/$(basename "$f")" "$f" 2>/dev/null; codesign -f -s - "$f" 2>/dev/null ;; esac
  done
  echo "deps listas en $DEPS/lib"
}

step_patch() {
  # Parches SeventySeven sobre el código de CrossOver (se publican en patches/ por la LGPL)
  for p in "$ROOT/patches/"*.patch; do
    [ -e "$p" ] || continue
    if patch -d "$SRC" -p1 -N --dry-run -s < "$p" >/dev/null 2>&1; then patch -d "$SRC" -p1 -N -s < "$p" && echo "aplicado $(basename "$p")"; else echo "ya aplicado: $(basename "$p")"; fi
  done
}

step_configure() {
  step_patch
  step_deps
  mkdir -p "$BUILD"
  cd "$BUILD"
  arch -x86_64 /bin/bash -c "
    export PATH='$PATH' DEVELOPER_DIR='$DEVELOPER_DIR' MACOSX_DEPLOYMENT_TARGET='$MACOSX_DEPLOYMENT_TARGET'
    '$SRC/configure' \
      --prefix='$PREFIX' \
      --enable-archs=i386,x86_64 \
      --disable-tests \
      --disable-winedbg \
      --with-coreaudio --with-freetype --with-gnutls --with-opencl --with-vulkan --without-sdl --with-mingw \
      --without-x --without-wayland --without-alsa --without-capi --without-dbus --without-oss \
      --without-pulse --without-udev --without-v4l2 --without-sane --without-krb5 --without-netapi \
      --without-pcap --without-gphoto --without-usb --without-unwind --without-pcsclite \
      --without-gstreamer --without-inotify --without-cups --without-ffmpeg \
      CC='$CC' CXX='$CXX' \
      FREETYPE_CFLAGS='$FREETYPE_CFLAGS' FREETYPE_LIBS='$FREETYPE_LIBS' \
      GNUTLS_CFLAGS='$GNUTLS_CFLAGS' GNUTLS_LIBS='$GNUTLS_LIBS' \
      SDL2_CFLAGS='$SDL2_CFLAGS' SDL2_LIBS='$SDL2_LIBS' \
      CPPFLAGS='$CPPFLAGS' LDFLAGS='$LDFLAGS'
  "
}

step_build() {
  cd "$BUILD"
  # macOS borra DYLD_* al pasar por /bin/bash; las herramientas buscan las .dylib en la carpeta actual
  for f in "$DEPS/lib/"*.dylib; do ln -sf "$f" "$BUILD/$(basename "$f")"; done
  # Las herramientas de compilación (sfnt2fon, etc.) cargan freetype al ejecutarse
  arch -x86_64 /bin/bash -c "export PATH='$PATH' DEVELOPER_DIR='$DEVELOPER_DIR' MACOSX_DEPLOYMENT_TARGET='$MACOSX_DEPLOYMENT_TARGET' DYLD_FALLBACK_LIBRARY_PATH='$DEPS/lib:/usr/lib'; make -j$JOBS"
}

step_install() {
  cd "$BUILD"
  arch -x86_64 /bin/bash -c "export PATH='$PATH'; make install-lib"
  mkdir -p "$PREFIX/lib"
  cp -a "$DEPS/lib/"*.dylib "$PREFIX/lib/"
  # Vulkan → MoltenVK
  mkdir -p "$PREFIX/share/vulkan/icd.d"
  printf '{\n  "file_format_version": "1.0.0",\n  "ICD": { "library_path": "%s/lib/libMVK.dylib", "api_version": "1.4.0" }\n}\n' "$PREFIX" \
    > "$PREFIX/share/vulkan/icd.d/MoltenVK_icd.json"
  # DXMT (D3D11 → Metal) dentro del motor: necesario para que Steam (CEF/ANGLE) dibuje su ventana en Wine 11.
  local X="$HOME/Library/Application Support/SeventySeven/runtime/dxmt/v0.81"
  if [ -d "$X" ]; then
    mkdir -p "$PREFIX/lib/wine/dxmt-backup"
    for d in d3d11 dxgi d3d10core; do
      cp -n "$PREFIX/lib/wine/x86_64-windows/$d.dll" "$PREFIX/lib/wine/dxmt-backup/$d.x64.dll" 2>/dev/null || true
      cp -n "$PREFIX/lib/wine/i386-windows/$d.dll" "$PREFIX/lib/wine/dxmt-backup/$d.x86.dll" 2>/dev/null || true
    done
    for d in d3d11 dxgi d3d10core winemetal; do
      cp "$X/x86_64-windows/$d.dll" "$PREFIX/lib/wine/x86_64-windows/"; cp "$X/i386-windows/$d.dll" "$PREFIX/lib/wine/i386-windows/"
    done
    cp "$X/x86_64-unix/winemetal.so" "$PREFIX/lib/wine/x86_64-unix/"
  fi
  echo "SeventySeven Engine instalado en $PREFIX"
}

case "${1:-all}" in
  deps) step_deps ;;
  patch) step_patch ;;
  configure) step_configure ;;
  build) step_build ;;
  install) step_install ;;
  all) step_configure && step_build && step_install ;;
  *) echo "uso: $0 deps|configure|build|install|all"; exit 1 ;;
esac
