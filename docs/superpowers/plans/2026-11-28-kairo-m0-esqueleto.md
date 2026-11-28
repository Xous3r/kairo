# Kairo M0 (Esqueleto): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Una app de Kairo que se instala en el iPhone 15 del dueño, con el tema del lienzo, la barra inferior, las cuatro pantallas vacías y los tres núcleos (mGBA, Nestopia UE y bsnes) compilados, incluidos y cargando. Todo se compila y se prueba en GitHub Actions.

**Architecture:** Los núcleos libretro se compilan desde submódulos con `Cores/build-cores.sh`: XCFrameworks para iPhone y simulador, y dylibs sueltos de Mac para las pruebas. La app los incrusta sin enlazarlos y los abre con `dlopen`. La lógica sin pantalla vive en `Packages/KairoKit` (LibretroC, KairoEmulation, KairoTheme) y se prueba con `swift test` en macOS. La app SwiftUI se define con XcodeGen y se prueba en el simulador.

**Tech Stack:** Swift 6, SwiftUI (iOS 17+), Swift Testing (pruebas unitarias), XCTest (pruebas de interfaz), XcodeGen 2.49, CMake y make, GitHub Actions `macos-26` (Xcode 26.6 por defecto, CMake 4.5).

**Spec:** `docs/superpowers/specs/2026-11-28-kairo-ios-design.md` (aprobado el 2026-11-28). Este plan cubre el hito **M0 Esqueleto** (§8.11). M1 a M6 tienen cada uno su propio plan, que se escribe cuando termina el anterior.

## Cómo se verifica cada paso

El ambiente de Claude es Linux, sin Swift ni Xcode. **Cada "correr" de este plan es un push a la rama `m0-esqueleto` y la lectura de CI:**

- El resultado llega como evento del pull request (suscripción en la Tarea 1). No sondear; para leer detalles:
  - `gh api "repos/Xous3r/kairo/actions/runs?branch=m0-esqueleto&per_page=1" --jq '.workflow_runs[0] | {id, status, conclusion, head_sha}'`
  - `gh api repos/Xous3r/kairo/actions/runs/<run>/jobs --jq '.jobs[0] | {id, steps: [.steps[] | {name, conclusion}]}'`
  - `gh api repos/Xous3r/kairo/actions/jobs/<job>/logs | tail -200`
  - Artefactos: `gh api repos/Xous3r/kairo/actions/runs/<run>/artifacts --jq '.artifacts[] | {id, name}'` y luego `gh api repos/Xous3r/kairo/actions/artifacts/<id>/zip > /tmp/<nombre>.zip`
- Como la prueba que falla también se ve solo en CI, cada tarea deja dos commits: la prueba (CI en rojo por la razón esperada) y la implementación (CI en verde).
- El único trabajo en la Mac del dueño es la Tarea 9. Sus pasos 1 y 2 (pedirle lo que solo él puede hacer y revisar la Mac y el iOS del iPhone) se hacen **al empezar**, en paralelo con las Tareas 1 a 8, porque el diseño pide revisar eso primero (§6). Los pasos 3 a 5 esperan a que la Tarea 8 esté en verde.
- Si CI avisa que una acción (`actions/checkout`, `actions/cache`, `actions/upload-artifact`) usa una versión de Node que ya no se soporta, súbela a la versión mayor que diga el aviso.

## Decisiones de este plan (no cambian lo que ve el dueño)

1. `Kairo.xcodeproj` **no se guarda en git**: CI lo genera en cada corrida y `Scripts/bootstrap.sh` lo genera en la Mac. El diseño (§8.8) lo guardaba, pero Claude no puede generarlo en su ambiente y el dueño igual tiene que correr bootstrap una vez para compilar los núcleos. La Tarea 4 actualiza §8.8.
2. Los núcleos de Mac son dylibs sueltos en `Cores/build/macos/`, no una tercera parte del XCFramework (§8.2): las pruebas los abren directo y un framework de Mac pide otra estructura de carpetas. Nestopia se compila con `platform=osx CROSS_COMPILE=1` (el camino de su Makefile que acepta cualquier destino, simulador incluido), no con `platform=ios-arm64`. La Tarea 1 actualiza §8.2.
3. Módulo nuevo `KairoTheme` en KairoKit para las skins. `skins.json` se mueve a ese módulo para que haya una sola copia; la Tarea 3 actualiza las referencias.
4. El Info.plist de la app se escribe a mano en `Config/Kairo-Info.plist`, fuera de `App/`, porque `App/` es una carpeta sincronizada.
5. El botón **+** (importar) de la barra inferior se esconde hasta M3. Las pantallas de M0 muestran estados vacíos sin botones.
6. Inicio muestra solo el saludo por hora, en grande. El nombre opcional llega con Ajustes (M5).
7. Dos commits por tarea (la prueba y la implementación), no uno (§8.9), porque la prueba que falla solo se ve en CI. El pull request se une a `main` con un commit de unión, sin aplastar, para que cada paso quede en la historia. La Tarea 1 actualiza §8.9.

## Global Constraints

- iPhone solamente (`TARGETED_DEVICE_FAMILY = 1`), iOS 17.0 como mínimo, solo vertical. Paquete: `.iOS(.v17)` y `.macOS(.v14)` (pruebas).
- Núcleos: mGBA (`libretro/mgba`, MPL-2.0), Nestopia UE (`libretro/nestopia`, GPL-2.0+), bsnes (`libretro/bsnes`, GPL-3.0), como submódulos en `Cores/<núcleo>/src` fijados a un commit. Snes9x queda fuera.
- Kairo es GPL-3.0, con `THIRD_PARTY_NOTICES.md`.
- La app no usa internet.
- Nunca juegos, BIOS ni firmware en el repositorio ni en la app.
- Todo texto visible y toda etiqueta de VoiceOver en español.
- Colores solo desde los tokens de `skins.json`. Skin por defecto `arcade`: fondo `#050816`, A `#FF2E63`, B `#08D9D6`, tarjetas `#252A34`, texto `#F8F3FF`.
- Letras: Chakra Petch (títulos, 500/600/700), Manrope (texto, 500/600/700/800) y Silkscreen (etiquetas pixel, 400/700), todas OFL e incluidas con su licencia.
- Barra inferior propia dibujada en SwiftUI, no la `TabView` del sistema (§8.6).
- Zonas táctiles de 44 × 44 pt o más; texto con contraste de 4,5:1 o más.
- Medidas del lienzo de 390 × 844, escaladas al ancho del teléfono (393).
- El repositorio es público: ningún dato personal en archivos (nombre, correo, país, equipos). `Config/Signing.local.xcconfig` queda fuera de git.
- Rama `m0-esqueleto` y pull request en español. Los mensajes de commit van en español y terminan con:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_015H5HYz9XC6MUu3Y1wKKT2x
  ```

## Review Focus

1. **Compilar sin haber construido los núcleos** (`Cores/build` borrado o a medias): un error en español que dice "Corre Scripts/bootstrap.sh", no un error críptico. Prueba en la Tarea 1 (paso de CI "Aviso si faltan núcleos"). Ojo: si falta la carpeta entera, Xcode puede detenerse antes de correr la fase con "There is no XCFramework found at …". Como `Kairo.xcodeproj` solo existe después de bootstrap, eso pasa solo si alguien borra `Cores/build`; el README de la Tarea 8 explica qué hacer con los dos mensajes.
2. **Un núcleo que no abre** (no incluido, mal firmado o archivo equivocado): Ajustes muestra "No se pudo cargar" en ese motor y la app sigue andando. Pruebas en la Tarea 2 (archivo de texto y núcleo equivocado) y en la Tarea 7 (filas con un núcleo no disponible).
3. **Letras que no se registran**: la app se vería con la letra del sistema sin avisar. Prueba en la Tarea 5 (cada nombre PostScript abre con `UIFont`).
4. **Barra inferior debajo del indicador de inicio, o con botones chicos**: prueba en la Tarea 6 (cada botón termina 30 pt o más arriba del borde y mide 44 × 44 o más).
5. **Volver a compilar sin cambios**: los núcleos no se recompilan y la fase de Xcode tarda segundos. Prueba en la Tarea 1 (segunda pasada con tres "al día").

## Archivos

```
.github/workflows/ci.yml              CI en macOS (crece en cada tarea)
.gitignore  .gitmodules  LICENSE  THIRD_PARTY_NOTICES.md  README.md
Cores/{mgba,nestopia,bsnes}/src       submódulos
Cores/build-cores.sh                  compila los núcleos
Cores/verify-cores.sh                 revisa lo compilado
Packages/KairoKit/Package.swift
Packages/KairoKit/Sources/LibretroC/        libretro.h y el puente del log
Packages/KairoKit/Sources/KairoEmulation/   CoreID, LibretroCoreLibrary, CoreLocator, CoreAvailability
Packages/KairoKit/Sources/KairoTheme/       RGBColor, SkinToken, Skin, SkinCatalog, Resources/skins.json
Packages/KairoKit/Tests/{LibretroCTests,KairoEmulationTests,KairoThemeTests}/
project.yml                           proyecto de XcodeGen
Config/Kairo.xcconfig  Config/Kairo-Info.plist  Config/Signing.local.xcconfig.example
App/                                  carpeta sincronizada de la app
  KairoApp.swift  RootView.swift  Greeting.swift
  Theme/{KairoFont.swift, SkinColors.swift}
  Components/{KairoTabBar.swift, KairoLogo.swift, EmptyStateCard.swift}
  Screens/{InicioView, ColeccionView, SkinsView, AjustesView, AboutCoreRow}.swift
  Resources/Assets.xcassets  Resources/Fonts/
AppTests/KairoTests/                  pruebas unitarias dentro de la app (Swift Testing)
AppTests/KairoUITests/                pruebas de interfaz (XCTest)
Scripts/bootstrap.sh  Scripts/ci-simulator.sh
```

---

### Tarea 1: Núcleos compilados y verificados en CI

**Files:**
- Create: `.gitmodules` y los submódulos:
  - `Cores/mgba/src`: `https://github.com/libretro/mgba` @ `7a12d6d4b9acb14c0ae62c9166b6a2f3d08007f6`
  - `Cores/nestopia/src`: `https://github.com/libretro/nestopia` @ `349bc90ce4963b73120104590b3d6d893c9df8ce`
  - `Cores/bsnes/src`: `https://github.com/libretro/bsnes` @ `63ee22f7af8f5d1ada295c2c98fd7bf261fa62a7`
- Create: `Cores/build-cores.sh`, `Cores/verify-cores.sh`, `.github/workflows/ci.yml`, `LICENSE`, `THIRD_PARTY_NOTICES.md`, `.gitignore`
- Modify: el spec, en el mismo commit de la implementación:
  - §8.2: la parte de Mac son dylibs sueltos en `Cores/build/macos/` (decisión 2), y la fila de Nestopia dice `libretro/Makefile` con `platform=osx CROSS_COMPILE=1`.
  - §8.9: "dos commits por tarea (la prueba y la implementación)" en vez de "un commit por tarea", y el pull request se une sin aplastar (decisión 7).

**Interfaces:**
- Produces:
  - `Cores/build-cores.sh [--only mgba|nestopia|bsnes] [--xcode]`. Carpeta de salida: `${KAIRO_CORES_BUILD_DIR:-<repo>/Cores/build}` (abajo, `$BUILD`).
  - `$BUILD/macos/{mgba,nestopia,bsnes}_libretro.dylib`: arm64, macOS 14.0, con firma ad hoc.
  - `$BUILD/xcframeworks/{MGBA,Nestopia,BSNES}.xcframework`, con las partes `ios-arm64` e `ios-arm64-simulator`. Cada parte trae `<Nombre>.framework/<Nombre>`: iOS 17.0, install name `@rpath/<Nombre>.framework/<Nombre>`, firma ad hoc.
  - Una línea por núcleo en la salida: `mGBA: al día`, o `mGBA: compilando` y después `mGBA: listo` (igual con `Nestopia` y `bsnes`).
  - Con `--xcode` (la fase de Xcode): si falta algún XCFramework, imprime en stderr `error: Faltan los núcleos de Kairo. Abre la Terminal en la carpeta de Kairo y corre Scripts/bootstrap.sh` y sale con 1, sin compilar nada. Si están, sigue igual que sin `--xcode`: recompila solo lo que no esté al día.

- [ ] **Step 1: Rama, submódulos, licencias y `.gitignore`**

```bash
git switch -c m0-esqueleto
git submodule add https://github.com/libretro/mgba Cores/mgba/src
git -C Cores/mgba/src checkout 7a12d6d4b9acb14c0ae62c9166b6a2f3d08007f6
# lo mismo para nestopia y bsnes con sus commits
curl -sL https://raw.githubusercontent.com/spdx/license-list-data/main/text/GPL-3.0-only.txt -o LICENSE
```

- `THIRD_PARTY_NOTICES.md` lleva una sección por núcleo: nombre, repositorio, commit, licencia y la ruta de su archivo de licencia dentro del submódulo (confírmala con `ls Cores/*/src`). Las Tareas 2 y 5 suman libretro.h y las letras.
- `.gitignore`:
  ```
  Cores/build/
  build/
  DerivedData/
  Kairo.xcodeproj/
  xcuserdata/
  *.xcuserstate
  .DS_Store
  .build/
  .swiftpm/
  Config/Signing.local.xcconfig
  ```

- [ ] **Step 2: Escribir la prueba `Cores/verify-cores.sh`**

Para cada núcleo (`mgba`→`MGBA`, `nestopia`→`Nestopia`, `bsnes`→`BSNES`), revisa:
- El dylib de Mac existe. `xcrun vtool -show-build` dice `platform MACOS` y `minos 14.0`, `lipo -archs` da `arm64`, y `nm -gU` incluye `_retro_api_version`, `_retro_get_system_info`, `_retro_run` y `_retro_serialize`.
- En el `Info.plist` del XCFramework, los `LibraryIdentifier` son exactamente `ios-arm64` e `ios-arm64-simulator` (usar `plutil -extract`).
- El binario de `ios-arm64` dice `platform IOS` y `minos 17.0`; el del simulador, `platform IOSSIMULATOR` y `minos 17.0`. En los dos, `otool -D` da `@rpath/<Nombre>.framework/<Nombre>` y `codesign -v` pasa.
- El `Info.plist` de cada framework tiene `CFBundleExecutable` = `<Nombre>`, `CFBundlePackageType` = `FMWK` y `MinimumOSVersion` = `17.0`.

En cada falla imprime `error: <qué falta y dónde>` y sale con 1. Si todo está bien imprime `Núcleos verificados: mGBA, Nestopia, bsnes`.

- [ ] **Step 3: Primera versión de `.github/workflows/ci.yml` y verificar que falla**

```yaml
name: CI
on:
  push:
  pull_request:
    branches: [main]
  workflow_dispatch:
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true
jobs:
  build:
    # Los pull requests desde este mismo repositorio ya corren con el push; así no corre dos veces.
    if: github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name != github.repository
    runs-on: macos-26
    timeout-minutes: 120
    steps:
      - uses: actions/checkout@v4
        with: { submodules: recursive }
      - name: Versiones
        run: sw_vers && xcodebuild -version && cmake --version
      - name: Verificar núcleos
        run: Cores/verify-cores.sh
```

Commit (`Núcleos: submódulos, licencias y prueba de verificación`), luego push. Abre el pull request en borrador y suscríbete a su actividad:

```bash
gh api repos/Xous3r/kairo/pulls -f title="M0: esqueleto de Kairo" -f head=m0-esqueleto -f base=main -F draft=true -f body="<resumen en español del hito, con el enlace a este plan y el pie de atribución de PR>"
```

Expected: CI en rojo en "Verificar núcleos", con `error: falta …/Cores/build/macos/mgba_libretro.dylib`.

- [ ] **Step 4: Implementar `Cores/build-cores.sh`**

- **Sello:** `$BUILD/stamps/<núcleo>.stamp` guarda `git -C Cores/<núcleo>/src rev-parse HEAD`, `shasum -a 256 Cores/build-cores.sh` y `xcodebuild -version | shasum`. Si coincide y existen las salidas, imprime `<Nombre>: al día` y no compila.
- **Ambiente:** con `--xcode`, primero `PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"` y la revisión de que estén los XCFrameworks. Si después hay que recompilar algo, el script se vuelve a llamar a sí mismo sin `--xcode` dentro de `env -i HOME="$HOME" PATH="$PATH" KAIRO_CORES_BUILD_DIR="$BUILD"`, para que las variables de Xcode (`SDKROOT`, `ARCHS`, `*_DEPLOYMENT_TARGET`) no se mezclen con las de cada parte. Usa `JOBS=$(sysctl -n hw.ncpu)`.
- **Limpieza:** cuando un núcleo termina bien, borra `$BUILD/work/<núcleo>`, así la caché de CI guarda solo los frameworks y los dylibs.
- **Partes:** cada núcleo se compila tres veces, en `$BUILD/work/<núcleo>/<parte>`:

```bash
# parte  SDK              TRIPLE
# ios    iphoneos         arm64-apple-ios17.0
# sim    iphonesimulator  arm64-apple-ios17.0-simulator
# mac    macosx           arm64-apple-macos14.0
SDKPATH=$(xcrun --sdk "$SDK" --show-sdk-path)
CC="$(xcrun --sdk "$SDK" -f clang) -target $TRIPLE -isysroot $SDKPATH"
CXX="$(xcrun --sdk "$SDK" -f clang++) -target $TRIPLE -isysroot $SDKPATH -Wl,-headerpad_max_install_names"

# mGBA: CMake fuera del árbol
cmake -S Cores/mgba/src -B "$W" -DCMAKE_BUILD_TYPE=Release -DLIBMGBA_ONLY=ON -DBUILD_LIBRETRO=ON \
  -DCMAKE_C_COMPILER="$(xcrun --sdk "$SDK" -f clang)" -DCMAKE_C_COMPILER_TARGET="$TRIPLE" \
  -DCMAKE_OSX_SYSROOT="$SDKPATH" -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_SHARED_LINKER_FLAGS=-Wl,-headerpad_max_install_names \
  $( [ "$PARTE" = mac ] && echo -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0 \
     || echo -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY )
cmake --build "$W" --target mgba_libretro -j "$JOBS"          # → $W/mgba_libretro.dylib

# Nestopia: make en una copia del código (no ensucia el submódulo)
rsync -a --delete --exclude .git Cores/nestopia/src/ "$W/"
make -C "$W/libretro" -j "$JOBS" platform=osx CROSS_COMPILE=1 \
  LIBRETRO_APPLE_PLATFORM="$TRIPLE" LIBRETRO_APPLE_ISYSROOT="$SDKPATH" CC="$CC" CXX="$CXX"
                                                              # → $W/libretro/nestopia_libretro.dylib
# bsnes: make en una copia del código
rsync -a --delete --exclude .git Cores/bsnes/src/ "$W/"
make -C "$W" -j "$JOBS" platform=ios-arm64 IOSSDK="$SDKPATH" IPHONEMINVER= CC="$CC" CXX="$CXX"   # ios y sim → bsnes_libretro_ios.dylib
make -C "$W" -j "$JOBS" platform=osx fpic=-fPIC CC="$CC" CXX="$CXX"                              # mac → bsnes_libretro.dylib
```

- **Framework (ios y sim):**
  1. Copia el dylib a `<Nombre>.framework/<Nombre>` y corre `install_name_tool -id @rpath/<Nombre>.framework/<Nombre>`.
  2. Escribe el `Info.plist` con `plutil`: `CFBundleExecutable`, `CFBundleIdentifier` = `app.kairo.core.<núcleo>`, `CFBundleName`, `CFBundlePackageType` = `FMWK`, `CFBundleShortVersionString` = `1.0`, `CFBundleVersion` = `1`, `CFBundleInfoDictionaryVersion` = `6.0`, `CFBundleSupportedPlatforms` = `[iPhoneOS]` o `[iPhoneSimulator]`, `MinimumOSVersion` = `17.0`.
  3. Firma con `codesign --force --sign -`.
  4. Arma el XCFramework con `xcodebuild -create-xcframework -framework <ios> -framework <sim> -output $BUILD/xcframeworks/<Nombre>.xcframework`, borrando antes el anterior.
- **Mac:** copia el dylib a `$BUILD/macos/<núcleo>_libretro.dylib` y fírmalo ad hoc.
- **Si CMake falla en la prueba del compilador para iOS:** lo primero que hay que revisar es `CMAKE_TRY_COMPILE_TARGET_TYPE`.

- [ ] **Step 5: Completar CI**

Agrega, antes de "Verificar núcleos":

```yaml
      - name: Clave de núcleos
        id: key
        run: echo "key=cores-v1-$(git submodule status | shasum | cut -c1-12)-$(shasum Cores/build-cores.sh | cut -c1-12)-$(xcodebuild -version | shasum | cut -c1-12)" >> "$GITHUB_OUTPUT"
      - uses: actions/cache@v4
        with: { path: Cores/build, key: "${{ steps.key.outputs.key }}" }
      - name: Núcleos
        run: Cores/build-cores.sh
```

Y después de "Verificar núcleos":

```yaml
      - name: Núcleos al día (segunda pasada)
        run: mkdir -p build && Cores/build-cores.sh | tee build/segunda.txt && test "$(grep -c ': al día' build/segunda.txt)" -eq 3
      - name: Aviso si faltan núcleos
        run: |
          if KAIRO_CORES_BUILD_DIR="$RUNNER_TEMP/vacio" Cores/build-cores.sh --xcode 2> build/aviso.txt; then exit 1; fi
          grep -q "Scripts/bootstrap.sh" build/aviso.txt
```

- [ ] **Step 6: Commit, push y verificar**

Commit: `Núcleos: compilación para iPhone, simulador y Mac`. Expected: CI en verde; la segunda pasada imprime tres "al día". La primera corrida sin caché puede tardar alrededor de media hora.

---

### Tarea 2: LibretroC y carga de núcleos en Swift

**Files:**
- Create: `Packages/KairoKit/Package.swift`
- Create: `Sources/LibretroC/include/libretro.h` (de `libretro/libretro-common` @ `ae22debd425c33fe355ac2e51d9a140d7e8b3fa6`, `include/libretro.h`, MIT; agrégalo a `THIRD_PARTY_NOTICES.md`), `Sources/LibretroC/include/kairo_log.h`, `Sources/LibretroC/kairo_log.c`
- Create: `Sources/KairoEmulation/{CoreID.swift, CoreSystemInfo.swift, LibretroCoreLibrary.swift, CoreLocator.swift, CoreAvailability.swift}`
- Test: `Tests/LibretroCTests/KairoLogTests.swift`, `Tests/KairoEmulationTests/CoreLoadingTests.swift`
- Modify: `.github/workflows/ci.yml` (paso "Pruebas de KairoKit": `swift test --package-path Packages/KairoKit`, después de "Aviso si faltan núcleos")

(Las rutas `Sources/` y `Tests/` son relativas a `Packages/KairoKit/`.)

**Interfaces:**
- Consumes: `Cores/build/macos/*_libretro.dylib` (Tarea 1).
- Produces:
  - C:
    - `typedef void (*kairo_log_handler_t)(int level, const char *message);`
    - `void kairo_set_log_handler(kairo_log_handler_t handler);`
    - `void kairo_log_vprintf(enum retro_log_level level, const char *fmt, va_list args);`
    - `void kairo_log_printf(enum retro_log_level level, const char *fmt, ...);` (tiene la firma de `retro_log_printf_t`). El búfer es de 1024 bytes; sin manejador no hace nada.
  - `public enum CoreID: String, CaseIterable, Sendable { case mgba, nestopia, bsnes }`, con:

    | Propiedad | mgba | nestopia | bsnes |
    |---|---|---|---|
    | `frameworkName` | `MGBA` | `Nestopia` | `BSNES` |
    | `macOSDylibName` | `mgba_libretro.dylib` | `nestopia_libretro.dylib` | `bsnes_libretro.dylib` |
    | `libraryName` | `mGBA` | `Nestopia` | `bsnes` |
    | `displayName` | `mGBA` | `Nestopia UE` | `bsnes` |
    | `licenseLabel` | `MPL 2.0` | `GPL 2.0` | `GPL 3.0` |
  - `public struct CoreSystemInfo: Equatable, Sendable { libraryName: String; libraryVersion: String; validExtensions: [String]; needsFullPath: Bool }`
  - `public enum CoreLoadError: Error, Equatable { case openFailed(String), missingSymbol(String) }`
  - `public final class LibretroCoreLibrary`, con:
    - `init(url: URL) throws(CoreLoadError)`: usa `dlopen(path, RTLD_NOW | RTLD_LOCAL)`.
    - `var apiVersion: UInt32`
    - `func systemInfo() -> CoreSystemInfo`
    - `dlclose` en `deinit`.
  - `public enum CoreLocator`, con:
    - `static func bundledCoreURL(for id: CoreID, in bundle: Bundle = .main) -> URL?`: devuelve `privateFrameworksURL/<frameworkName>.framework/<frameworkName>` si existe.
    - `static func macOSDylibURL(for id: CoreID, in directory: URL) -> URL`
  - `public enum CoreAvailability: Equatable, Sendable { case available(version: String), unavailable }`, con `static func check(_ id: CoreID, at url: URL?) -> CoreAvailability`. Devuelve `.unavailable` si no hay URL, si no abre o si `libraryName` no es el de `id`.

- [ ] **Step 1: `Package.swift`**

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KairoKit",
    defaultLocalization: "es",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "KairoEmulation", targets: ["KairoEmulation"]),
    ],
    targets: [
        .target(name: "LibretroC"),
        .target(name: "KairoEmulation", dependencies: ["LibretroC"]),
        .testTarget(name: "LibretroCTests", dependencies: ["LibretroC"]),
        .testTarget(name: "KairoEmulationTests", dependencies: ["KairoEmulation"]),
    ]
)
```

- [ ] **Step 2: Escribir las pruebas que fallan**

```swift
// Tests/KairoEmulationTests/CoreLoadingTests.swift
// coresDir = raíz del repo (5 niveles arriba de #filePath) + "Cores/build/macos"

@Test(arguments: CoreID.allCases) func reportsLibretroAPIVersion1(_ id: CoreID) throws {
    #expect(try LibretroCoreLibrary(url: CoreLocator.macOSDylibURL(for: id, in: coresDir)).apiVersion == 1)
}
@Test func namesExtensionsAndPaths() throws {
    // mgba:     libraryName == "mGBA",     validExtensions.contains("gba")
    // nestopia: libraryName == "Nestopia", validExtensions.contains("nes"), needsFullPath == false
    // bsnes:    libraryName == "bsnes",    validExtensions ⊇ ["sfc", "smc"], needsFullPath == true
    // los tres: !libraryVersion.isEmpty
}
@Test func missingFileThrowsOpenFailed() {
    #expect(throws: CoreLoadError.self) { try LibretroCoreLibrary(url: URL(fileURLWithPath: "/no/existe.dylib")) }
}
@Test func availability() throws {
    #expect(CoreAvailability.check(.mgba, at: nil) == .unavailable)
    // un archivo temporal de texto ("hola") como .mgba            → .unavailable, sin cerrarse
    // el dylib de nestopia revisado como .mgba                    → .unavailable
    // el dylib de bsnes como .bsnes                               → .available(version:) con versión no vacía
}
```

```swift
// Tests/LibretroCTests/KairoLogTests.swift
// El manejador es global: las pruebas de este archivo corren una por una.
nonisolated(unsafe) var received: [(Int32, String)] = []

@Suite(.serialized) struct KairoLogTests {
    @Test func formatsAndForwards() {
        received = []
        kairo_set_log_handler { level, message in received.append((level, String(cString: message!))) }
        withVaList([Int32(7), ("Kairo" as NSString).utf8String!]) { kairo_log_vprintf(RETRO_LOG_INFO, "Hola %d desde %s", $0) }
        #expect(received.count == 1)
        #expect(received[0].0 == Int32(RETRO_LOG_INFO.rawValue))
        #expect(received[0].1 == "Hola 7 desde Kairo")
    }
    @Test func truncatesLongMessages() {
        // un mensaje de 3000 "x" llega con 1023 caracteres y nada se cierra
    }
}
```

- [ ] **Step 3: Agregar el paso de CI, commit y push.** Expected: CI en rojo en "Pruebas de KairoKit", porque los tipos no existen.

- [ ] **Step 4: Implementar** `kairo_log.c`, que guarda el manejador en una variable estática y formatea con `vsnprintf`, y los tipos de KairoEmulation con las firmas de arriba. Las funciones del núcleo se obtienen con `dlsym` y `unsafeBitCast` a `@convention(c)`.

- [ ] **Step 5: Commit y push.** Commit: `KairoEmulation: abrir núcleos y leer su información`. Expected: CI en verde.

---

### Tarea 3: KairoTheme, las skins del lienzo

**Files:**
- Move: `git mv docs/design/skins.json Packages/KairoKit/Sources/KairoTheme/Resources/skins.json`
- Modify:
  - `docs/design/README.md`: la línea de `skins.json` pasa a apuntar a la nueva ruta. Cambia también cualquier otra mención que encuentre `grep -rn "skins.json" --exclude-dir=Cores .`.
  - El spec §8.6: "Los valores exactos están en `Packages/KairoKit/Sources/KairoTheme/Resources/skins.json`".
  - `Package.swift`: suma `.library(name: "KairoTheme", targets: ["KairoTheme"])`, `.target(name: "KairoTheme", resources: [.copy("Resources/skins.json")])` y `.testTarget(name: "KairoThemeTests", dependencies: ["KairoTheme"])`.
- Create: `Sources/KairoTheme/{RGBColor.swift, SkinToken.swift, Skin.swift, SkinCatalog.swift}`
- Test: `Tests/KairoThemeTests/{RGBColorTests.swift, SkinCatalogTests.swift}`

**Interfaces:**
- Produces:
  - `public struct RGBColor: Hashable, Sendable`:
    - `let red, green, blue: UInt8`
    - `init(red:green:blue:)`
    - `init?(hex: String)`: acepta `#RRGGBB` o `RRGGBB`, en mayúsculas o minúsculas.
    - `var relativeLuminance: Double` (WCAG)
    - `func contrastRatio(with: RGBColor) -> Double`
  - `public enum SkinToken: String, CaseIterable, Sendable { case bg, a, ad, ai, aon, al, b, bd, s, sd, ln, lo, t, m }`
  - `public struct Skin: Identifiable, Hashable, Sendable`:
    - `id, name, vibe, aName, bName: String` (vienen de `id`, `name`, `vibe`, `an` y `bn`)
    - `colors: [SkinToken: RGBColor]`
    - `subscript(_ token: SkinToken) -> RGBColor`
  - `public struct SkinCatalog: Sendable`:
    - `let skins: [Skin]`
    - `static func bundled() throws -> SkinCatalog`
    - `static let shared: SkinCatalog`: hace `preconditionFailure` si el JSON está roto; las pruebas lo cuidan.
    - `static let defaultSkinID = "arcade"`
    - `var defaultSkin: Skin`
    - `func skin(id: String) -> Skin?`
  - `public enum SkinCatalogError: Error, Equatable { case missingResource, invalidColor(skin: String, token: String) }`

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func eightCanvasSkinsInOrder() throws {
    let c = try SkinCatalog.bundled()
    #expect(c.skins.map(\.id) == ["arcade", "atardecer", "selva", "glaciar", "volcan", "neon", "oceano", "grafito"])
    #expect(c.skins.map(\.name) == ["Kairo Arcade", "Atardecer", "Selva", "Glaciar", "Volcán", "Neón", "Océano", "Grafito"])
    #expect(c.defaultSkin.id == "arcade")
}
@Test func arcadeIsTheApprovedPalette() {
    let s = SkinCatalog.shared.defaultSkin
    #expect(s[.bg] == RGBColor(hex: "#050816")); #expect(s[.a] == RGBColor(hex: "#FF2E63"))
    #expect(s[.b] == RGBColor(hex: "#08D9D6")); #expect(s[.s] == RGBColor(hex: "#252A34"))
    #expect(s[.t] == RGBColor(hex: "#F8F3FF"))
}
@Test(arguments: SkinCatalog.shared.skins) func hasEveryToken(_ skin: Skin) {
    #expect(Set(skin.colors.keys) == Set(SkinToken.allCases))
}
@Test(arguments: SkinCatalog.shared.skins) func textContrastAtLeast4_5(_ skin: Skin) {
    let pairs: [(SkinToken, SkinToken)] = [(.t, .bg), (.t, .s), (.m, .bg), (.m, .s), (.aon, .a), (.ai, .s), (.b, .bg), (.bg, .a)]
    for (fg, bg) in pairs { #expect(skin[fg].contrastRatio(with: skin[bg]) >= 4.5, "\(skin.id) \(fg)/\(bg)") }
}
@Test func hexParsing() {
    #expect(RGBColor(hex: "#FF2E63") == RGBColor(red: 255, green: 46, blue: 99))
    #expect(RGBColor(hex: "ff2e63") == RGBColor(hex: "#FF2E63"))
    #expect(RGBColor(hex: "#XYZ") == nil); #expect(RGBColor(hex: "#12345") == nil)
    #expect(abs(RGBColor(hex: "#FFFFFF")!.contrastRatio(with: RGBColor(hex: "#000000")!) - 21) < 0.01)
}
```

(El contraste se calculó antes de escribir el plan: el par más bajo es `ai/s` en Volcán y Neón, con 4,61.)

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit" (no existe KairoTheme).
- [ ] **Step 3: Implementar** con `JSONSerialization` o `Decodable` a mano. Si falta el archivo, `bundled()` lanza `.missingResource`; si un color no se lee, `.invalidColor(skin:token:)`.
- [ ] **Step 4: Commit y push.** Commit: `KairoTheme: las 8 skins del lienzo`. Expected: CI en verde.

---

### Tarea 4: Proyecto de Xcode, firma y app que arranca

**Files:**
- Create: `project.yml`, `Config/Kairo.xcconfig`, `Config/Signing.local.xcconfig.example`, `Config/Kairo-Info.plist`, `App/KairoApp.swift`, `App/Resources/Assets.xcassets` (colores `LaunchBackground` `#050816` y `AccentColor` `#08D9D6`), `Scripts/ci-simulator.sh`
- Test: `AppTests/KairoTests/AppSetupTests.swift`, `AppTests/KairoUITests/LaunchTests.swift`
- Modify:
  - `.github/workflows/ci.yml`: agrega los pasos "XcodeGen" (`brew install xcodegen && xcodegen generate`) y "Pruebas de la app (simulador)".
  - El spec §8.8: `Kairo.xcodeproj/` "se genera con XcodeGen (en CI y con `Scripts/bootstrap.sh`); no va en git".

**Interfaces:**
- Consumes: XCFrameworks (Tarea 1) y los productos `KairoEmulation` y `KairoTheme` (Tareas 2 y 3).
- Produces:
  - Objetivos `Kairo` (app), `KairoTests` (unitarias dentro de la app) y `KairoUITests`; esquema `Kairo`.
  - Variables de firma `KAIRO_BUNDLE_ID` y `KAIRO_TEAM`.
  - `Scripts/ci-simulator.sh`: imprime el UDID del "iPhone 17" del runtime de iOS más nuevo (tiene Dynamic Island como el iPhone 15; en `macos-26` no hay iPhone 15 ni 16). Si no está, el primer iPhone disponible de ese runtime. Lee `xcrun simctl list devices available --json`.

`project.yml`:

```yaml
name: Kairo
options: { bundleIdPrefix: app.kairo, deploymentTarget: { iOS: "17.0" }, developmentLanguage: es, minimumXcodeGenVersion: 2.49.0 }
configFiles: { Debug: Config/Kairo.xcconfig, Release: Config/Kairo.xcconfig }
packages: { KairoKit: { path: Packages/KairoKit } }
settings:
  base: { SWIFT_VERSION: "6.0", DEVELOPMENT_TEAM: $(KAIRO_TEAM), CODE_SIGN_STYLE: Automatic }
targets:
  Kairo:
    type: application
    platform: iOS
    sources: [{ path: App, type: syncedFolder }]
    settings:
      base:
        INFOPLIST_FILE: Config/Kairo-Info.plist
        PRODUCT_BUNDLE_IDENTIFIER: $(KAIRO_BUNDLE_ID)
        TARGETED_DEVICE_FAMILY: "1"
        ENABLE_USER_SCRIPT_SANDBOXING: NO
        MARKETING_VERSION: 0.1.0
        CURRENT_PROJECT_VERSION: "1"
    dependencies:
      - { package: KairoKit, product: KairoEmulation }
      - { package: KairoKit, product: KairoTheme }
      - { framework: Cores/build/xcframeworks/MGBA.xcframework, embed: true, link: false }
      - { framework: Cores/build/xcframeworks/Nestopia.xcframework, embed: true, link: false }
      - { framework: Cores/build/xcframeworks/BSNES.xcframework, embed: true, link: false }
    preBuildScripts:
      - name: Núcleos
        script: '"${SRCROOT}/Cores/build-cores.sh" --xcode'
        basedOnDependencyAnalysis: false
        outputFiles:
          - $(SRCROOT)/Cores/build/xcframeworks/MGBA.xcframework/Info.plist
          - $(SRCROOT)/Cores/build/xcframeworks/Nestopia.xcframework/Info.plist
          - $(SRCROOT)/Cores/build/xcframeworks/BSNES.xcframework/Info.plist
  KairoTests:
    type: bundle.unit-test
    platform: iOS
    sources: [{ path: AppTests/KairoTests, type: syncedFolder }]
    settings: { base: { GENERATE_INFOPLIST_FILE: YES, PRODUCT_BUNDLE_IDENTIFIER: $(KAIRO_BUNDLE_ID).tests } }
    dependencies: [{ target: Kairo }]
  KairoUITests:
    type: bundle.ui-testing
    platform: iOS
    sources: [{ path: AppTests/KairoUITests, type: syncedFolder }]
    settings: { base: { GENERATE_INFOPLIST_FILE: YES, PRODUCT_BUNDLE_IDENTIFIER: $(KAIRO_BUNDLE_ID).uitests } }
    dependencies: [{ target: Kairo }]
schemes:
  Kairo:
    build: { targets: { Kairo: all } }
    test: { targets: [KairoTests, KairoUITests] }
```

- `Config/Kairo.xcconfig`:
  ```
  KAIRO_BUNDLE_ID = app.kairo.Kairo
  KAIRO_TEAM =
  #include? "Signing.local.xcconfig"
  ```
  El archivo `.example` muestra las mismas dos variables con valores de ejemplo.
- `KairoTests` corre dentro de la app (`TEST_HOST`, que XcodeGen pone solo porque depende de `Kairo`): sus pruebas leen `Bundle.main` y usan `@testable import Kairo`. Si no encuentra los módulos de KairoKit, agrégalos como dependencias de ese objetivo con `link: false`.
- Paso de CI "Pruebas de la app (simulador)":
  ```bash
  xcodebuild test -project Kairo.xcodeproj -scheme Kairo \
    -destination "platform=iOS Simulator,id=$(Scripts/ci-simulator.sh)" \
    -resultBundlePath build/Kairo.xcresult CODE_SIGNING_ALLOWED=NO
  ```

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// AppTests/KairoTests/AppSetupTests.swift
@Test func darkPortraitAndNamedKairo() {
    let info = Bundle.main.infoDictionary!
    #expect(info["CFBundleDisplayName"] as? String == "Kairo")
    #expect(info["UIUserInterfaceStyle"] as? String == "Dark")
    #expect(info["UISupportedInterfaceOrientations"] as? [String] == ["UIInterfaceOrientationPortrait"])
}
@Test(arguments: CoreID.allCases) func coreIsEmbeddedAndLoads(_ id: CoreID) {
    guard case .available(let version) = CoreAvailability.check(id, at: CoreLocator.bundledCoreURL(for: id)) else {
        Issue.record("\(id.displayName) no carga dentro de la app"); return
    }
    #expect(!version.isEmpty)
}
```

```swift
// AppTests/KairoUITests/LaunchTests.swift
func testAppLaunches() {
    let app = XCUIApplication(); app.launch()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
}
```

- [ ] **Step 2: Primera versión, commit y push.** Usa un `project.yml` sin las tres dependencias de núcleos ni la fase "Núcleos", y un `Kairo-Info.plist` con solo las claves de base: `CFBundleDevelopmentRegion` = `$(DEVELOPMENT_LANGUAGE)`, `CFBundleExecutable` = `$(EXECUTABLE_NAME)`, `CFBundleIdentifier` = `$(PRODUCT_BUNDLE_IDENTIFIER)`, `CFBundleInfoDictionaryVersion` = `6.0`, `CFBundleName` = `$(PRODUCT_NAME)`, `CFBundlePackageType` = `$(PRODUCT_BUNDLE_PACKAGE_TYPE)`, `CFBundleShortVersionString` = `$(MARKETING_VERSION)` y `CFBundleVersion` = `$(CURRENT_PROJECT_VERSION)`. `KairoApp.swift` muestra el fondo de la skin por defecto en toda la pantalla. Expected: compila, y CI queda en rojo en `darkPortraitAndNamedKairo` y en los tres `coreIsEmbeddedAndLoads`.
- [ ] **Step 3: Implementar.** Suma los núcleos y la fase al `project.yml`, y al plist: `CFBundleDisplayName` = `Kairo`, `UIUserInterfaceStyle` = `Dark`, `UISupportedInterfaceOrientations` = `[UIInterfaceOrientationPortrait]`, `UILaunchScreen` → `UIColorName` = `LaunchBackground`, `UIApplicationSceneManifest` → `UIApplicationSupportsMultipleScenes` = `false`, `LSRequiresIPhoneOS` = `true` e `ITSAppUsesNonExemptEncryption` = `false`. Actualiza el spec §8.8.
- [ ] **Step 4: Commit y push.** Commit: `App: proyecto de Xcode con los núcleos incluidos`. Expected: CI en verde.

---

### Tarea 5: Letras y colores de la skin en SwiftUI

**Files:**
- Create:
  - `App/Resources/Fonts/` con las 9 letras y `OFL-ChakraPetch.txt`, `OFL-Manrope.txt` y `OFL-Silkscreen.txt`.
  - `App/Theme/KairoFont.swift`, `App/Theme/SkinColors.swift`
- Test: `AppTests/KairoTests/ThemeTests.swift`
- Modify: `Config/Kairo-Info.plist` (`UIAppFonts` con los 9 archivos, solo el nombre del archivo sin carpeta, porque la carpeta sincronizada copia los recursos a la raíz de la app; si la prueba de letras falla, revisa dónde quedaron con `find <Kairo.app> -name '*.ttf'`) y `THIRD_PARTY_NOTICES.md` (las tres letras, OFL)

**Interfaces:**
- Consumes: `Skin`, `SkinToken`, `RGBColor` y `SkinCatalog.shared` (Tarea 3).
- Produces:
  - `enum KairoFont`:
    - `enum Title: String { case medium = "ChakraPetch-Medium", semibold = "ChakraPetch-SemiBold", bold = "ChakraPetch-Bold" }`
    - `enum Text: String { case medium = "Manrope-Medium", semibold = "Manrope-SemiBold", bold = "Manrope-Bold", extraBold = "Manrope-ExtraBold" }`
    - `enum Pixel: String { case regular = "Silkscreen-Regular", bold = "Silkscreen-Bold" }`
    - `static func title(_ size: CGFloat, _ w: Title = .bold) -> Font` (crece con Dynamic Type, `relativeTo: .title`)
    - `static func text(_ size: CGFloat, _ w: Text = .semibold) -> Font` (`relativeTo: .body`)
    - `static func pixel(_ size: CGFloat, _ w: Pixel = .regular) -> Font` (tamaño fijo)
    - `static let allPostScriptNames: [String]` (los 9)
  - `extension Color { init(_ rgb: RGBColor) }` (sRGB)
  - `extension Skin { func color(_ token: SkinToken) -> Color }`
  - `extension EnvironmentValues { @Entry var skin: Skin = SkinCatalog.shared.defaultSkin }`

**Letras:** de `google/fonts` @ `5026800714d07231937d92eb4cceabf06e05d74e`:
- `ofl/chakrapetch/ChakraPetch-{Medium,SemiBold,Bold}.ttf`
- `ofl/silkscreen/Silkscreen-{Regular,Bold}.ttf`
- `ofl/manrope/Manrope[wght].ttf`, más los `OFL.txt` de cada una.

Manrope solo existe como variable, así que se sacan instancias fijas:

```bash
python3 -m pip install --user fonttools==4.55.0
python3 -m fontTools.varLib.instancer "Manrope[wght].ttf" wght=500 --update-name-table -o Manrope-Medium.ttf
# 600 → Manrope-SemiBold.ttf, 700 → Manrope-Bold.ttf, 800 → Manrope-ExtraBold.ttf
```

Confirma cada nombre PostScript con `fontTools.ttLib.TTFont(f)["name"].getDebugName(6)` y usa los reales en `KairoFont`. La licencia de Manrope no tiene nombre reservado, así que las instancias pueden llevar el mismo nombre.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func ninePostScriptNames() { #expect(KairoFont.allPostScriptNames.count == 9) }
@Test(arguments: KairoFont.allPostScriptNames) func fontIsRegistered(_ name: String) {
    #expect(UIFont(name: name, size: 12) != nil, "\(name) no está registrada")
}
@Test func colorBridgeIsSRGB() {
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    UIColor(Color(RGBColor(red: 255, green: 46, blue: 99))).getRed(&r, green: &g, blue: &b, alpha: &a)
    #expect(abs(r - 1) < 0.002 && abs(g - 46.0 / 255) < 0.002 && abs(b - 99.0 / 255) < 0.002 && a == 1)
}
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en `ThemeTests` (no existen `KairoFont` ni el puente).
- [ ] **Step 3: Implementar.** Agrega las letras y `UIAppFonts`, y escribe `KairoFont` y `SkinColors.swift`.
- [ ] **Step 4: Commit y push.** Commit: `App: letras del lienzo y colores de la skin`. Expected: CI en verde.

---

### Tarea 6: Barra inferior y pantallas vacías

**Files:**
- Create:
  - `App/RootView.swift`, `App/Greeting.swift`
  - `App/Components/{KairoTabBar.swift, KairoLogo.swift, EmptyStateCard.swift}`
  - `App/Screens/{InicioView.swift, ColeccionView.swift, SkinsView.swift, AjustesView.swift}`
  - En `Assets.xcassets`: `tab-inicio`, `tab-coleccion`, `tab-skins` y `tab-ajustes`. Son SVG de plantilla con "Preserve Vector Data", copiados de la barra del lienzo (`docs/design/prototype/Main.dc.html`, líneas 215 a 236), con `currentColor` cambiado por `#000000`.
- Test: `AppTests/KairoTests/GreetingTests.swift`, `AppTests/KairoUITests/TabBarTests.swift`
- Modify: `App/KairoApp.swift` (muestra `RootView`) y `.github/workflows/ci.yml`. Después de las pruebas de la app, con `if: always()`, agrega dos pasos:
  - `xcrun xcresulttool export attachments --path build/Kairo.xcresult --output-path build/capturas`
  - Subir `build/capturas` como el artefacto `capturas` (`actions/upload-artifact@v4`).

**Interfaces:**
- Consumes: `KairoFont` y `EnvironmentValues.skin` (Tarea 5).
- Produces:
  - `enum KairoTab: CaseIterable { case inicio, coleccion, skins, ajustes }`, con:
    - `title`: "Inicio", "Colección", "Skins", "Ajustes"
    - `iconName`: `tab-inicio`, `tab-coleccion`, `tab-skins`, `tab-ajustes`
  - `struct KairoTabBar: View { init(selection: Binding<KairoTab>) }`
  - `enum Greeting { static func text(forHour hour: Int) -> String }`: de 5 a 11, "Buenos días"; de 12 a 19, "Buenas tardes"; de 20 a 4, "Buenas noches".
  - `struct KairoLogo: View { init(size: CGFloat = 44) }`: la K pixel del encabezado de Inicio (`Main.dc.html`, línea 92). Son dos capas de rectángulos, una corrida 0,6 px; se dibujan con los colores de la skin.
  - `struct EmptyStateCard: View { init(title: String, message: String) }`
  - Identificadores de los títulos de pantalla: `titulo.inicio`, `titulo.coleccion`, `titulo.skins` y `titulo.ajustes`. Los títulos llevan también el rasgo `.isHeader`.

**Medidas de la barra** (del lienzo):
- Fondo: color `bg` hasta el borde de abajo, con una línea superior de 1 pt de `t` al 8 %. Va en `.safeAreaInset(edge: .bottom)`.
- Relleno: 6 pt arriba y 14 pt a los lados.
- Botones: cuatro de 62 × 54, con el ícono de 22 pt y la etiqueta en `KairoFont.text(11, .bold)` de tamaño fijo, separados entre sí.
- Pestaña elegida: color `b` y una marca de 18 × 3 con radio 2 arriba del ícono. Las demás van en color `m`.
- VoiceOver: cada botón tiene como etiqueta el título y el rasgo `.isSelected` cuando corresponde.

**Pantallas:**

| Pantalla | Encabezado | Tarjeta vacía (título / mensaje) |
|---|---|---|
| Inicio | `KairoLogo` y `Greeting.text(forHour:)` con la hora actual, en `KairoFont.title(22)` | "Todavía no hay juegos" / "Muy pronto vas a poder traer los tuyos desde la app Archivos." |
| Colección | "Colección" | "Tu colección está vacía" / "Aquí vas a ver todos tus juegos, con estantes y filtros." |
| Skins | "Skins" | "Las skins llegan pronto" / "Vas a poder cambiar los colores de los controles y de toda la app." |
| Ajustes | "Ajustes" | (sin tarjeta: la sección "ACERCA DE KAIRO" llega en la Tarea 7) |

El tamaño y el estilo del encabezado salen de `Coleccion.dc.html`, `Skins.dc.html` y `Ajustes.dc.html`. La tarjeta usa el color `s`, con el título en `KairoFont.title(18)` y el mensaje en `KairoFont.text(14, .medium)` color `m`.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// AppTests/KairoTests/GreetingTests.swift
@Test(arguments: zip([0, 4, 5, 11, 12, 19, 20, 23],
                     ["Buenas noches", "Buenas noches", "Buenos días", "Buenos días",
                      "Buenas tardes", "Buenas tardes", "Buenas noches", "Buenas noches"]))
func greetingByHour(_ hour: Int, _ expected: String) { #expect(Greeting.text(forHour: hour) == expected) }
```

```swift
// AppTests/KairoUITests/TabBarTests.swift
let tabs = ["Inicio", "Colección", "Skins", "Ajustes"]
func testFourTabsWithInicioSelected() {
    // las 4 existen (waitForExistence 5 s); "Inicio".isSelected; no existe el botón "Importar un juego"
}
func testEachTabShowsItsScreen() {
    // toca cada pestaña → existe staticTexts["titulo.<pestaña>"] y esa pestaña .isSelected
    // Inicio, Colección y Skins muestran el título de su tarjeta vacía
    // después de cada pantalla: XCTAttachment(screenshot:) "01-inicio" … "04-ajustes", lifetime .keepAlways
}
func testTabBarSitsAboveTheHomeIndicator() {
    // para cada botón: frame.maxY <= ventana.maxY - 30, frame.width >= 44, frame.height >= 44
}
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en `GreetingTests` y en `TabBarTests`.
- [ ] **Step 3: Implementar** con las medidas de arriba.
- [ ] **Step 4: Commit y push.** Commit: `App: barra inferior y pantallas vacías`. Expected: CI en verde y el artefacto `capturas` con 4 imágenes.
- [ ] **Step 5: Comparar las capturas con el lienzo.** Baja el artefacto y compara cada captura con su pantalla en `docs/design/prototype/`. Corrige lo que difiera (colores, medidas, letras) antes de seguir.

---

### Tarea 7: Ajustes › Acerca de Kairo, con los motores incluidos

**Files:**
- Create: `App/Screens/AboutCoreRow.swift`
- Modify: `App/Screens/AjustesView.swift`
- Test: `AppTests/KairoTests/AboutCoreRowTests.swift`, `AppTests/KairoUITests/AjustesTests.swift`

**Interfaces:**
- Consumes: `CoreID`, `CoreLocator.bundledCoreURL(for:)` y `CoreAvailability.check(_:at:)` (Tarea 2).
- Produces:
  - `struct AboutCoreRow: Identifiable, Equatable { let id: CoreID; let name: String; let license: String; let status: String }`
  - `static func live(_ id: CoreID) -> CoreAvailability`: `CoreAvailability.check(id, at: CoreLocator.bundledCoreURL(for: id))`.
  - `static func make(availability: (CoreID) -> CoreAvailability = AboutCoreRow.live) -> [AboutCoreRow]`: una fila por `CoreID.allCases`, con `name` = `displayName` y `license` = `licenseLabel`; `status` es la versión, o "No se pudo cargar".

**Pantalla:**
- Grupo "ACERCA DE KAIRO", con el estilo `.gl` y `.card` de `Ajustes.dc.html`.
- Filas:
  - "Versión": `CFBundleShortVersionString`.
  - Una fila por motor: el nombre, la licencia debajo en color `m` y el estado a la derecha. "No se pudo cargar" va en color `ai`.
- Pie: "Kairo no incluye juegos ni BIOS. Usa solo copias de juegos que te pertenezcan."
- Cada núcleo se abre una vez al aparecer la pantalla, se lee su versión y se cierra.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// AppTests/KairoTests/AboutCoreRowTests.swift
@Test func rowsShowVersionsOrAFriendlyError() {
    let rows = AboutCoreRow.make { $0 == .nestopia ? .unavailable : .available(version: "1.0") }
    #expect(rows.map(\.name) == ["mGBA", "Nestopia UE", "bsnes"])
    #expect(rows.map(\.license) == ["MPL 2.0", "GPL 2.0", "GPL 3.0"])
    #expect(rows.map(\.status) == ["1.0", "No se pudo cargar", "1.0"])
}
```

```swift
// AppTests/KairoUITests/AjustesTests.swift
func testAjustesListsTheThreeCores() {
    // tocar "Ajustes" → existen "mGBA", "Nestopia UE", "bsnes" y el pie exacto;
    // app.staticTexts["No se pudo cargar"].exists == false; captura "05-acerca-de"
}
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en las dos pruebas.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `Ajustes: versión y motores incluidos`. Expected: CI en verde.

---

### Tarea 8: `Scripts/bootstrap.sh` y README

**Files:**
- Create: `Scripts/bootstrap.sh`
- Modify:
  - `README.md`: requisitos, primera vez, instalar en el iPhone, Apple ID gratis (7 días) y qué hacer si Xcode dice "Faltan los núcleos de Kairo" o "There is no XCFramework found at …" (en los dos casos: correr `Scripts/bootstrap.sh`).
  - `.github/workflows/ci.yml`: los pasos "Núcleos" y "XcodeGen" se cambian por `Scripts/bootstrap.sh` (la caché de núcleos sigue antes). Se suma el paso "Firma local" (abajo).

**Interfaces:**
- Produces: `Scripts/bootstrap.sh [--team <TEAM_ID> --bundle-id <ID>] [--help]`. No hace preguntas, así corre igual en la Mac, en CI y por Remote Control. Primero revisa los argumentos: `--team` y `--bundle-id` van juntos (si falta uno, sale con 1 y "Usa --team y --bundle-id juntos"), y el Team ID tiene 10 letras mayúsculas o números (si no, sale con 1 y "El Team ID tiene 10 letras o números"). Después hace esto en orden:
  1. Revisa macOS y Xcode (`xcodebuild -version`, 16 o más).
  2. Revisa Homebrew. Si falta, explica cómo instalarlo y sale con 1; no lo instala solo.
  3. Instala `cmake` y `xcodegen` si faltan.
  4. Corre `git submodule update --init --recursive`.
  5. Corre `Cores/build-cores.sh`.
  6. Corre `xcodegen generate`.
  7. Con `--team` y `--bundle-id`, escribe `Config/Signing.local.xcconfig` con `KAIRO_TEAM = <TEAM_ID>` y `KAIRO_BUNDLE_ID = <ID>`.
  8. Termina con "Listo. Abre Kairo.xcodeproj y aprieta Run."

  `--help` imprime "Uso:" y sale con 0.

- [ ] **Step 1: Escribir la prueba en CI que falla** (paso "Firma local", después de las pruebas de la app):

```bash
Scripts/bootstrap.sh --help | grep -q "Uso:"
Scripts/bootstrap.sh --team ABCDE12345 --bundle-id app.kairo.prueba
grep -qx "KAIRO_TEAM = ABCDE12345" Config/Signing.local.xcconfig
grep -qx "KAIRO_BUNDLE_ID = app.kairo.prueba" Config/Signing.local.xcconfig
if Scripts/bootstrap.sh --team abc --bundle-id x 2> build/team.txt; then exit 1; fi
grep -q "El Team ID tiene 10 letras o números" build/team.txt
if Scripts/bootstrap.sh --team ABCDE12345 2> build/juntos.txt; then exit 1; fi
grep -q "Usa --team y --bundle-id juntos" build/juntos.txt
rm Config/Signing.local.xcconfig
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Firma local" (falta el script).
- [ ] **Step 3: Implementar el script y el README, y cambiar la preparación de CI a `Scripts/bootstrap.sh`.**
- [ ] **Step 4: Commit y push.** Commit: `Bootstrap: preparar la Mac con un solo comando`. Expected: CI en verde, con la preparación hecha por bootstrap.

---

### Tarea 9: Revisar la Mac del dueño e instalar en el iPhone

Esta tarea necesita al dueño. Las demás no dependen de ella. Los pasos 1 y 2 se hacen al empezar la ejecución (ver "Cómo se verifica cada paso").

- [ ] **Step 1: Pedirle al dueño, en un solo mensaje y en español, lo que solo él puede hacer con las manos:**
  - Agregar su Apple ID en Xcode › Settings › Accounts.
  - Conectar el iPhone por cable con Xcode abierto y aceptar "Confiar". Después, activar el Modo de desarrollador en el iPhone (Ajustes › Privacidad y seguridad › Modo de desarrollador; aparece después de conectarlo a Xcode, y el iPhone se reinicia).
  - Encender Remote Control no va en la lista: el aviso de aprobación de `start_remote_control` lo hace, con la carpeta. Solo si ese aviso no puede agregar la carpeta, se le explica: app de escritorio de Claude › Settings › Claude Code › Remote Control › Add folder.
- [ ] **Step 2: Revisar la Mac** con `start_remote_control` en una carpeta de proyectos que liste `list_devices` (o `~/Developer` si no hay ninguna):
  ```bash
  git clone https://github.com/Xous3r/kairo.git && cd kairo && git switch m0-esqueleto
  sw_vers -productVersion; xcodebuild -version; df -h ~; brew --version
  xcrun devicectl list devices --json-output /tmp/kairo-devices.json
  ```
  - Del JSON se leen solo la versión de iOS del iPhone (`deviceProperties.osVersionNumber`) y su UDID (`hardwareProperties.udid`); el nombre del equipo no se copia.
  - Si Xcode no soporta esa versión de iOS, para y pídele al dueño que actualice Xcode desde el App Store.
  - Guarda las versiones en la memoria del proyecto, nunca en el repositorio.
- [ ] **Step 3: Preparar la firma.**
  - Saca el Team ID de las preferencias de Xcode imprimiendo solo `teamID` y `teamType` (el correo y el nombre no se copian a ninguna parte):
    ```bash
    defaults export com.apple.dt.Xcode - | python3 -c 'import plistlib,sys
    d = plistlib.load(sys.stdin.buffer)
    for teams in (d.get("IDEProvisioningTeamByIdentifier") or d.get("IDEProvisioningTeams") or {}).values():
        for t in teams: print(t.get("teamID"), t.get("teamType"))'
    ```
  - `teamType` dice si el Apple ID es gratis ("Personal Team") o de pago; guárdalo en la memoria del proyecto.
  - Corre `Scripts/bootstrap.sh --team <TEAM_ID> --bundle-id io.github.xous3r.kairo`.
- [ ] **Step 4: Compilar, instalar y abrir** (con el UDID del paso 2):
  ```bash
  xcodebuild -project Kairo.xcodeproj -scheme Kairo -configuration Debug -destination "id=<UDID>" \
    -allowProvisioningUpdates -derivedDataPath build/DerivedData build
  xcrun devicectl device install app --device <UDID> build/DerivedData/Build/Products/Debug-iphoneos/Kairo.app
  xcrun devicectl device process launch --device <UDID> io.github.xous3r.kairo
  ```
  La primera vez, abrir la app falla hasta que el dueño confía en su perfil de desarrollador en el iPhone (Ajustes › General › VPN y gestión de dispositivos). Después se vuelve a correr la última línea.
- [ ] **Step 5: Confirmar con el dueño.** La app abre y Ajustes › Acerca de Kairo muestra los tres motores con versión. Explícale que con un Apple ID gratis la app dura 7 días y se reinstala con el mismo paso 4.

---

### Tarea 10: Cerrar el hito

- [ ] **Step 1:** Revisión de toda la rama según el método elegido. Corrige lo que salga y empuja.
- [ ] **Step 2:** Marca el pull request como listo (`gh api -X POST repos/Xous3r/kairo/pulls/<n>/ccr/ready_for_review`) y actualiza su descripción en español: qué trae M0, cómo probarlo, las capturas de CI y el pie de atribución.
- [ ] **Step 3:** Cuéntale al dueño el resultado, con el enlace al pull request, y pregúntale si se une a `main`. Con su sí, se une con commit de unión: `gh api -X PUT repos/Xous3r/kairo/pulls/<n>/merge -f merge_method=merge`. Después se escribe el plan de M1 (primer juego de GBA).
