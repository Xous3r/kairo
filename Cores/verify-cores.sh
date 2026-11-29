#!/usr/bin/env bash
# Revisa que los núcleos que arma Cores/build-cores.sh estén completos y bien armados:
# el dylib de Mac (para las pruebas) y el XCFramework de cada núcleo (iPhone y simulador).
#
# Uso: Cores/verify-cores.sh
# Lee ${KAIRO_CORES_BUILD_DIR:-<repo>/Cores/build}. Corre en macOS (usa xcrun, plutil y jq).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${KAIRO_CORES_BUILD_DIR:-$ROOT/Cores/build}"
CORES="mgba nestopia bsnes"
SYMBOLS="_retro_api_version _retro_get_system_info _retro_run _retro_serialize"

fail() { echo "error: $*" >&2; exit 1; }

framework_name() {
  case "$1" in mgba) echo MGBA ;; nestopia) echo Nestopia ;; bsnes) echo BSNES ;; esac
}

# check_build ARCHIVO PLATAFORMA MINOS: lee LC_BUILD_VERSION con vtool.
check_build() {
  local out
  out=$(xcrun vtool -show-build "$1" 2>&1) || fail "vtool no pudo leer $1: $out"
  grep -Eq "^[[:space:]]*platform[[:space:]]+$2\$" <<<"$out" \
    || fail "$1 no es para $2 ($(grep -E 'platform' <<<"$out" | xargs))"
  grep -Eq "^[[:space:]]*minos[[:space:]]+$3\$" <<<"$out" \
    || fail "$1 no pide $3 como mínimo ($(grep -E 'minos' <<<"$out" | xargs))"
}

check_arm64() {
  local archs
  archs=$(lipo -archs "$1" 2>&1) || fail "lipo no pudo leer $1: $archs"
  [ "$archs" = arm64 ] || fail "$1 trae las arquitecturas «${archs}» en vez de solo arm64"
}

check_symbols() {
  local exported sym
  exported=$(nm -gU "$1" | awk '{print $NF}')
  for sym in $SYMBOLS; do
    grep -qx "$sym" <<<"$exported" || fail "a $1 le falta la función $sym"
  done
}

check_signature() {
  codesign -v "$1" 2>/dev/null || fail "la firma de $1 no es válida"
}

plist_value() { # ARCHIVO CLAVE
  plutil -extract "$2" raw -o - "$1" 2>/dev/null || echo "(sin $2)"
}

for core in $CORES; do
  name=$(framework_name "$core")

  dylib="$BUILD/macos/${core}_libretro.dylib"
  [ -f "$dylib" ] || fail "falta $dylib"
  check_build "$dylib" MACOS 14.0
  check_arm64 "$dylib"
  check_symbols "$dylib"
  check_signature "$dylib"

  xc="$BUILD/xcframeworks/$name.xcframework"
  [ -f "$xc/Info.plist" ] || fail "falta $xc/Info.plist"
  ids=$(plutil -convert json -o - "$xc/Info.plist" | jq -r '[.AvailableLibraries[].LibraryIdentifier] | sort | join(" ")')
  [ "$ids" = "ios-arm64 ios-arm64-simulator" ] \
    || fail "$xc trae las partes «${ids}» en vez de «ios-arm64 ios-arm64-simulator»"

  for part in ios-arm64 ios-arm64-simulator; do
    fw="$xc/$part/$name.framework"
    bin="$fw/$name"
    [ -f "$bin" ] || fail "falta $bin"
    if [ "$part" = ios-arm64 ]; then check_build "$bin" IOS 17.0; else check_build "$bin" IOSSIMULATOR 17.0; fi
    check_arm64 "$bin"
    check_symbols "$bin"
    install_name=$(otool -D "$bin" | tail -n 1)
    [ "$install_name" = "@rpath/$name.framework/$name" ] \
      || fail "$bin tiene el install name «${install_name}» en vez de «@rpath/${name}.framework/${name}»"
    check_signature "$fw"
    [ "$(plist_value "$fw/Info.plist" CFBundleExecutable)" = "$name" ] || fail "$fw/Info.plist: CFBundleExecutable no es $name"
    [ "$(plist_value "$fw/Info.plist" CFBundlePackageType)" = FMWK ] || fail "$fw/Info.plist: CFBundlePackageType no es FMWK"
    [ "$(plist_value "$fw/Info.plist" MinimumOSVersion)" = 17.0 ] || fail "$fw/Info.plist: MinimumOSVersion no es 17.0"
  done
done

echo "Núcleos verificados: mGBA, Nestopia, bsnes"
