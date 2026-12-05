# Kairo M1 (Primer juego de GBA): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** En el iPhone 15 del dueño, Kairo abre un juego de GBA suyo desde la app Archivos y lo corre a 60 cuadros por segundo, con sonido y los controles del lienzo, 10 minutos seguidos sin bajones ni cortes. "Mostrar FPS" y un registro de rendimiento que se comparte desde Ajustes lo demuestran.

**Architecture:** KairoEmulation suma el puente completo con libretro: una sesión que responde el entorno y recibe los callbacks por funciones globales. Un hilo de emulación propio corre un cuadro por refresco con `CADisplayLink`. Los cuadros pasan por un buzón triple que una vista Metal dibuja con "Píxeles exactos". El audio va por un búfer circular sin candados, con remuestreo y control dinámico de tasa, hacia `AVAudioEngine`. Los controles táctiles se deciden con geometría pura. La app suma la pantalla Jugando de GBA, una Pausa mínima, el botón temporal "Abrir un juego de GBA" en Inicio y, en Ajustes, "Mostrar FPS" y el registro. Lo que no necesita pantalla se prueba con `swift test` contra el núcleo de Mac y ROMs de prueba que genera el propio código de prueba.

**Tech Stack:** Swift 6, SwiftUI y UIKit (iOS 17+), Metal y MetalKit, AVFAudio (`AVAudioEngine`, `AVAudioSourceNode`, `AVAudioSession`), Accelerate (vImage), C11 con atómicos, Swift Testing y XCTest, XcodeGen, GitHub Actions `macos-26`.

**Spec:** `docs/superpowers/specs/2026-11-28-kairo-ios-design.md` (aprobado el 2026-11-28). Este plan cubre el hito **M1 Primer juego (GBA)** (§8.11). Parte de la rama `m0-esqueleto` (M0, PR #1).

## Cómo se verifica cada paso

Igual que en M0: el ambiente de Claude es Linux, sin Swift ni Xcode, así que **cada "correr" es un push a la rama `m1-primer-juego` y la lectura de CI**.

- La rama sale de `m0-esqueleto`. En la Tarea 1 se abre el pull request en borrador hacia `m0-esqueleto`; cuando M0 se una y se borre su rama, GitHub lo cambia solo a `main`. Claude se suscribe a su actividad.
- Dos commits por tarea: la prueba (CI en rojo por la razón esperada) y lo que la hace pasar (CI en verde). Nunca hacer push mientras corre CI (`cancel-in-progress` lo cancela).
- Los detalles se leen con `gh api repos/Xous3r/kairo/actions/jobs/<job>/logs`.
- Las capturas de CI no se pueden bajar desde la nube de Claude: el proxy bloquea `*.blob.core.windows.net`. La comparación con el lienzo se hace con capturas del iPhone del dueño (Tarea 12).
- Los núcleos tienen estado global: toda prueba que crea una `CoreSession` o un `EmulationRunner` vive dentro de la suite serializada `OneCoreAtATime` (Tarea 1).

## Decisiones de este plan

Las dos primeras cambian lo que el dueño ve en este hito, y se le cuentan antes de que pruebe.

1. **Abrir un juego en M1:** un botón temporal "Abrir un juego de GBA" en Inicio abre el selector de Archivos y el juego corre sin guardarse en una colección. M3 lo reemplaza por la importación real (§8.5).
2. **Las partidas todavía no se guardan.** Batería y estados llegan en M4: en M1, al salir del juego se pierde lo avanzado.
3. **Imagen:** el cuadro RGB565 se convierte a BGRA8 con vImage al copiarlo, y la textura es siempre `bgra8Unorm`. El simulador de iOS no tiene texturas `b5g6r5Unorm`, y convertir un cuadro de GBA cuesta menos de 1 ms. La Tarea 2 actualiza §8.3.
4. **Shaders:** se compilan al abrir el juego desde un texto en Swift (`makeLibrary(source:options:)`), así funcionan igual en `swift test`, en el simulador y en el iPhone.
5. **"Píxeles exactos" siempre prendido en M1.** El interruptor y el modo "bilineal nítido" llegan con Ajustes (M5).
6. **"Mostrar FPS"** va en Ajustes › PANTALLA sin la división Básico/Avanzado. Esa división llega en M5, y ahí el ajuste pasa a Avanzado, como en el lienzo.
7. **Ritmo:** en M1 solo existe "un cuadro por refresco" (GBA va a ~59,73, cerca de 60). El acumulador para juegos de 50 Hz llega en M2 con NES y SNES, junto con su prueba de §8.10. Si se pierde un refresco, el siguiente corre hasta 3 cuadros para no atrasarse. Después de una pausa no corre de golpe lo perdido.
8. **Audio:** se remuestrea desde la frecuencia con que el audio llega de verdad (la del núcleo × 60 / los cuadros por segundo del juego). El control dinámico (±0,5 %) solo corrige la deriva, y el búfer apunta a 50 ms.
9. **La Pausa de M1** trae solo "Volver al juego" y "Salir del juego". Estados, avance rápido, filtro y skin del control llegan en M4 y M5, y la hoja mide lo que su contenido. También se esconden el botón de velocidad del encabezado, el aviso "Guardado automático" y el filtro de tele antigua de la pantalla.
10. **Xcode corre la app en Release** (acción Run del esquema), así el iPhone mide la velocidad real. Las pruebas siguen en Debug. El atajo de pruebas que abre un juego al arrancar existe solo en Debug.
11. **`KairoTestSupport`:** un módulo nuevo de KairoKit, solo para pruebas, con las ROMs de prueba. No va dentro de la app. La Tarea 1 actualiza §8.8.
12. **Vibración al apretar** siempre prendida hasta M5, que trae su interruptor. Los sensores del iPhone también llegan en M5: hasta entonces la interfaz de sensores responde "no".

## Global Constraints

- iPhone solamente, iOS 17.0 como mínimo, solo vertical. Paquete: `.iOS(.v17)` y `.macOS(.v14)` (pruebas).
- Kairo nunca trae, descarga ni enlaza juegos, BIOS ni firmware. Las ROMs de prueba las genera el código de prueba: pintan colores, no son juegos y no llevan el logo de Nintendo.
- La app no usa internet.
- Todo texto visible y toda etiqueta de VoiceOver en español neutro, sin tecnicismos en los errores.
- Colores solo desde los tokens de `skins.json` (skin por defecto `arcade`). La imagen del juego y el cuerpo de la mascota (`#ECE6F7`) son las únicas excepciones.
- Letras: Chakra Petch (títulos), Manrope (texto) y Silkscreen (etiquetas pixel).
- Controles, interruptores y botones dibujados en SwiftUI con el estilo del lienzo. Lo del sistema que el lienzo no muestra (selector de Archivos, avisos, hoja de Compartir) queda como lo dibuja iOS.
- Zonas táctiles de 44 × 44 pt o más; texto con contraste de 4,5:1 o más; "Reducir movimiento" apaga las animaciones.
- Medidas del lienzo de 390 × 844, escaladas al ancho del teléfono (393).
- Nada que toque al núcleo corre en el hilo principal. El hilo de audio nunca espera un candado ni pide memoria.
- Repositorio público: ningún dato personal en archivos. `Config/Signing.local.xcconfig` queda fuera de git.
- Rama `m1-primer-juego` y pull request en español. Los mensajes de commit van en español y terminan con:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_015H5HYz9XC6MUu3Y1wKKT2x
  ```

## Review Focus

1. **Sonido durante 10 minutos con un reloj imperfecto:** refrescos con saltos de ±2 ms, uno perdido de vez en cuando y una pantalla que va a 59,94 en vez de 60. Se espera que no haya cortes ni que el búfer se llene. Prueba `tenMinutesWithoutCuts` en la Tarea 4.
2. **Algo interrumpe el juego:** una llamada, Siri, el Centro de control, ir a segundo plano, o conectar audífonos o Bluetooth. Se espera que el juego se pause, que al volver se vea Pausa, que no corra en cámara rápida para recuperar el tiempo y que el sonido vuelva. Pruebas `longStallDoesNotFastForward` y `resetAfterPauseRunsOneFrame` (Tarea 5), y `testGoingToBackgroundShowsPause`, `interruptionPausesTheGame` y `restartsAfterConfigurationChange` (Tarea 10).
3. **Dedos que se deslizan o que el sistema cancela:** pasar de A a B sin levantar, dos pulgares a la vez, o un gesto del sistema que cancela los toques. Se espera que ningún botón quede apretado. Pruebas `slideFromAToBMovesThePress`, `twoThumbs` y `cancelReleasesEverything` (Tarea 7).
4. **Un archivo que no es un juego de GBA:** vacío, de otro formato, demasiado grande o que no se puede leer. Se espera un mensaje en español y que la app siga andando. Pruebas `rejectsAFileThatIsNotAGame` (Tarea 1) y `GameOpenerTests` (Tarea 8).
5. **Salir y volver a jugar sin cerrar la app,** el mismo juego u otro. Se espera que el núcleo se vuelva a cargar limpio. Pruebas `secondSessionAfterCloseLoadsAgain` (Tarea 1) y `stopThenStartAgain` (Tarea 6).

## Archivos

```
Packages/KairoKit/Package.swift                         + producto KairoTestSupport
Packages/KairoKit/Sources/LibretroC/                    + kairo_audio_ring.{h,c}; kairo_log_install
Packages/KairoKit/Sources/KairoTestSupport/TestROM.swift
Packages/KairoKit/Sources/KairoEmulation/
  LibretroCoreLibrary.swift  CoreID.swift                (modificados)
  Session/   GameFile, EmulationDirectories, GameAVInfo, CoreOptions, CoreEnvironment, CoreSession, LibretroCallbacks
  Input/     JoypadButton, JoypadState, ControlTarget, CanvasMapping, GBAControlLayout, TouchTracker
  Video/     FrameMailbox, ScreenLayout, GameScreenRenderer
  Audio/     AudioRingBuffer, AudioResampler, AudioOutput
  Timing/    FramePacer, PerformanceMeter, PerformanceLog, FrameTicker
  EmulationRunner.swift
Packages/KairoKit/Tests/KairoEmulationTests/            una prueba por archivo de arriba, más OneCoreAtATime.swift
App/Game/        GameOpener, GameSessionModel, GameView, GameHeader, GameScreenView, CanvasStage,
                 GBAControlsView, ControlsTouchSurface, PauseOverlay
App/Components/  ArcadeButton, KairoSwitch, KairoGlyph (+ KairoLogo la usa)
App/Screens/     InicioView, AjustesView (modificados);  App/RootView.swift (modificado)
App/Resources/Assets.xcassets/  abrir-juego, volver, jugar, salir, ajustes-fps, ajustes-registro
AppTests/KairoTests/    Support/PixelCounting.swift, GameOpenerTests, GameSessionModelTests,
                        GBAControlsDrawingTests, AudioOutputTests (+ AppSetupTests)
AppTests/KairoUITests/  JugandoTests, PausaTests, RendimientoTests
Config/Kairo-Info.plist  project.yml  .github/workflows/ci.yml
```

---

### Task 1: Puente libretro: el núcleo de GBA corre en la Mac

**Files:**
- Modify: `Packages/KairoKit/Package.swift`:
  - Producto `.library(name: "KairoTestSupport", targets: ["KairoTestSupport"])` y `.target(name: "KairoTestSupport")`, sin dependencias.
  - `KairoEmulationTests` depende de `["KairoEmulation", "KairoTestSupport"]`.
- Create: `Sources/KairoTestSupport/TestROM.swift`
- Modify: `Sources/LibretroC/include/kairo_log.h` y `kairo_log.c`, `Sources/KairoEmulation/LibretroCoreLibrary.swift` y `CoreID.swift`
- Create: `Sources/KairoEmulation/Session/{GameFile, EmulationDirectories, GameAVInfo, CoreOptions, CoreEnvironment, CoreSession, LibretroCallbacks}.swift` y `Sources/KairoEmulation/Input/{JoypadButton, JoypadState}.swift`
- Test: `Tests/KairoEmulationTests/{OneCoreAtATime, TestROMTests, CoreOptionsTests, CoreEnvironmentTests, CoreSessionTests}.swift`
- Modify: el spec §8.8, en el commit de la implementación: la línea de `Packages/KairoKit/` nombra `KairoTestSupport (solo pruebas)`.

Las rutas `Sources/` y `Tests/` son relativas a `Packages/KairoKit/`.

**Interfaces:**
- Consumes: `LibretroCoreLibrary`, `CoreID`, `CoreLocator` (M0) y `Cores/build/macos/mgba_libretro.dylib`.
- Produces:
  - C: `void kairo_log_install(struct retro_log_callback *callback);` pone `kairo_log_printf` en `callback->log`. Swift no puede tomar la dirección de una función con argumentos variables.
  - `TestROM` (KairoTestSupport):
    - `public static let red: UInt16 = 0x001F`, `green = 0x03E0` y `blue = 0x7C00`, en BGR555.
    - `public static func gba(released: UInt16 = red, pressed: UInt16 = green) -> Data`: 512 bytes que pintan toda la pantalla de `released`, o de `pressed` mientras A está apretado.
  - `public struct GameFile: Sendable { name: String; data: Data; path: String? }` con `init(name:data:path: = nil)`. `name` es el nombre del archivo como lo eligió la persona.
  - `public struct EmulationDirectories: Sendable { system: URL; saves: URL }`
  - `public enum PixelFormat: Sendable, Equatable { case rgb565, xrgb8888 }`
  - `public struct GameAVInfo: Equatable, Sendable { baseWidth, baseHeight, maxWidth, maxHeight: Int; aspectRatio, fps, sampleRate: Double }`. Si el núcleo da una proporción de 0 o menos, vale `baseWidth / baseHeight`.
  - `public enum EmulationError: Error, Equatable { case coreUnavailable, gameRejected, anotherGameRunning }`
  - `public enum JoypadButton: Int, CaseIterable, Sendable { case b = 0, y, select, start, up, down, left, right, a, x, l, r }`, con `var bit: UInt16 { 1 << rawValue }`. Son los números de libretro.
  - `public final class JoypadState: Sendable`: `init()`, `var mask: UInt16 { get }` y `func set(mask: UInt16)`, con `OSAllocatedUnfairLock`.
  - `public protocol CoreSessionSink: AnyObject`, que la sesión guarda `weak`:
    - `func videoFrame(_ pixels: UnsafeRawPointer, width: Int, height: Int, pitch: Int, format: PixelFormat)`
    - `func audioFrames(_ samples: UnsafePointer<Int16>, count: Int)`: `count` cuadros estéreo intercalados.
    - `func avInfoChanged(_ info: GameAVInfo)`
  - `public final class CoreSession` (se usa desde un solo hilo):
    - `init(library: LibretroCoreLibrary, coreID: CoreID, directories: EmulationDirectories, joypad: JoypadState, sink: CoreSessionSink) throws(EmulationError)`: lanza `.anotherGameRunning` si ya hay una sesión viva.
    - `func load(_ game: GameFile) throws(EmulationError) -> GameAVInfo`: lanza `.gameRejected` si `retro_load_game` devuelve `false`.
    - `func runFrame()`
    - `func close()`: llama a `retro_unload_game` (si cargó) y `retro_deinit`, y libera el lugar de sesión activa. Es idempotente y `deinit` la llama.
  - `extension CoreID { public var kairoDefaultOptions: [String: String] }`: mgba da `["mgba_use_bios": "OFF"]`; los demás, `[:]` (bsnes suma los suyos en M2).
  - Internos, para las pruebas:
    - `final class CoreOptions`: `init(overrides: [String: String])`, `func define(_ variables: UnsafePointer<retro_variable>)` y `func value(for key: String) -> UnsafePointer<CChar>?`
    - `final class CoreEnvironment`: `init(directories:options:)`, `var pixelFormat: PixelFormat?`, `var avInfo: GameAVInfo?`, `var onAVInfoChange: ((GameAVInfo) -> Void)?` y `func handle(_ command: UInt32, _ data: UnsafeMutableRawPointer?) -> Bool`
    - `enum LibretroInput { static func state(mask: UInt16, port: UInt32, device: UInt32, index: UInt32, id: UInt32) -> Int16 }`

**La ROM de prueba** (ARM, palabras de 32 bits en little-endian; todo lo demás en cero hasta 512 bytes):

| Dirección | Palabra | Qué hace |
|---|---|---|
| `0x00` | `EA00002E` | `b 0xC0`: el byte 3 queda en `0xEA`, como pide mGBA |
| `0x04`–`0x9F` | ceros | sin el logo de Nintendo |
| `0xA0` | `"KAIRO PRUEBA"` (12 bytes ASCII) | título |
| `0xB2` | byte `0x96` | valor fijo del encabezado |
| `0xBD` | byte `(-(suma de 0xA0…0xBC) - 0x19) & 0xFF` | complemento |
| `0xC0` | `E3A00301` `E59F1030` `E1C010B0` | `DISPCNT` = modo 3 con BG2 |
| `0xCC` | `E3A03301` `E2833E13` `E1D340B0` `E3140001` | lee `KEYINPUT` (`0x04000130`); A apretado deja el bit 0 en 0 |
| `0xDC` | `059F101C` `159F101C` | color `pressed` si A está apretado; si no, `released` |
| `0xE4` | `E3A00406` `E3A02C4B` `E4801004` `E2522001` `1AFFFFFC` `EAFFFFF3` | llena la VRAM (19 200 palabras) y vuelve a leer A |
| `0xFC` | `00000403` | valor de `DISPCNT` |
| `0x100` | `pressed | pressed << 16` | |
| `0x104` | `released | released << 16` | |

mGBA entrega RGB565: rojo `0xF800`, verde `0x07C0` y azul `0x001F`. Llenar la pantalla tarda unos 2,5 cuadros.

**El entorno** (`CoreEnvironment.handle`):

| Comando | Respuesta |
|---|---|
| `GET_SYSTEM_DIRECTORY` (9) y `GET_SAVE_DIRECTORY` (31) | la ruta de `system` o `saves`, como texto de C que no cambia de lugar; `true` |
| `SET_PIXEL_FORMAT` (10) | RGB565 (2) o XRGB8888 (1): lo guarda y responde `true`. 0RGB1555 (0): `false` |
| `SET_VARIABLES` (16) | define las opciones: el valor por defecto es el primero de la lista, salvo que `kairoDefaultOptions` traiga uno válido; `true` |
| `GET_VARIABLE` (15) | el valor actual, o `false` si la clave no existe |
| `GET_VARIABLE_UPDATE` (17) | escribe `false`; `true` |
| `GET_CORE_OPTIONS_VERSION` (52) | escribe 0; `true` |
| `GET_LOG_INTERFACE` (27) | `kairo_log_install`; `true` |
| `GET_CAN_DUPE` (3) | escribe `true`; `true` |
| `GET_INPUT_BITMASKS` (`51 \| 0x10000`) | `true` |
| `GET_LANGUAGE` (39) | escribe `RETRO_LANGUAGE_SPANISH` (3); `true` |
| `SET_GEOMETRY` (37) | actualiza tamaño y proporción; `true` |
| `SET_SYSTEM_AV_INFO` (32) | actualiza todo y llama a `onAVInfoChange`; `true` |
| cualquier otro, también los sensores (M5) | `false` |

- [ ] **Step 1: Pull request y suscripción.** La rama `m1-primer-juego` ya está en GitHub: sale de `m0-esqueleto` y su primer commit es este plan. Abrir el PR en borrador (`gh api repos/Xous3r/kairo/pulls -f title="M1: primer juego de GBA" -f head=m1-primer-juego -F draft=true -f base=m0-esqueleto -f body="$cuerpo"`, con un cuerpo en español: qué trae M1, el enlace a este plan y el pie de atribución) y después `subscribe_pr_activity`.

- [ ] **Step 2: Escribir las pruebas que fallan**

```swift
// OneCoreAtATime.swift: los núcleos tienen estado global, así que todo lo que abre una
// sesión vive en extensiones de esta suite y corre de a una prueba.
@Suite(.serialized) struct OneCoreAtATime {}
```

```swift
// TestROMTests.swift
@Test func headerWithoutTheLogo() {
    let rom = [UInt8](TestROM.gba())
    #expect(rom.count == 512)
    #expect(rom[3] == 0xEA && rom[0xB2] == 0x96)
    #expect(rom[0x04..<0xA0].allSatisfy { $0 == 0 })
    #expect((rom[0xA0...0xBD].reduce(0) { $0 + Int($1) } + 0x19) & 0xFF == 0)
    #expect(word(rom, at: 0x100) == 0x03E0_03E0 && word(rom, at: 0x104) == 0x001F_001F)
}
```

```swift
// CoreOptionsTests.swift (las opciones se arman con strdup en la prueba)
@Test func classicVariablesWithKairoDefaults()
// define [("mgba_use_bios", "Use BIOS file if found; ON|OFF"), ("mgba_frameskip", "Frameskip; disabled|auto")]
// con overrides ["mgba_use_bios": "OFF"] → value("mgba_use_bios") == "OFF", value("mgba_frameskip") == "disabled"
@Test func invalidOverrideFallsBackToTheDefault()   // override "MAYBE" → "ON"
@Test func unknownKeyHasNoValue()                   // value("nope") == nil
```

```swift
// CoreEnvironmentTests.swift
@Test func pixelFormats()            // 2 → true y .rgb565; 1 → true y .xrgb8888; 0 → false y sigue .xrgb8888
@Test func spanishBitmasksAndDupe()  // GET_LANGUAGE escribe 3; GET_INPUT_BITMASKS true; GET_CAN_DUPE escribe true
@Test func optionsVersionZero()      // GET_CORE_OPTIONS_VERSION escribe 0 y responde true
@Test func stableDirectories()       // GET_SYSTEM_DIRECTORY da system.path, y el mismo puntero dos veces
@Test func unknownSaysNo()           // 0xDEAD → false; GET_SENSOR_INTERFACE (25 | 0x10000) → false
@Test func geometryUpdates()         // con avInfo de 240×160: SET_GEOMETRY con proporción 0 → aspectRatio 1,5;
                                     // SET_SYSTEM_AV_INFO con fps 50 → onAVInfoChange recibe fps 50
@Test func inputAnswersFromTheMask() {
    let mask = JoypadButton.a.bit | JoypadButton.up.bit
    #expect(LibretroInput.state(mask: mask, port: 0, device: 1, index: 0, id: 256) == 0x0110)
    #expect(LibretroInput.state(mask: mask, port: 0, device: 1, index: 0, id: 8) == 1)
    #expect(LibretroInput.state(mask: mask, port: 0, device: 1, index: 0, id: 0) == 0)
    #expect(LibretroInput.state(mask: mask, port: 1, device: 1, index: 0, id: 8) == 0)
    #expect(LibretroInput.state(mask: mask, port: 0, device: 2, index: 0, id: 8) == 0)
}
```

```swift
// CoreSessionTests.swift: extension OneCoreAtATime { @Suite struct Session { … } }
// RecordingSink guarda una copia del último cuadro y suma los cuadros de audio.
@Test func gbaTestROMPaintsRed() throws {
    let info = try session.load(GameFile(name: "Prueba.gba", data: TestROM.gba()))
    #expect(info.baseWidth == 240 && info.baseHeight == 160 && info.aspectRatio == 1.5)
    #expect(abs(info.fps - 59.7275) < 0.001 && info.sampleRate == 65536)
    for _ in 0..<120 { session.runFrame() }
    #expect(sink.format == .rgb565 && sink.width == 240 && sink.height == 160 && sink.pitch == 512)
    #expect(sink.pixel(x: 120, y: 80) == 0xF800 && sink.pixel(x: 0, y: 0) == 0xF800)
    #expect(abs(sink.audioFrames - 131_670) < 4_096)   // 65 536 × 120 / 59,7275
}
@Test func buttonAReachesTheGame()             // joypad A + 10 cuadros → 0x07C0; soltar + 10 cuadros → 0xF800
@Test func secondSessionAfterCloseLoadsAgain() // close; sesión nueva con released: blue → 0x001F
@Test func onlyOneSessionAtATime()             // con una viva, la segunda lanza .anotherGameRunning
@Test func rejectsAFileThatIsNotAGame()        // 512 ceros → .gameRejected; close; otra sesión carga la ROM
@Test func appliesKairoDefaults()              // después de cargar: GET_VARIABLE "mgba_use_bios" == "OFF"
```

- [ ] **Step 3: Commit, push y verificar que falla.** Expected: CI en rojo en "Pruebas de KairoKit", porque los tipos no existen.

- [ ] **Step 4: Implementar.**
  - Las funciones de C (`retro_environment_t` y las demás) son clausuras `@convention(c)` globales y sin captura. Leen `nonisolated(unsafe) weak var activeSession: CoreSession?`.
  - Orden: `retro_set_environment`, los cinco `retro_set_*` de video, audio y entrada, `retro_init`, `retro_load_game` y `retro_get_system_av_info`.
  - `LibretroCoreLibrary` resuelve en su `init` todas las funciones que usa la sesión, con `.missingSymbol`.
  - Los bytes y la ruta del juego quedan en memoria propia hasta `retro_unload_game`.
  - Los textos de `GET_VARIABLE` no cambian de lugar hasta el siguiente `SET_VARIABLES`.
  - El registro del núcleo va a `Logger(subsystem: "app.kairo", category: "nucleo")`.
  - Un cuadro con `data == NULL` repite el anterior: se ignora. Si llega un cuadro sin formato elegido, también se ignora y se anota una vez.
  - Si Swift no importa una macro compuesta como `GET_INPUT_BITMASKS`, defínela en Swift con su valor (`0x10033`).

- [ ] **Step 5: Commit y push.** Commit: `KairoEmulation: sesión de libretro con el núcleo de GBA`. Expected: CI en verde.

---

### Task 2: Buzón de cuadros y tamaño con "Píxeles exactos"

**Files:**
- Create: `Sources/KairoEmulation/Video/FrameMailbox.swift`, `Sources/KairoEmulation/Video/ScreenLayout.swift`
- Test: `Tests/KairoEmulationTests/FrameMailboxTests.swift`, `ScreenLayoutTests.swift`
- Modify: el spec §8.3 "Video", en el commit de la implementación: RGB565 se convierte a BGRA8 al copiarlo y la textura es `bgra8Unorm` (decisión 3).

**Interfaces:**
- Consumes: `PixelFormat` (Tarea 1).
- Produces:
  - `public struct FrameSnapshot { width, height, bytesPerRow: Int; sequence: UInt64; pixels: UnsafeRawBufferPointer }`, en BGRA8. Vale solo dentro del cierre que lo recibe.
  - `public final class FrameMailbox: @unchecked Sendable`, un búfer triple:
    - `init()`
    - `func publish(_ pixels: UnsafeRawPointer, width: Int, height: Int, pitch: Int, format: PixelFormat)`: hilo de emulación. Convierte RGB565 con `vImageConvert_RGB565toBGRA8888` y copia XRGB8888 fila por fila (el shader ignora el alfa).
    - `func withLatestFrame<R>(_ body: (FrameSnapshot) throws -> R) rethrows -> R?`: hilo principal. Da el cuadro completo más nuevo, o `nil` si todavía no hay ninguno.
    - El candado cubre solo el cambio de índices: quien escribe nunca toca el cuadro que se está leyendo.
  - `public enum ScreenLayout { static func exactPixels(frame: CGSize, aspectRatio: Double, in container: CGSize) -> CGRect }`, todo en píxeles:
    - El alto crece en un múltiplo entero `k`, el mayor que quepa, y el ancho es `alto × aspectRatio` redondeado.
    - Se centra con origen redondeado hacia abajo.
    - Si no cabe ni en `k = 1`, se achica conservando la proporción.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func nothingBeforeTheFirstFrame()    // withLatestFrame { _ in } == nil
@Test func rgb565BecomesBGRA()
// 2×2 con pitch 8 (relleno 0xAAAA): [0xF800, 0x07E0, 0x001F, 0xFFFF] →
// BGRA (0,0,255,255) (0,255,0,255) (255,0,0,255) (255,255,255,255)
@Test func xrgb8888KeepsItsColors()        // 0x00FF0000 → B 0, G 0, R 255
@Test func honorsPitch()                   // 240×160 RGB565 con pitch 512 → bytesPerRow 960; el píxel (239, 159) correcto
@Test func readerGetsTheNewest()           // publicar 3 → sequence 3; leer de nuevo sin publicar → 3
@Test func writerNeverTouchesTheFrameBeingRead()
// dentro de withLatestFrame (rojo) se publican dos cuadros azules; los bytes del rojo no cambian
@Test func sizeChange()                    // 240×160 y luego 256×224 → el último mide 256×224
```

```swift
@Test func gbaOnTheIPhone15() {
    #expect(ScreenLayout.exactPixels(frame: .init(width: 240, height: 160), aspectRatio: 1.5,
                                     in: .init(width: 1034, height: 689)) == CGRect(x: 37, y: 24, width: 960, height: 640))
}
@Test func fourByThree()       // 256×240, 4/3, en 1034×689 → (197, 104, 640, 480)
@Test func tooSmallToScale()   // 240×160, 1,5, en 200×100 → (25, 0, 150, 100)
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit".
- [ ] **Step 3: Implementar** y actualizar el spec §8.3.
- [ ] **Step 4: Commit y push.** Commit: `KairoEmulation: buzón de cuadros y tamaño con píxeles exactos`. Expected: CI en verde.

---

### Task 3: La imagen en Metal

**Files:**
- Create: `Sources/KairoEmulation/Video/GameScreenRenderer.swift`
- Test: `Tests/KairoEmulationTests/GameScreenRendererTests.swift`

**Interfaces:**
- Consumes: `FrameMailbox`, `FrameSnapshot` y `ScreenLayout.exactPixels` (Tarea 2).
- Produces: `public final class GameScreenRenderer: NSObject, MTKViewDelegate`:
  - `init?(device: MTLDevice, mailbox: FrameMailbox)`: `nil` si el shader no compila.
  - `var aspectRatio: Double`: 1,5 por defecto. La app le pone el de `GameAVInfo`.
  - `func encode(into target: MTLTexture, commandBuffer: MTLCommandBuffer)`: limpia en negro y dibuja el último cuadro en el rectángulo de `exactPixels`. Muestrea con `nearest`, el fragmento devuelve alfa 1 y la textura se vuelve a subir solo si cambió `sequence`.
  - `draw(in:)` usa `encode` con la textura del drawable.
  - El shader vive en un texto de Swift y se compila con `device.makeLibrary(source:options:)` (decisión 4).

- [ ] **Step 1: Escribir la prueba que falla**

```swift
@Test func drawsTheFrameWithExactPixels() throws {
    let device = try #require(MTLCreateSystemDefaultDevice(), "esta Mac no tiene Metal")
    // buzón con un cuadro de 240×160 RGB565 rojo; destino 1034×689 bgra8Unorm, .shared, [.renderTarget, .shaderRead]
    // encode, commit, waitUntilCompleted y leer con getBytes:
    #expect(pixel(517, 344) == red && pixel(37, 24) == red && pixel(996, 663) == red)
    #expect(pixel(36, 24) == black && pixel(997, 663) == black && pixel(517, 10) == black)
}
@Test func blackBeforeTheFirstFrame()   // sin cuadros: el centro (517, 344) negro
```

Si el runner de CI no tuviera Metal (`#require` falla), estas pruebas pasan a las pruebas de la app en el simulador, sin cambiar lo que revisan.

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit".
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `KairoEmulation: la imagen del juego en Metal`. Expected: CI en verde.

---

### Task 4: Sonido sin cortes: búfer circular y remuestreo

**Files:**
- Create: `Sources/LibretroC/include/kairo_audio_ring.h`, `Sources/LibretroC/kairo_audio_ring.c`
- Create: `Sources/KairoEmulation/Audio/AudioRingBuffer.swift`, `Sources/KairoEmulation/Audio/AudioResampler.swift`
- Test: `Tests/KairoEmulationTests/AudioRingBufferTests.swift`, `AudioResamplerTests.swift`

**Interfaces:**
- Produces:
  - C, un solo productor y un solo consumidor, con índices `_Atomic size_t` (acquire/release). Los cuadros son estéreo `int16_t` intercalados y la capacidad se redondea a una potencia de 2.
    - `kairo_audio_ring *kairo_audio_ring_create(size_t capacity_frames);` y `void kairo_audio_ring_destroy(kairo_audio_ring *);`
    - `size_t kairo_audio_ring_capacity(const kairo_audio_ring *);` y `size_t kairo_audio_ring_available(const kairo_audio_ring *);`
    - `size_t kairo_audio_ring_write(kairo_audio_ring *, const int16_t *frames, size_t count);`: escribe lo que cabe y devuelve cuánto.
    - `size_t kairo_audio_ring_read(kairo_audio_ring *, int16_t *out, size_t count);`
    - `void kairo_audio_ring_discard(kairo_audio_ring *);`: solo el consumidor.
  - `public final class AudioRingBuffer: @unchecked Sendable`, que envuelve lo de C: `init(capacity:)`, `capacity`, `available`, `@discardableResult write(_:count:) -> Int`, `read(into:count:) -> Int` y `discardAll()`.
  - `public final class AudioResampler: @unchecked Sendable`:
    - `static let rateControlLimit = 0.005` y `static let targetLatency = 0.05` (segundos de audio de entrada).
    - `init(ring: AudioRingBuffer)`
    - `func setSourceRate(_ hz: Double)`, `func setOutputRate(_ hz: Double)` y `func setPaused(_ paused: Bool)`, desde cualquier hilo.
    - `func render(left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, frames: Int)`: hilo de audio. No espera candados (`withLockIfAvailable`) ni pide memoria.
    - `var underruns: Int { get }`
    - `static func ratio(base: Double, available: Double, target: Double) -> Double`

**Cómo suena:**
- `base = sourceRate / outputRate`.
- `ratio = base × (1 + 0,005 × clamp((lleno − meta) / meta, −1, 1))`, con `meta = sourceRate × 0,05` y `lleno` como promedio móvil (α = 0,01 por llamada), para que el tono no tiemble.
- Interpolación lineal entre cuadros, de `Int16` a `Float` dividiendo por 32 768.
- **Llenado previo:** entrega silencio hasta que el búfer llega a la meta. Si se vacía jugando, rellena con silencio, suma 1 a `underruns` y vuelve a esperar la meta.
- **En pausa:** silencio, sin contar cortes. Al seguir, descarta lo viejo y espera la meta.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func ringKeepsOrderAndWraps()        // capacidad pedida 6 → 8; escribir 5, leer 3, escribir 5 (da la vuelta),
                                           // leer 7 en orden; lleno: write devuelve menos que count
@Test func ringSurvivesTwoThreads()        // 1 000 000 cuadros numerados entre dos hilos: llegan todos, en orden
@Test func ratioFollowsTheFill() {
    #expect(AudioResampler.ratio(base: 1, available: 100, target: 100) == 1)
    #expect(abs(AudioResampler.ratio(base: 1, available: 200, target: 100) - 1.005) < 1e-12)
    #expect(abs(AudioResampler.ratio(base: 1, available: 0, target: 100) - 0.995) < 1e-12)
    #expect(abs(AudioResampler.ratio(base: 1, available: 5000, target: 100) - 1.005) < 1e-12)
}
@Test func silentUntilTheTargetFill()      // búfer vacío: 512 cuadros en cero y underruns == 0
@Test func tenMinutesWithoutCuts()
// Reloj simulado y determinista (generador con semilla fija), 10 minutos:
// - núcleo a 65 536 Hz y 59,7275 cuadros por segundo; cada refresco produce 65 536 / 59,7275 cuadros
//   (con la fracción acumulada);
// - la pantalla va de verdad a 59,94 Hz con saltos de ±2 ms, pero setSourceRate(65 536 × 60 / 59,7275);
// - cada 600 refrescos se pierde uno y el siguiente produce el doble;
// - la salida pide 512 cuadros a 48 000 Hz.
// Expected: underruns == 0; ninguna escritura rechazada; al final, lleno entre 0,5 y 1,5 veces la meta.
@Test func pauseDoesNotCountCuts()         // 5 s en pausa sin producir y después seguir: underruns == 0
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit".
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `KairoEmulation: búfer de audio y remuestreo con control de tasa`. Expected: CI en verde.

---

### Task 5: Ritmo de cuadros y medición

**Files:**
- Create: `Sources/KairoEmulation/Timing/FramePacer.swift`, `Sources/KairoEmulation/Timing/PerformanceMeter.swift`
- Test: `Tests/KairoEmulationTests/FramePacerTests.swift`, `PerformanceMeterTests.swift`

**Interfaces:**
- Produces:
  - `public struct FramePacer: Sendable`:
    - `static let maxFramesPerTick = 3`
    - `init(coreFPS: Double, refreshRate: Double)`
    - `var audioRateFactor: Double`: `refreshRate / coreFPS`.
    - `mutating func tick(at timestamp: TimeInterval) -> (frames: Int, missed: Int)`. El primer refresco, o el primero después de `reset()`, da `(1, 0)`. Después, con `n = round(transcurrido × refreshRate)`, da `frames = clamp(n, 1, 3)` y `missed = max(n − 1, 0)`.
    - `mutating func reset()`
  - `public struct PerformanceSample: Equatable, Sendable { end: TimeInterval; fps: Int; missedFrames: Int; audioUnderruns: Int }`
  - `public struct SessionPerformance: Equatable, Sendable { duration: TimeInterval; averageFPS: Double; lowestFPS: Int; missedFrames: Int; audioUnderruns: Int; intervals: [PerformanceSample] }`
  - `public final class PerformanceMeter: @unchecked Sendable`:
    - `init()`
    - `func record(frames: Int, missed: Int, underrunsTotal: Int, at playTime: TimeInterval)`: hilo de emulación. `playTime` es el tiempo de juego (Tarea 6).
    - `var latest: PerformanceSample? { get }`: el último segundo completo.
    - `func report() -> SessionPerformance`:
      - `averageFPS` = cuadros de los segundos completos / segundos completos (0 si no hay ninguno).
      - `lowestFPS` = el peor segundo completo.
      - `intervals` = uno por cada 10 s completos, con el promedio redondeado.
      - `duration` = el último `playTime`.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func steadySixty()                  // 600 refrescos en k/60 → 600 cuadros, 0 perdidos
@Test func jitterStillOneFrame()          // refrescos en k/60 ± 4 ms → siempre 1
@Test func missedVsyncCatchesUp()         // en 0, 1/60 y 3/60 → cuadros 1, 1, 2; perdidos 0, 0, 1
@Test func longStallDoesNotFastForward()  // en 0 y en 5,0 → (3, 299)
@Test func resetAfterPauseRunsOneFrame()  // en 0, reset(), en 10,0 → (1, 0)
@Test func gbaAudioFactor()               // 59,7275 y 60 → |audioRateFactor − 1,004562| < 1e-6
```

```swift
@Test func sixtyPerSecond()               // 180 refrescos de 1 cuadro en k/60 → latest.fps == 60; report.averageFPS == 60
@Test func lowestSecond()                 // segundo 0: 60 cuadros; segundo 1: 45 cuadros y 15 perdidos;
                                          // segundo 2: 60 → lowestFPS 45, missedFrames 15
@Test func tenSecondIntervals()           // 25 s estables → 2 intervalos (end 10 y 20) con fps 60
@Test func underrunsPerInterval()         // underrunsTotal pasa de 0 a 2 en t = 12 → intervals[1].audioUnderruns == 2,
                                          // report.audioUnderruns == 2
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit".
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `KairoEmulation: ritmo de cuadros y medición de rendimiento`. Expected: CI en verde.

---

### Task 6: El hilo de emulación

**Files:**
- Create: `Sources/KairoEmulation/Timing/FrameTicker.swift`, `Sources/KairoEmulation/EmulationRunner.swift`
- Test: `Tests/KairoEmulationTests/EmulationRunnerTests.swift`, dentro de `OneCoreAtATime`

**Interfaces:**
- Consumes: `CoreSession` y lo demás de la Tarea 1, `FrameMailbox` (Tarea 2), `AudioRingBuffer` y `AudioResampler` (Tarea 4), y `FramePacer` y `PerformanceMeter` (Tarea 5).
- Produces:
  - `public protocol FrameTicker: AnyObject, Sendable`:
    - `var refreshRate: Double { get }`
    - `func start(on runLoop: RunLoop, handler: @escaping (TimeInterval) -> Void)`
    - `func setPaused(_ paused: Bool)` y `func stop()`
  - `public final class ManualTicker: FrameTicker, @unchecked Sendable`, para pruebas:
    - `init(refreshRate: Double = 60)`
    - `func fire(count: Int)`: encola `count` refrescos en el run loop del hilo, seguidos a `refreshRate` desde el último (el primero en 0). En pausa no hace nada, como un `CADisplayLink` pausado.
  - `#if os(iOS) public final class DisplayLinkTicker: FrameTicker`: un `CADisplayLink` en el run loop del hilo, con `preferredFrameRateRange` de 60 y `timestamp` como hora.
  - `public final class EmulationRunner: @unchecked Sendable`:
    - `init(coreURL: URL?, coreID: CoreID, game: GameFile, directories: EmulationDirectories, ticker: any FrameTicker)`
    - `let mailbox: FrameMailbox`, `let joypad: JoypadState`, `let resampler: AudioResampler` y `let meter: PerformanceMeter`. El resampler lee de un `AudioRingBuffer` de 16 384 cuadros que el hilo de emulación llena con el audio del núcleo.
    - `private(set) var coreDescription: String`: nombre y versión del núcleo según `systemInfo()` de M0 (por ejemplo "mGBA 0.11-dev 7a12d6d"). Vacío antes de `start()`.
    - `func start() async throws(EmulationError) -> GameAVInfo`:
      - Crea el hilo "Kairo · emulación" (`qualityOfService = .userInteractive`, con un `Port` para que el run loop no se vacíe).
      - En ese hilo, abre el núcleo (`.coreUnavailable` si `coreURL` es `nil`, si no abre o si `libraryName` no es el de `coreID`), crea la sesión y carga el juego.
      - Pone `resampler.setSourceRate(sampleRate × pacer.audioRateFactor)` y arranca el ticker.
      - Si algo falla, cierra todo y termina el hilo antes de lanzar el error.
    - Si el núcleo avisa un `GameAVInfo` nuevo, el runner rehace el pacer y la frecuencia del resampler.
    - `func pause()` y `func resume()`, encolados en el run loop del hilo. Pausar detiene el ticker y llama a `resampler.setPaused(true)`. Seguir hace `pacer.reset()` y `resampler.setPaused(false)`, que vuelve a esperar el llenado.
    - `func stop() async -> SessionPerformance`: detiene el ticker, cierra la sesión y termina el hilo.
    - `func sync() async`: vuelve cuando el hilo hizo todo lo que tenía encolado.
    - **En cada refresco:** pide `(frames, missed)` al pacer, corre `frames` cuadros y llama a `meter.record(frames:missed:underrunsTotal: resampler.underruns, at: playTime)`.
    - **Tiempo de juego:** avanza con los refrescos, pero el primero después de seguir suma un solo refresco, así la pausa no cuenta.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func runsOneFramePerTick() async throws {
    let ticker = ManualTicker()
    let runner = EmulationRunner(coreURL: mgbaURL, coreID: .mgba, game: GameFile(name: "Prueba.gba", data: TestROM.gba()),
                                 directories: tempDirectories(), ticker: ticker)
    let info = try await runner.start()
    #expect(info.baseWidth == 240)
    ticker.fire(count: 120); await runner.sync()
    let center = try #require(runner.mailbox.withLatestFrame { ($0.sequence, bgra($0, x: 120, y: 80)) })
    #expect(center.0 == 120 && center.1 == [0, 0, 255, 255])   // BGRA: rojo
    #expect(runner.meter.latest?.fps == 60)
    _ = await runner.stop()
}
@Test func pausedRunsNothing()       // pause; fire 30; sync → sequence igual; resume; fire 1; sync → sequence + 1
@Test func stopThenStartAgain()      // stop → duration > 0; un runner nuevo con released: blue → centro [255, 0, 0, 255]
@Test func nonGameFailsCleanly()     // 512 ceros → .gameRejected; después un runner con la ROM arranca bien
@Test func missingOrWrongCore()      // coreURL nil → .coreUnavailable; el dylib de Nestopia como .mgba → .coreUnavailable
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit".
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `KairoEmulation: hilo de emulación con un cuadro por refresco`. Expected: CI en verde.

---

### Task 7: Controles táctiles de GBA: geometría

**Files:**
- Create: `Sources/KairoEmulation/Input/{ControlTarget, CanvasMapping, GBAControlLayout, TouchTracker}.swift`
- Test: `Tests/KairoEmulationTests/TouchControlsTests.swift`

**Interfaces:**
- Consumes: `JoypadButton` (Tarea 1).
- Produces (todo en puntos del lienzo de 390 × 844):
  - `public enum ControlTarget: Hashable, Sendable { case button(JoypadButton), menu }`
  - `public struct CircleRegion: Equatable, Sendable { center: CGPoint; radius: CGFloat }`
  - `public struct CanvasMapping: Sendable`, que escala al ancho con el origen arriba:
    - `static let canvasSize = CGSize(width: 390, height: 844)`
    - `init(viewSize: CGSize)` y `var scale: CGFloat` (`viewSize.width / 390`)
    - `func canvasPoint(fromView: CGPoint) -> CGPoint`
  - `public enum GBAControlLayout` (del lienzo, `Jugando.dc.html`):

    | Control | Zona |
    |---|---|
    | `l` | rect (12, 372, 128, 46) |
    | `r` | rect (250, 372, 128, 46) |
    | `dpad` | rect (26, 470, 156, 156), centro (104, 548) |
    | `a` | círculo (316, 528), radio 40 |
    | `b` | círculo (228, 592), radio 40 |
    | `select` | rect (76, 676, 72, 44) |
    | `start` | rect (242, 676, 72, 44) |
    | `menu` | círculo (195, 696), radio 26 |

    - `static let faceSlop: CGFloat = 8`: A y B aceptan toques a radio 48.
    - `static let dpadDeadZone: CGFloat = 12` y `static let dpadDrift: CGFloat = 24`.
    - `static func targets(at point: CGPoint) -> Set<ControlTarget>` devuelve el primer control que toca, revisando en este orden: menú, A, B, Select, Start, L, R y la cruceta agrandada en `dpadDrift`. La cruceta da una o dos direcciones.
    - **Cruceta:** dentro de la zona muerta, nada. Si no, 8 sectores de 45° según el ángulo desde el centro, con y hacia abajo: 0° derecha, 45° derecha y abajo, 90° abajo, y así.
  - `public struct TouchEvent: Equatable, Sendable { newlyPressed: Set<ControlTarget>; menuTapped: Bool }`
  - `public struct TouchTracker: Sendable`:
    - `init()`
    - `private(set) var pressed: Set<ControlTarget>` y `var mask: UInt16` (solo botones, sin el menú)
    - `mutating func began(_ touch: Int, at: CGPoint) -> TouchEvent`
    - `mutating func moved(_ touch: Int, to: CGPoint) -> TouchEvent`: el dedo aprieta lo que tiene debajo ahora.
    - `mutating func ended(_ touch: Int, at: CGPoint) -> TouchEvent`
    - `mutating func cancelAll() -> TouchEvent`
    - `menuTapped` es `true` cuando un dedo empezó y terminó sobre el menú.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
@Test func centersHitTheirControl()   // (76,395) l · (314,395) r · (316,528) a · (228,592) b · (112,698) select ·
                                      // (278,698) start · (195,696) menu: cada uno da solo su control
@Test func dpadEightDirections()      // centro + 50 pt a 0°, 45°, …, 315° → [right], [right,down], [down], [down,left],
                                      // [left], [left,up], [up], [up,right]
@Test func dpadDeadZone()             // (109, 548) → []
@Test func dpadToleratesThumbDrift()  // (192, 548) → [right]
@Test func emptySpaceHitsNothing()    // (370, 460) y (195, 800) → []
@Test func slideFromAToBMovesThePress()   // began(1, A) → {A}; moved(1, B) → {B}, newlyPressed {B}; ended → {}
@Test func twoThumbs()                // began(1, derecha de la cruceta), began(2, A) → mask = right | a; ended(2) → right
@Test func cancelReleasesEverything() // dos dedos y cancelAll → pressed vacío, mask 0
@Test func menuTapsOnReleaseInside()  // began y ended en el menú → menuTapped; si termina en (195, 800) → no
@Test func menuIsNotAJoypadButton()   // dedo en el menú → mask == 0
@Test func mapsTheIPhone15()          // CanvasMapping(viewSize: 393×852): el punto de vista (316, 528) × 393/390
                                      // vuelve a (316, 528) con error < 0,001
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en "Pruebas de KairoKit".
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `KairoEmulation: geometría de los controles de GBA`. Expected: CI en verde.

---

### Task 8: Abrir un juego de GBA y verlo correr

**Files:**
- Create:
  - `App/Game/{GameOpener, GameSessionModel, GameView, GameHeader, GameScreenView, CanvasStage}.swift`
  - `App/Components/ArcadeButton.swift`
  - En `Assets.xcassets`, de plantilla y con el formato SVG de los íconos de M0:
    - `abrir-juego`: la carpeta de la fila "TUS JUEGOS" de `Ajustes.dc.html` (línea 139).
    - `volver`: la flecha de `Juego.dc.html` (línea 95), `M15 6l-6 6 6 6` con trazo de 2,4.
- Modify:
  - `App/RootView.swift` y `App/Screens/InicioView.swift`
  - `Config/Kairo-Info.plist`: `UTImportedTypeDeclarations` con `UTTypeIdentifier` = `app.kairo.juego.gba`, `UTTypeConformsTo` = `[public.data]`, `UTTypeDescription` = `Juego de Game Boy Advance` y `UTTypeTagSpecification` → `public.filename-extension` = `[gba]`.
  - `project.yml`:
    - El esquema `Kairo` suma `run: { config: Release }` (decisión 10).
    - `MARKETING_VERSION: 0.2.0`.
    - `KairoTests` y `KairoUITests` dependen del producto `KairoTestSupport`.
  - `.github/workflows/ci.yml`:
    - Paso "Esquema: Run en Release" después de la preparación:
      ```bash
      test "$(xmllint --xpath 'string(//LaunchAction/@buildConfiguration)' Kairo.xcodeproj/xcshareddata/xcschemes/Kairo.xcscheme)" = Release
      ```
    - "Compilar para iPhone" suma `-configuration Release`: CI compila lo mismo que corre el iPhone.
- Test: `AppTests/KairoTests/{GameOpenerTests, GameSessionModelTests}.swift`, `AppSetupTests.swift` (una prueba más) y `AppTests/KairoUITests/JugandoTests.swift`

**Interfaces:**
- Consumes: `EmulationRunner`, `DisplayLinkTicker`, `ManualTicker` (Tarea 6), `GameScreenRenderer` (Tarea 3), `CanvasMapping` (Tarea 7), `CoreLocator` y `TestROM`.
- Produces:
  - `enum GameOpenError: Error, Equatable { case notGBA, tooBig, unreadable }`, con `var message: String`:

    | Caso | Mensaje |
    |---|---|
    | `notGBA` | "Este archivo no es un juego de GBA." |
    | `tooBig` | "Este archivo es demasiado grande para ser un juego de GBA." |
    | `unreadable` | "Kairo no pudo leer este archivo." |

  - `enum GameOpener`, con `static let maxSize = 32 * 1024 * 1024` y `static func open(_ url: URL) -> Result<GameFile, GameOpenError>`:
    - Abre el archivo con `startAccessingSecurityScopedResource`.
    - Revisa el tamaño antes de leer.
    - Pide 192 bytes o más y el byte `0xB2` en `0x96` (§8.5).
  - `extension EmulationDirectories { static func kairo() -> EmulationDirectories }`: `Application Support/Kairo/Sistema` para las dos. Crea la carpeta si falta (`try?`); si no se puede, el núcleo igual corre, porque en M1 no guarda nada.
  - `@MainActor @Observable final class GameSessionModel: Identifiable` (la identidad es el objeto):
    - `enum Phase: Equatable { case loading, playing, paused, failed(String) }`
    - `init(game: GameFile, ticker: any FrameTicker = DisplayLinkTicker(), playsSound: Bool = true)`: crea el runner con `CoreLocator.bundledCoreURL(for: .mgba)` y `EmulationDirectories.kairo()`.
    - `let game: GameFile`, `let runner: EmulationRunner`, `private(set) var phase: Phase` y `var displayName: String` (el nombre del archivo sin extensión)
    - `func start() async`: deja `.playing` o `.failed(mensaje)`. Mensajes de `EmulationError`:
      - `.gameRejected`: "Kairo no pudo abrir este juego. Puede que el archivo esté dañado."
      - `.coreUnavailable`: "No se pudo cargar el motor de GBA. Vuelve a instalar Kairo desde Xcode."
      - `.anotherGameRunning`: "Ya hay un juego abierto."
    - `func exit() async`
    - Mientras juega, `UIApplication.shared.isIdleTimerDisabled = true`.
  - `struct GameView: View { init(model: GameSessionModel, onClose: @escaping () -> Void) }`: corre `model.start()` al aparecer.
  - `InicioView(onOpenGame: @escaping () -> Void)`
  - `struct ArcadeButton: View { init(_ title: String, icon: String, action: @escaping () -> Void) }` (`.arcade` del lienzo):
    - 56 de alto, radio 18, fondo `a`, texto `bg` en `KairoFont.text(18, .extraBold)` e ícono de 18.
    - Sombra sólida de 5 pt en `ad`; apretado, baja 4 pt y la sombra queda en 1.
  - `struct CanvasStage<Content: View>: View`: pone el contenido en un espacio de 390 × 844, escalado con `CanvasMapping` desde arriba.

**Pantalla:**
- **RootView:**
  - Tiene `@State var session: GameSessionModel?`, un `.fileImporter` con `UTType(filenameExtension: "gba", conformingTo: .data)` (o `.data` si da `nil`) y un `.fullScreenCover(item: $session)` con `GameView(model:onClose:)`. El modelo se crea una sola vez, al elegir el juego; `onClose` deja `session` en `nil`.
  - Los errores de `GameOpener` salen en un aviso del sistema con el título "No se pudo abrir" y el botón "Entendido".
  - Solo en Debug: si existe la variable de entorno `KAIRO_JUEGO_DE_PRUEBA` (una ROM en base64), abre ese juego al aparecer, como `Prueba.gba`.
- **Inicio:** la tarjeta vacía dice "Todavía no hay juegos" / "Abre un juego de GBA desde la app Archivos para jugarlo. Pronto vas a poder guardarlos en tu colección.". Debajo va `ArcadeButton("Abrir un juego de GBA", icon: "abrir-juego")`.
- **GameView** (`Jugando.dc.html`), con fondo `bg` hasta los bordes y `.defersSystemGestures(on: .all)`:
  - Encabezado (20, 54, alto 32):
    - Punto de 8 × 8 en `b` con brillo de 10.
    - "KAIRO" en `KairoFont.pixel(16, .bold)`, espaciado 3, color `t`, con copias corridas −1,5 en `b` y +1,5 en `a`.
    - La etiqueta "GBA": alto 22, relleno de 7 a los lados, radio 6, fondo `s`, texto `m` en `pixel(11)`.
  - Marco (12, 96, 366, 252) con radio 22 en `s`. Adentro, la pantalla (24, 108, 342, 228) con radio 8, negra, con `GameScreenView`.
  - `GameScreenView` es un `UIViewRepresentable` con un `MTKView` (`colorPixelFormat = .bgra8Unorm`, 60 cuadros por segundo). Su identificador de accesibilidad es `pantalla.juego` y su etiqueta, "Pantalla del juego".
  - Título invisible para VoiceOver, con rasgo de encabezado: "Jugando <displayName>", identificador `titulo.jugando`.
  - Si la fase es `.failed(mensaje)`: una tarjeta `s` en el lugar de los controles, con "No se pudo abrir el juego", el mensaje y `ArcadeButton("Volver", icon: "volver")`, que llama a `model.exit()` y a `onClose`.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// GameOpenerTests.swift (archivos temporales)
@Test func opensAGBAFile()      // "Mi juego.gba" con TestROM.gba() → .success; name "Mi juego.gba", 512 bytes
@Test func rejectsNonGBA()      // 512 ceros → .notGBA; 0 bytes → .notGBA
@Test func rejectsHuge()        // archivo de 32 MiB + 1 (truncate, sin escribir datos) → .tooBig
@Test func unreadable()         // una ruta que no existe → .unreadable
// AppSetupTests.swift
@Test func declaresTheGBAType() { #expect(UTType(filenameExtension: "gba")?.identifier == "app.kairo.juego.gba") }
// GameSessionModelTests.swift: @Suite(.serialized), porque cada prueba abre el núcleo
@MainActor @Test func startsAndShowsTheGame() async // ManualTicker, playsSound: false → .playing;
                                                    // fire 10, sync → el centro del buzón es rojo; exit
@MainActor @Test func brokenGameFails() async       // 512 ceros → .failed("Kairo no pudo abrir este juego. Puede que el archivo esté dañado.")
```

```swift
// JugandoTests.swift
func testPlaysTheTestROM() {
    // launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString(); launch
    // existe otherElements["pantalla.juego"] (10 s) y titulo.jugando dice "Jugando Prueba"
    // hasta 5 s: el píxel del centro de pantalla.juego.screenshot() tiene R > 180, G < 90, B < 90
    // captura "06-jugando"
}
func testInicioOffersToOpenAGame()  // sin variable: existe el botón "Abrir un juego de GBA"
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en esas pruebas y en el paso "Esquema: Run en Release".
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `App: abrir un juego de GBA y verlo correr`. Expected: CI en verde, con "Compilar para iPhone" en Release.

---

### Task 9: Los controles de GBA en pantalla

**Files:**
- Create: `App/Game/GBAControlsView.swift`, `App/Game/ControlsTouchSurface.swift` y `App/Components/KairoGlyph.swift` (la K de `KairoLogo`, sin la tarjeta; `KairoLogo` pasa a usarla)
- Modify: `App/Game/GameSessionModel.swift` y `App/Game/GameView.swift`
- Move: el ayudante `opaquePixels` de `PixelArtTests.swift` a `AppTests/KairoTests/Support/PixelCounting.swift` (interno)
- Test: `AppTests/KairoTests/{GBAControlsDrawingTests, GameSessionModelTests}.swift` y `AppTests/KairoUITests/JugandoTests.swift`

**Interfaces:**
- Consumes: `GBAControlLayout`, `TouchTracker`, `TouchEvent`, `ControlTarget` y `CanvasMapping` (Tarea 7).
- Produces:
  - `struct GBAControlsView: View { init(pressed: Set<ControlTarget>, onMenu: @escaping () -> Void) }`: el dibujo, más la accesibilidad.
  - `struct ControlsTouchSurface: UIViewRepresentable { init(onChange: @escaping (TouchTracker, TouchEvent) -> Void) }`:
    - Un `UIView` transparente que cubre toda la pantalla, con `isMultipleTouchEnabled`.
    - Pasa cada toque a puntos del lienzo con `CanvasMapping` y lo da a su `TouchTracker`.
    - En `touchesCancelled`, llama a `cancelAll()`.
  - `GameSessionModel` suma:
    - `private(set) var pressed: Set<ControlTarget>`
    - `func touchesChanged(_ tracker: TouchTracker, _ event: TouchEvent)`: pone `runner.joypad.set(mask:)` al instante, actualiza `pressed` y hace vibrar si `newlyPressed` no está vacío.
    - La vibración es `UIImpactFeedbackGenerator(style: .light)`, preparado al empezar, con intensidad 0,7.

**Dibujo** (`Jugando.dc.html`; las "sombras" son copias sólidas corridas hacia abajo, sin desenfoque):

| Control | Normal | Apretado |
|---|---|---|
| L y R | 128 × 46, fondo `s`, "L"/"R" en `KairoFont.title(18)` color `t`, sombra 4 en `sd`. Radios: L 24/12/12/24, R 12/24/24/12 | bajan 3, sombra 1, fondo `ln` |
| Cruceta | brazos (relativos a 26, 470): arriba (52, 0, 52, 56) con radios 12/12/4/4, abajo (52, 100, 52, 56), izquierda (0, 52, 56, 52), derecha (100, 52, 56, 52); fondo `s`, triángulo de 14 en `m`, sombra 4 en `sd`. Centro (52, 52, 52, 52) en `s` con un círculo de 20 en `sd` | el brazo: fondo `b`, triángulo `bg`, baja 3, sombra 1 |
| A y B | círculos de 80; A en `a` con sombra 6 en `ad`, B en `b` con sombra 6 en `bd`; letra en `title(28)` color `bg` | bajan 5, sombra 1 |
| Select y Start | píldora de 58 × 20, radio 10, en `s`, con sombra 3 en `sd`, centrada en su zona de 72 × 44 | baja 2, sombra 1 |
| Menú | círculo de 52 en `s`, borde de 2 en `a`, sombra 4 en `sd`, `KairoGlyph(size: 24)` | baja 3, sombra 1 |

- Rótulos en (x, 724), de 72 de ancho, `pixel(11)` color `m`: "SELECT" en x 76, "MENÚ" en x 159 y "START" en x 242.
- Rejilla de parlante decorativa en (298, 760, 64, 36): puntos de radio 2,5 en `s`, cada 9 pt.
- **Accesibilidad:** las etiquetas del lienzo ("Botón L", "Botón R", "Arriba", "Abajo", "Izquierda", "Derecha", "Botón A", "Botón B", "Select", "Start", "Abrir el menú de pausa"), con rasgo de botón. Su acción aprieta el botón 0,1 s, y la del menú llama a `onMenu`. La capa de toques queda fuera del árbol de accesibilidad.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// GBAControlsDrawingTests.swift
@MainActor @Test func pressedPadTurnsColorB() throws {
    let b = SkinCatalog.shared.defaultSkin[.b]
    let idle = try opaquePixels(of: b, in: GBAControlsView(pressed: [], onMenu: {}).frame(width: 390, height: 844), width: 390, scale: 1)
    let up = try opaquePixels(of: b, in: GBAControlsView(pressed: [.button(.up)], onMenu: {}).frame(width: 390, height: 844), width: 390, scale: 1)
    #expect((2_600...3_000).contains(up - idle), "el brazo de arriba sumó \(up - idle) píxeles B")
}
// GameSessionModelTests.swift
@MainActor @Test func pressingAPaintsGreen() async  // touchesChanged con A apretado → joypad.mask == a.bit;
                                                    // fire 10, sync → centro verde (G > 240); soltar, fire 10 → rojo
```

```swift
// JugandoTests.swift
func testControlsHaveTheirSpanishNames()
// con la ROM de prueba: cada etiqueta existe como botón y mide 44 × 44 o más
// (la captura "06-jugando" de la Tarea 8 ya muestra los controles)
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en esas pruebas.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `App: controles de GBA en pantalla`. Expected: CI en verde.

---

### Task 10: Sonido, pausa y segundo plano

**Files:**
- Create: `Sources/KairoEmulation/Audio/AudioOutput.swift` (en KairoKit) y `App/Game/PauseOverlay.swift`
- Create, en `Assets.xcassets`, de plantilla (`Menu.dc.html`):
  - `jugar`: el triángulo de la línea 209, `M7 4v16l13-8z`, relleno.
  - `salir`: el botón de apagar de la línea 202, `M12 3v9M6.3 6.3a8 8 0 1 0 11.4 0`, con trazo de 2,4.
- Modify: `App/Game/GameSessionModel.swift` y `App/Game/GameView.swift`
- Test: `AppTests/KairoTests/{AudioOutputTests, GameSessionModelTests}.swift` y `AppTests/KairoUITests/PausaTests.swift`

**Interfaces:**
- Consumes: `AudioResampler` (Tarea 4) y `EmulationRunner.pause/resume/stop` (Tarea 6).
- Produces:
  - `public final class AudioOutput`:
    - `init(resampler: AudioResampler)`
    - `func start() throws`: conecta un `AVAudioSourceNode` estéreo `Float32` a la salida, pone `resampler.setOutputRate` con la frecuencia de la salida y arranca. Si ya corre, no hace nada.
    - `func pause()` y `func stop()`
    - `private(set) var restartCount: Int`
    - Al recibir `.AVAudioEngineConfigurationChange` (de cualquier motor), vuelve a conectar con la frecuencia nueva y arranca. Así sigue sonando al conectar audífonos o Bluetooth.
  - `GameSessionModel` suma:
    - `private var audioOutput: AudioOutput?`: con `playsSound`, `start()` prepara `AVAudioSession` (`.ambient`, activa) y crea `AudioOutput(resampler: runner.resampler)`. Si `AudioOutput.start()` falla, el juego sigue sin sonido y se anota en el registro del sistema (en CI puede no haber salida de audio).
    - `func pause()`: `runner.pause()`, `audioOutput?.pause()`, suelta todos los botones (`joypad` en 0 y `pressed` vacío), `.paused` y vuelve a permitir el bloqueo de pantalla.
    - `func resume()`: lo contrario.
    - `exit()` hace `stop()` de `audioOutput` y del runner.
    - Escucha `AVAudioSession.interruptionNotification`, con o sin sonido: con `.began`, pausa. Al terminar no sigue solo.
    - `touchesChanged` con `event.menuTapped` llama a `pause()`.
  - `GameView`: con `scenePhase` distinto de `.active`, pausa. El `onMenu` de `GBAControlsView` también pausa.
  - `struct PauseOverlay: View { init(subtitle: String, onResume: @escaping () -> Void, onExit: @escaping () -> Void) }` (`Menu.dc.html`):
    - Fondo `bg` al 62 %.
    - "PAUSA" centrado en y 150, en `pixel(30, .bold)`, espaciado 6, color `t`, con copias −2 en `b` y +2 en `a`. Parpadea 3 veces (1 s cada una, desde 0,5 s).
    - Hoja de abajo con radio 32 arriba, en `s`, y la manija de 40 × 5 en `lo`. Adentro:
      - "Pausa" en `title(26)` y el subtítulo "<displayName> · Game Boy Advance" en `text(14, .semibold)` color `m`.
      - "Salir del juego": 48 de alto, radio 16, borde de 1,5 en `a`, texto `ai` en `text(15, .extraBold)`, con el ícono `salir` de 18.
      - Barra de abajo (relleno 12/20/34, línea superior `t` al 8 %) con `ArcadeButton("Volver al juego", icon: "jugar")`.
    - Entra deslizándose desde abajo. Con "Reducir movimiento" aparece sin moverse y "PAUSA" no parpadea.

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// AudioOutputTests.swift
@Test func restartsAfterConfigurationChange() async
// output = AudioOutput(resampler:); try? output.start(); publicar .AVAudioEngineConfigurationChange (object nil)
// → restartCount == 1 en menos de 2 s, sin cerrarse aunque no haya salida de audio
// GameSessionModelTests.swift
@MainActor @Test func pauseAndResume() async       // pause → .paused, fire 30 sin cuadros nuevos,
                                                   // isIdleTimerDisabled == false; resume → .playing, cuadros nuevos, true
@MainActor @Test func interruptionPausesTheGame() async   // publicar interruptionNotification con .began → .paused
```

```swift
// PausaTests.swift (con la ROM de prueba)
func testMenuOpensPauseAndBackResumes()  // "Abrir el menú de pausa" → existen "Pausa", "Volver al juego" y
                                         // "Salir del juego"; captura "07-pausa"; "Volver al juego" → ya no está "Pausa"
func testExitReturnsToInicio()           // menú → "Salir del juego" → existe titulo.inicio
func testGoingToBackgroundShowsPause()   // XCUIDevice.shared.press(.home); app.activate() → existe "Volver al juego"
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en esas pruebas.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `App: sonido, pausa y segundo plano`. Expected: CI en verde.

---

### Task 11: "Mostrar FPS" y registro de rendimiento

**Files:**
- Create: `Sources/KairoEmulation/Timing/PerformanceLog.swift` (KairoKit) y `App/Components/KairoSwitch.swift`
- Create, en `Assets.xcassets`, de plantilla:
  - `ajustes-fps`: el ícono de "Mostrar FPS" de `Ajustes.dc.html`, `M3.5 17a9 9 0 1 1 17 0` y `M12 13l4-4`.
  - `ajustes-registro`: compartir, con el mismo trazo: `M12 3v12`, `M7 8l5-5 5 5` y `M5 13v6a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-6`.
- Modify: `App/Screens/AjustesView.swift`, `App/Game/GameHeader.swift` y `App/Game/GameSessionModel.swift`
- Test: `Tests/KairoEmulationTests/PerformanceLogTests.swift` y `AppTests/KairoUITests/RendimientoTests.swift`

**Interfaces:**
- Consumes: `SessionPerformance` y `PerformanceMeter.latest` (Tarea 5), y `EmulationRunner.stop()` y `coreDescription` (Tarea 6).
- Produces:
  - `public struct PerformanceLogEntry: Sendable { date: Date; appVersion: String; device: String; system: String; core: String; gameName: String; performance: SessionPerformance }`
    - `device` es el identificador del modelo, de `utsname.machine` (en el simulador, `SIMULATOR_MODEL_IDENTIFIER`).
    - `core` es `runner.coreDescription`.
  - `public struct PerformanceLog: Sendable`:
    - `static let maxSessions = 10`
    - `init(fileURL: URL, timeZone: TimeZone = .current)`
    - `func append(_ entry: PerformanceLogEntry) throws`: guarda las últimas 10 sesiones.
    - `var hasEntries: Bool`
    - `static func standard() -> PerformanceLog`: `Application Support/Kairo/Registro/rendimiento.txt`.
  - El formato de cada sesión, separada de la anterior por una línea en blanco:
    ```
    === 2026-12-03 21:42 · Prueba.gba
    Kairo 0.2.0 · iPhone15,4 · iOS 26.1 · mGBA 0.11-dev 7a12d6d
    Duración 10:02 · promedio 59,9 FPS · peor segundo 57 FPS · cuadros perdidos 3 · cortes de sonido 0
    00:10 · 60 FPS · perdidos 0 · cortes 0
    ```
  - `enum SettingsKey { static let showFPS = "kairo.mostrarFPS" }`: `Bool`, apagado por defecto, con `@AppStorage`.
  - `struct KairoSwitch: View { init(_ title: String, isOn: Binding<Bool>) }` (`.switch` del lienzo):
    - 52 × 32, radio 16, borde de 2 en `lo`, fondo `bg`, perilla de 22 en `t` en (3, 3).
    - Prendido: fondo y borde `b`, perilla `bg` corrida 20, en 0,22 s (sin animación con "Reducir movimiento").
    - Zona táctil de 68 × 48.
    - `.accessibilityRepresentation { Toggle(title, isOn:) }`, así VoiceOver y las pruebas lo ven como interruptor.
  - `GameSessionModel`:
    - `var fpsText: String?`: "60 FPS" desde `runner.meter.latest`, o `nil` si el ajuste está apagado.
    - `exit()` agrega la sesión a `PerformanceLog.standard()`. Si la app se cierra a la fuerza, esa sesión no queda; guardar al ir a segundo plano llega con M4.

**Pantalla:**
- **Ajustes:** un grupo nuevo "PANTALLA", antes de "ACERCA DE KAIRO", con una fila:
  - El ícono `ajustes-fps`, "Mostrar FPS", la ayuda "Cuántas imágenes por segundo dibuja el juego. 60 es perfecto." y un `KairoSwitch`.
  - `SettingsRow` acepta un control a la derecha.
- **Acerca de Kairo:** antes del aviso, la fila `ajustes-registro` "Registro de rendimiento", con el detalle "Cuadros por segundo y cortes de sonido de tus últimas partidas.":
  - Con registro, a la derecha va un `ShareLink` "Compartir" en `b`, con la etiqueta de VoiceOver "Compartir el registro de rendimiento".
  - Sin registro, a la derecha dice "Sin partidas todavía", en `m`.
- **Encabezado del juego:** con el ajuste prendido, después de "GBA" va otra etiqueta igual pero con el texto en `b`. Dice `fpsText` y se actualiza cada segundo (`TimelineView`). Su identificador es `juego.fps` y su etiqueta de VoiceOver, "60 cuadros por segundo".

- [ ] **Step 1: Escribir las pruebas que fallan**

```swift
// PerformanceLogTests.swift (zona horaria UTC)
@Test func formatsASession()        // fecha 2026-12-03T21:42:00Z, 602 s, promedio 59,94, peor 57, 3 perdidos, 0 cortes,
                                    // un intervalo (10 s, 60, 0, 0) → exactamente las 4 líneas del formato de arriba
@Test func keepsTheLastTenSessions() // 12 sesiones → el archivo tiene 10 líneas "=== " y la primera es la sesión 3
```

```swift
// RendimientoTests.swift
func testShowFPSWhilePlaying()      // launchArguments ["-kairo.mostrarFPS", "YES"] y la ROM de prueba →
                                    // staticTexts["juego.fps"] existe (5 s) y su texto calza con ^\d+ FPS$
func testAjustesHasShowFPS()        // Ajustes → existe switches["Mostrar FPS"]; tocarlo cambia su valor ("0" ↔ "1");
                                    // tocarlo otra vez lo deja como estaba (no depende del orden de las pruebas)
func testLogCanBeSharedAfterPlaying() // ROM de prueba → menú → "Salir del juego" → Ajustes →
                                      // existe buttons["Compartir el registro de rendimiento"]
```

- [ ] **Step 2: Commit y push.** Expected: CI en rojo en esas pruebas.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Commit y push.** Commit: `Ajustes: Mostrar FPS y registro de rendimiento`. Expected: CI en verde.

---

### Task 12: Prueba en el iPhone del dueño

Esta tarea necesita al dueño. Él instala en Xcode con instrucciones en el chat (no Remote Control, salvo que lo pida).

- [ ] **Step 1: Mandarle, en un solo mensaje y en español, los pasos numerados:**
  1. En la Terminal, en la carpeta `kairo`: `git fetch origin && git switch m1-primer-juego && git pull`, y después `Scripts/bootstrap.sh`. Sin argumentos, la firma de M0 se mantiene.
  2. Abrir `Kairo.xcodeproj`, elegir su iPhone arriba y apretar ▶ (Run).
  3. Dejar un juego `.gba` suyo en la app Archivos (iCloud Drive o En mi iPhone).
  4. En Kairo: Inicio › "Abrir un juego de GBA", elegirlo y jugar 10 minutos con sonido.
  5. Ajustes › prender "Mostrar FPS", jugar un rato más y mirar el número.
  6. Ajustes › Registro de rendimiento › Compartir, y mandarlo por el chat (o guardarlo en Archivos y subirlo).
  7. Mandar capturas de Jugando y de Pausa.
  8. Contar si el sonido se cortó, si los controles respondieron al instante y si la imagen se veía nítida.
  - Avisarle antes que en este hito la partida no se guarda al salir (decisión 2).
- [ ] **Step 2: Leer el registro.** Pasa si:
  - hay una sesión de 10 minutos o más;
  - todas las líneas de 10 segundos, menos la primera, tienen 59 FPS o más y 0 cortes;
  - el dueño confirma sonido sin cortes y controles sin retraso.

  Si no pasa, usa superpowers:systematic-debugging con el registro antes de cambiar nada.
- [ ] **Step 3: Comparar sus capturas** con `Jugando.dc.html` y `Menu.dc.html` (lo que esconde la decisión 9 no cuenta). Corrige las diferencias con prueba y arreglo, como cualquier tarea.

---

### Task 13: Cerrar el hito

- [ ] **Step 1:** Revisión de toda la rama según el método elegido: un revisor nuevo con el modelo más capaz disponible sin costo extra. Corrige lo que salga y empuja.
- [ ] **Step 2:** Marca el pull request como listo (`gh api -X POST repos/Xous3r/kairo/pulls/<n>/ccr/ready_for_review`) y actualiza su descripción en español: qué trae M1, cómo probarlo, el resultado del registro del iPhone y el pie de atribución.
- [ ] **Step 3:** Cuéntale al dueño el resultado, con el enlace al pull request, y pregúntale si se une. Con su sí, se une con commit de unión (`merge_method=merge`). Después se escribe el plan de M2 (NES y SNES).
