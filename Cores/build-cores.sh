#!/usr/bin/env bash
# Compila los núcleos de Kairo desde sus submódulos (Cores/<núcleo>/src):
# mGBA (Game Boy Advance), Nestopia UE (NES) y bsnes (Super Nintendo).
#
# Uso: Cores/build-cores.sh [--only mgba|nestopia|bsnes] [--xcode]
#
# Deja en ${KAIRO_CORES_BUILD_DIR:-<repo>/Cores/build}:
#   macos/<núcleo>_libretro.dylib      para las pruebas en la Mac (arm64, macOS 14.0)
#   xcframeworks/<Nombre>.xcframework   para la app: iPhone y simulador (arm64, iOS 17.0)
#   stamps/<núcleo>.stamp               commit del núcleo, huella de este script y versión de Xcode
#   logs/<núcleo>-<parte>.log           salida completa de cada compilación
# Un núcleo se vuelve a compilar solo si cambia su sello.
#
# --xcode es para la fase "Núcleos" del proyecto de Xcode: si faltan los XCFrameworks pide
# correr Scripts/bootstrap.sh, porque compilar todo desde Xcode tarda mucho y no muestra avance.
#
# Corre con el bash 3.2 que trae macOS.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SELF="$ROOT/Cores/build-cores.sh"
BUILD="${KAIRO_CORES_BUILD_DIR:-$ROOT/Cores/build}"
ONLY=""
XCODE=0

usage() { echo "Uso: Cores/build-cores.sh [--only mgba|nestopia|bsnes] [--xcode]"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --only) [ $# -ge 2 ] || { usage >&2; exit 2; }; ONLY=$2; shift 2 ;;
    --xcode) XCODE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
case "$ONLY" in "" | mgba | nestopia | bsnes) ;; *) usage >&2; exit 2 ;; esac
CORES=${ONLY:-mgba nestopia bsnes}

framework_name() { case "$1" in mgba) echo MGBA ;; nestopia) echo Nestopia ;; bsnes) echo BSNES ;; esac; }
label() { case "$1" in mgba) echo mGBA ;; nestopia) echo Nestopia ;; bsnes) echo bsnes ;; esac; }

if [ "$XCODE" = 1 ]; then
  for core in $CORES; do
    if [ ! -f "$BUILD/xcframeworks/$(framework_name "$core").xcframework/Info.plist" ]; then
      echo "error: Faltan los núcleos de Kairo. Abre la Terminal en la carpeta de Kairo y corre Scripts/bootstrap.sh" >&2
      exit 1
    fi
  done
  # Las variables que Xcode le pasa a la fase (SDKROOT, ARCHS, *_DEPLOYMENT_TARGET…) se
  # mezclarían con las de cada parte: se sigue en un ambiente limpio, con la misma Xcode.
  exec env -i HOME="$HOME" PATH="/opt/homebrew/bin:/usr/local/bin:$PATH" \
    KAIRO_CORES_BUILD_DIR="$BUILD" ${DEVELOPER_DIR:+DEVELOPER_DIR="$DEVELOPER_DIR"} \
    "$SELF" ${ONLY:+--only "$ONLY"}
fi

for tool in cmake make rsync xcrun xcodebuild; do
  command -v "$tool" >/dev/null 2>&1 || { echo "error: falta $tool. Corre Scripts/bootstrap.sh" >&2; exit 1; }
done

# Si algo falla, muestra el final del registro de lo que se estaba compilando.
CURRENT_LOG=""
CURRENT_WHAT=""
on_exit() {
  local rc=$?
  if [ "$rc" -ne 0 ] && [ -n "$CURRENT_LOG" ] && [ -s "$CURRENT_LOG" ]; then
    echo "error: falló la compilación de $CURRENT_WHAT. Registro completo: $CURRENT_LOG" >&2
    if grep -q "error:" "$CURRENT_LOG"; then
      # Primero los errores (con unas líneas de contexto), que se pierden entre las advertencias.
      grep -A4 "error:" "$CURRENT_LOG" | head -n 80 >&2
    else
      tail -n 60 "$CURRENT_LOG" >&2
    fi
  fi
  exit "$rc"
}
trap on_exit EXIT

JOBS=$(sysctl -n hw.ncpu)
SCRIPT_HASH=$(shasum -a 256 "$SELF" | cut -d' ' -f1)
XCODE_HASH=$(xcodebuild -version | shasum -a 256 | cut -d' ' -f1)

stamp_for() {
  local src="$ROOT/Cores/$1/src"
  if [ ! -e "$src/.git" ]; then
    echo "error: falta el código de $(label "$1") en $src. Corre: git submodule update --init --recursive" >&2
    return 1
  fi
  printf 'commit %s\nscript %s\nxcode %s\n' "$(git -C "$src" rev-parse HEAD)" "$SCRIPT_HASH" "$XCODE_HASH"
}

sdk_of() { case "$1" in ios) echo iphoneos ;; sim) echo iphonesimulator ;; mac) echo macosx ;; esac; }
triple_of() {
  case "$1" in
    ios) echo arm64-apple-ios17.0 ;;
    sim) echo arm64-apple-ios17.0-simulator ;;
    mac) echo arm64-apple-macos14.0 ;;
  esac
}

# build_part NÚCLEO PARTE: compila una parte (ios, sim o mac) y deja la ruta del dylib en DYLIB.
build_part() {
  local core=$1 part=$2 sdk triple sdkpath clang clangxx cc cxx w platform_args git_version
  sdk=$(sdk_of "$part")
  triple=$(triple_of "$part")
  sdkpath=$(xcrun --sdk "$sdk" --show-sdk-path)
  clang=$(xcrun --sdk "$sdk" -f clang)
  clangxx=$(xcrun --sdk "$sdk" -f clang++)
  cc="$clang -target $triple -isysroot $sdkpath"
  cxx="$clangxx -target $triple -isysroot $sdkpath -Wl,-headerpad_max_install_names"
  w="$BUILD/work/$core/$part"
  # Nestopia y bsnes arman su versión con `git rev-parse` en la carpeta donde compilan. La
  # copia no tiene .git, así que git subiría hasta Kairo: se les pasa el commit de su código.
  git_version="\" $(git -C "$ROOT/Cores/$core/src" rev-parse --short HEAD)\""
  CURRENT_LOG="$BUILD/logs/$core-$part.log"
  CURRENT_WHAT="$(label "$core") ($part)"
  : > "$CURRENT_LOG"

  case "$core" in
    mgba)
      if [ "$part" = mac ]; then
        platform_args="-DCMAKE_OSX_DEPLOYMENT_TARGET=14.0"
      else
        # Sin try_compile estático: las pruebas de funciones de mGBA enlazan de verdad
        # (con try_compile estático todas "existen" y falta popcount32).
        platform_args="-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0"
      fi
      rm -rf "$w"
      # platform_args son varias opciones: va sin comillas a propósito.
      cmake -S "$ROOT/Cores/mgba/src" -B "$w" -DCMAKE_BUILD_TYPE=Release \
        -DLIBMGBA_ONLY=ON -DBUILD_LIBRETRO=ON \
        -DCMAKE_C_COMPILER="$clang" -DCMAKE_C_COMPILER_TARGET="$triple" \
        -DCMAKE_CXX_COMPILER="$clangxx" -DCMAKE_CXX_COMPILER_TARGET="$triple" \
        -DCMAKE_OSX_SYSROOT="$sdkpath" -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_SHARED_LINKER_FLAGS=-Wl,-headerpad_max_install_names \
        $platform_args >>"$CURRENT_LOG" 2>&1
      cmake --build "$w" --target mgba_libretro -j "$JOBS" >>"$CURRENT_LOG" 2>&1
      DYLIB="$w/mgba_libretro.dylib"
      ;;
    nestopia)
      # Se compila en una copia para no ensuciar el submódulo.
      mkdir -p "$w"
      rsync -a --delete --exclude .git "$ROOT/Cores/nestopia/src/" "$w/"
      make -C "$w/libretro" -j "$JOBS" platform=osx CROSS_COMPILE=1 \
        LIBRETRO_APPLE_PLATFORM="$triple" LIBRETRO_APPLE_ISYSROOT="$sdkpath" \
        GIT_VERSION="$git_version" CC="$cc" CXX="$cxx" >>"$CURRENT_LOG" 2>&1
      DYLIB="$w/libretro/nestopia_libretro.dylib"
      ;;
    bsnes)
      # nall especializa std::is_signed e is_unsigned para los enteros de 128 bits, y la
      # libc++ de Xcode 26 lo marca como error (-Winvalid-specialization). La respuesta de
      # libc++ para esos tipos es la misma, así que basta con apagar el aviso.
      cxx="$cxx -Wno-invalid-specialization"
      mkdir -p "$w"
      rsync -a --delete --exclude .git "$ROOT/Cores/bsnes/src/" "$w/"
      if [ "$part" = mac ]; then
        make -C "$w" -j "$JOBS" platform=osx fpic=-fPIC GIT_VERSION="$git_version" \
          CC="$cc" CXX="$cxx" >>"$CURRENT_LOG" 2>&1
        DYLIB="$w/bsnes_libretro.dylib"
      else
        make -C "$w" -j "$JOBS" platform=ios-arm64 IOSSDK="$sdkpath" IPHONEMINVER= \
          GIT_VERSION="$git_version" CC="$cc" CXX="$cxx" >>"$CURRENT_LOG" 2>&1
        DYLIB="$w/bsnes_libretro_ios.dylib"
      fi
      ;;
  esac
  if [ ! -f "$DYLIB" ]; then
    echo "no apareció $DYLIB" >>"$CURRENT_LOG"
    return 1
  fi
}

# make_framework NÚCLEO PARTE DYLIB: arma <Nombre>.framework (ios o sim) y deja su ruta en FRAMEWORK.
make_framework() {
  local core=$1 part=$2 dylib=$3 name platform fw
  name=$(framework_name "$core")
  case "$part" in ios) platform=iPhoneOS ;; sim) platform=iPhoneSimulator ;; esac
  fw="$BUILD/work/$core/frameworks/$part/$name.framework"
  rm -rf "$fw"
  mkdir -p "$fw"
  cp "$dylib" "$fw/$name"
  install_name_tool -id "@rpath/$name.framework/$name" "$fw/$name" >>"$CURRENT_LOG" 2>&1
  cat > "$fw/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleExecutable</key>
	<string>$name</string>
	<key>CFBundleIdentifier</key>
	<string>app.kairo.core.$core</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>$name</string>
	<key>CFBundlePackageType</key>
	<string>FMWK</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>CFBundleSupportedPlatforms</key>
	<array>
		<string>$platform</string>
	</array>
	<key>MinimumOSVersion</key>
	<string>17.0</string>
</dict>
</plist>
PLIST
  plutil -lint -s "$fw/Info.plist"
  codesign --force --sign - "$fw" >>"$CURRENT_LOG" 2>&1
  FRAMEWORK=$fw
}

mkdir -p "$BUILD/stamps" "$BUILD/logs" "$BUILD/macos" "$BUILD/xcframeworks"

for core in $CORES; do
  name=$(framework_name "$core")
  stamp=$(stamp_for "$core")
  stamp_file="$BUILD/stamps/$core.stamp"
  xcframework="$BUILD/xcframeworks/$name.xcframework"
  mac_dylib="$BUILD/macos/${core}_libretro.dylib"

  if [ -f "$stamp_file" ] && [ "$(cat "$stamp_file")" = "$stamp" ] \
    && [ -f "$mac_dylib" ] && [ -f "$xcframework/Info.plist" ]; then
    echo "$(label "$core"): al día"
    continue
  fi

  echo "$(label "$core"): compilando"
  rm -f "$stamp_file"

  build_part "$core" ios
  make_framework "$core" ios "$DYLIB"
  ios_framework=$FRAMEWORK

  build_part "$core" sim
  make_framework "$core" sim "$DYLIB"
  sim_framework=$FRAMEWORK

  build_part "$core" mac
  rm -f "$mac_dylib"   # archivo nuevo, no se sobrescribe un binario firmado
  cp "$DYLIB" "$mac_dylib"
  codesign --force --sign - "$mac_dylib" >>"$CURRENT_LOG" 2>&1

  CURRENT_LOG="$BUILD/logs/$core-xcframework.log"
  CURRENT_WHAT="$(label "$core") (XCFramework)"
  rm -rf "$xcframework"
  xcodebuild -create-xcframework -framework "$ios_framework" -framework "$sim_framework" \
    -output "$xcframework" >"$CURRENT_LOG" 2>&1

  printf '%s\n' "$stamp" > "$stamp_file"
  rm -rf "$BUILD/work/$core"
  CURRENT_LOG=""
  echo "$(label "$core"): listo"
done
