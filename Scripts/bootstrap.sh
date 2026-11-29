#!/usr/bin/env bash
# Prepara una Mac para compilar Kairo. No hace preguntas, así corre igual en la Mac, en CI y
# por Remote Control:
#   1. revisa macOS y Xcode (16 o más nuevo)
#   2. revisa Homebrew (si falta, explica cómo instalarlo; no lo instala solo)
#   3. instala cmake y xcodegen si faltan
#   4. trae los submódulos de los núcleos
#   5. compila los núcleos con Cores/build-cores.sh (solo lo que cambió)
#   6. genera Kairo.xcodeproj con XcodeGen
#   7. con --team y --bundle-id, guarda la firma en Config/Signing.local.xcconfig
#
# Corre con el bash 3.2 que trae macOS.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SIGNING="Config/Signing.local.xcconfig"

usage() {
  cat <<'EOF'
Uso: Scripts/bootstrap.sh [--team <TEAM_ID> --bundle-id <ID>] [--help]

Prepara esta Mac para compilar Kairo: revisa Xcode y Homebrew, instala cmake y xcodegen
si faltan, trae y compila los núcleos y genera Kairo.xcodeproj.

  --team <TEAM_ID>   tu Team ID de Apple: 10 letras mayúsculas o números
  --bundle-id <ID>   el identificador de tu app, por ejemplo io.github.tuusuario.kairo
                     (van juntos y quedan en Config/Signing.local.xcconfig, fuera de git)
  --help             muestra esta ayuda
EOF
}

fail() {
  echo "$*" >&2
  exit 1
}

step() { printf '\n==> %s\n' "$*"; }

# Los argumentos se revisan antes de tocar nada.
TEAM=""
BUNDLE_ID=""
while [ $# -gt 0 ]; do
  case "$1" in
    --team)
      case "${2:-}" in "" | -*) fail "Falta el Team ID después de --team." ;; esac
      TEAM=$2
      shift 2
      ;;
    --bundle-id)
      case "${2:-}" in "" | -*) fail "Falta el bundle ID después de --bundle-id." ;; esac
      BUNDLE_ID=$2
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      fail "No conozco la opción «$1»."
      ;;
  esac
done
if [ -n "$TEAM" ] || [ -n "$BUNDLE_ID" ]; then
  if [ -z "$TEAM" ] || [ -z "$BUNDLE_ID" ]; then fail "Usa --team y --bundle-id juntos."; fi
  team_re='^[A-Z0-9]{10}$'
  [[ $TEAM =~ $team_re ]] ||
    fail "El Team ID tiene 10 letras o números, con las letras en mayúscula (por ejemplo ABCDE12345). Recibí «${TEAM}»."
  bundle_re='^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$'
  [[ $BUNDLE_ID =~ $bundle_re ]] ||
    fail "El bundle ID son letras, números o guiones separados por puntos (por ejemplo io.github.tuusuario.kairo). Recibí «${BUNDLE_ID}»."
fi

cd "$ROOT"

step "Revisando macOS y Xcode"
[ "$(uname -s)" = Darwin ] || fail "Kairo se compila en una Mac, y este equipo no tiene macOS."
if ! xcode_out=$(xcodebuild -version 2>&1); then
  echo "$xcode_out" >&2
  fail "No pude usar Xcode. Instálalo desde el App Store y ábrelo una vez para aceptar la licencia. Si ya lo tienes, corre: sudo xcode-select -s /Applications/Xcode.app"
fi
xcode_version=$(echo "$xcode_out" | awk '$1 == "Xcode" { print $2 }')
xcode_major=${xcode_version%%.*}
case "$xcode_major" in "" | *[!0-9]*) fail "No pude leer la versión de Xcode en: $xcode_out" ;; esac
[ "$xcode_major" -ge 16 ] ||
  fail "Kairo necesita Xcode 16 o más nuevo, y esta Mac tiene Xcode $xcode_version. Actualízalo desde el App Store."
echo "macOS $(sw_vers -productVersion), Xcode $xcode_version"
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" != 1 ]; then
  echo "Aviso: esta Mac no tiene Apple Silicon. Los núcleos se compilan solo para arm64, así que la app se puede instalar en el iPhone pero no abre en el simulador."
fi

# Una sesión que no carga el perfil de la Terminal (Remote Control, por ejemplo) puede no
# ver Homebrew aunque esté instalado.
step "Revisando Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$candidate" ]; then
      eval "$("$candidate" shellenv)"
      break
    fi
  done
fi
command -v brew >/dev/null 2>&1 ||
  fail "Falta Homebrew, que instala cmake y xcodegen. Instálalo con el comando que aparece en https://brew.sh y vuelve a correr Scripts/bootstrap.sh."
echo "Homebrew en $(command -v brew)"

step "Revisando cmake y xcodegen"
for tool in cmake xcodegen; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "$tool ya está en $(command -v "$tool")"
  else
    echo "Instalando $tool con Homebrew…"
    brew install "$tool"
  fi
done

step "Trayendo los núcleos (submódulos de git)"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
  fail "Esta carpeta no es un clon de git, y el ZIP de GitHub no trae los núcleos. Bájala con: git clone https://github.com/Xous3r/kairo.git"
git submodule update --init --recursive

step "Compilando los núcleos (la primera vez tarda unos minutos)"
Cores/build-cores.sh

step "Generando Kairo.xcodeproj"
xcodegen generate

if [ -n "$TEAM" ]; then
  step "Guardando tu firma en $SIGNING"
  cat >"$SIGNING" <<EOF
// Tu firma para instalar Kairo en tu iPhone. La escribió Scripts/bootstrap.sh y no va en git.
KAIRO_TEAM = $TEAM
KAIRO_BUNDLE_ID = $BUNDLE_ID
EOF
  echo "Team ID $TEAM y bundle ID $BUNDLE_ID"
elif [ ! -f "$SIGNING" ]; then
  echo
  echo "Para instalarla en tu iPhone, vuelve a correr el script con --team y --bundle-id (el README dice cómo)."
fi

echo
echo "Listo. Abre Kairo.xcodeproj y aprieta Run."
