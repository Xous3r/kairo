#!/usr/bin/env bash
# Arma Kairo.zip: una carpeta que se abre con doble clic en Xcode y se instala en el iPhone con ▶,
# sin usar la Terminal. Lleva el proyecto ya generado, los núcleos ya compilados y el bundle ID;
# el Team de cada uno se elige en Xcode, en Signing & Capabilities.
#
# Uso: Scripts/package.sh --bundle-id <ID> [--out <archivo.zip>]
#
# Antes hay que correr Scripts/bootstrap.sh, que compila los núcleos y genera Kairo.xcodeproj.
# Corre con el bash 3.2 que trae macOS.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

usage() { echo "Uso: Scripts/package.sh --bundle-id <ID> [--out <archivo.zip>]"; }

fail() {
  echo "$*" >&2
  exit 1
}

BUNDLE_ID=""
OUT="build/Kairo.zip"
while [ $# -gt 0 ]; do
  case "$1" in
    --bundle-id | --out)
      case "${2:-}" in "" | -*) usage >&2; fail "Falta el valor después de ${1}." ;; esac
      if [ "$1" = --bundle-id ]; then BUNDLE_ID=$2; else OUT=$2; fi
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      fail "No conozco la opción «${1}»."
      ;;
  esac
done
[ -n "$BUNDLE_ID" ] || { usage >&2; fail "Falta --bundle-id."; }
bundle_re='^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$'
[[ $BUNDLE_ID =~ $bundle_re ]] ||
  fail "El bundle ID son letras, números o guiones separados por puntos (por ejemplo io.github.tuusuario.kairo). Recibí «${BUNDLE_ID}»."

cd "$ROOT"
[ -f Kairo.xcodeproj/project.pbxproj ] || fail "Falta Kairo.xcodeproj. Corre Scripts/bootstrap.sh"
for name in MGBA Nestopia BSNES; do
  [ -f "Cores/build/xcframeworks/${name}.xcframework/Info.plist" ] ||
    fail "Falta ${name}.xcframework. Corre Scripts/bootstrap.sh"
done

STAGE="build/paquete/Kairo"
rm -rf build/paquete
mkdir -p "$STAGE/Config" "$STAGE/Cores/build" "$STAGE/Packages"

# Todo lo que el proyecto nombra, con las mismas rutas, y nada de lo que Xcode o SwiftPM dejan
# en cada Mac.
copy() { rsync -a --exclude .build --exclude .swiftpm --exclude xcuserdata --exclude .DS_Store "$@"; }
copy App AppTests Kairo.xcodeproj LICENSE THIRD_PARTY_NOTICES.md "$STAGE/"
copy Packages/KairoKit "$STAGE/Packages/"
copy Config/Kairo.xcconfig Config/Kairo-Info.plist "$STAGE/Config/"
copy Cores/build/xcframeworks "$STAGE/Cores/build/"
# Las licencias de los núcleos, en las rutas que nombra THIRD_PARTY_NOTICES.md.
for license in Cores/mgba/src/LICENSE Cores/nestopia/src/COPYING Cores/bsnes/src/LICENSE.txt Cores/bsnes/src/GPLv3.txt; do
  mkdir -p "$STAGE/$(dirname "$license")"
  cp "$license" "$STAGE/$license"
done

# El mismo archivo que deja bootstrap.sh, pero solo con el bundle ID.
cat >"$STAGE/Config/Signing.local.xcconfig" <<EOF
// El identificador de la app. El Team se elige en Xcode, en Signing & Capabilities.
KAIRO_BUNDLE_ID = ${BUNDLE_ID}
EOF

# La fase "Núcleos" del proyecto corre Cores/build-cores.sh. En el paquete no hay código de los
# núcleos para compilar: el de aquí solo revisa que los XCFrameworks estén.
cat >"$STAGE/Cores/build-cores.sh" <<'EOF'
#!/bin/bash
# En este paquete los núcleos ya vienen compilados en Cores/build/xcframeworks. La fase
# "Núcleos" de Xcode corre este archivo, que solo revisa que estén.
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)/build/xcframeworks"
for name in MGBA Nestopia BSNES; do
  if [ ! -f "${dir}/${name}.xcframework/Info.plist" ]; then
    echo "error: Falta ${name}.xcframework en Cores/build/xcframeworks. Vuelve a bajar Kairo.zip" >&2
    exit 1
  fi
done
EOF
chmod +x "$STAGE/Cores/build-cores.sh"

if [ -n "${GITHUB_REPOSITORY:-}" ]; then
  SOURCE="${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY}"
else
  SOURCE="$(git config --get remote.origin.url || echo "el repositorio de Kairo")"
fi
COMMIT="$(git rev-parse HEAD)"
cat >"$STAGE/LEEME.txt" <<EOF
Kairo para probar en el iPhone
==============================

Esta carpeta ya trae todo lo que Xcode necesita: el proyecto, el código y los núcleos de
emulación ya compilados. No hace falta la Terminal.

1. Abre Kairo.xcodeproj con doble clic. Si Xcode o macOS preguntan si confías en el
   proyecto o si Xcode puede usar esta carpeta, elige Abrir, Confiar o Permitir.
2. En la columna de la izquierda, haz clic en el ícono azul que dice Kairo. En el centro,
   en TARGETS, elige Kairo y abre la pestaña Signing & Capabilities. En Team, elige tu
   cuenta.
3. Conecta el iPhone. Arriba, al centro de Xcode, elige tu iPhone y presiona ▶.

Kairo no trae juegos: abre solo los tuyos.

Código fuente
-------------
Kairo es software libre, con la licencia GPL-3.0 (ver LICENSE). Este paquete sale del
commit ${COMMIT} de ${SOURCE}
Los núcleos, sus licencias y de dónde sale su código están en THIRD_PARTY_NOTICES.md.
EOF

mkdir -p "$(dirname "$OUT")"
rm -f "$OUT"
# Sin atributos extendidos ni bifurcaciones de recursos: solo los archivos, con sus permisos.
ditto -c -k --norsrc --noextattr --noacl --keepParent "$STAGE" "$OUT"
echo "Listo: ${OUT} ($(du -h "$OUT" | cut -f1))"
