# Kairo: Jugando nuevo, horizontal y guardado rápido — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** En el iPhone del dueño, la pantalla de juego de GBA se ve como el lienzo versión 16 en vertical y en horizontal, con la imagen más grande, CARGAR y GUARDAR que funcionan, avance rápido y la Pausa nueva.

**Architecture:** KairoEmulation suma `retro_serialize`/`retro_unserialize` en la sesión y el runner, la velocidad del runner, una miniatura PNG del último cuadro, los dos diseños de controles (vertical y horizontal) con un `TouchTracker` que recibe su diseño, un lienzo de cualquier tamaño y la imagen que llena el marco con "bilineal nítido". KairoTheme suma los colores de la carcasa. La app dibuja la carcasa, el marco y los controles desde un `JugandoLayout` por orientación, gira solo con un juego abierto, guarda el estado rápido en Application Support y muestra la Pausa nueva.

**Tech Stack:** Swift 6, SwiftUI y UIKit (iOS 17+), Metal, ImageIO, Swift Testing y XCTest, XcodeGen, GitHub Actions `macos-26`.

**Spec:** `docs/superpowers/specs/2026-12-06-kairo-rediseno-jugando.md`, que completa `docs/superpowers/specs/2026-11-28-kairo-ios-design.md`. Medidas y colores: los tableros del lienzo `Jugando`, `JugandoHorizontal`, `Menu` y `MenuHorizontal` (versión 16).

## Cómo se verifica

- Rama `rediseno-jugando`, desde `m1-primer-juego` (abf0e85). PR en borrador hacia `m1-primer-juego`.
- No hay Swift en la nube de Claude: cada "correr" es un push y la lectura de CI (`gh api repos/Xous3r/kairo/actions/jobs/<job>/logs`). Una corrida verde tarda unos 17 minutos.
- Para no gastar corridas, las tareas van en tres tandas: **A** (Tareas 1–5, KairoKit), **B** (6–7) y **C** (8–9). En cada tanda: los commits de prueba de todas sus tareas, un push, CI en rojo por las razones esperadas; después los commits que las hacen pasar, un push, CI en verde. Se hace push recién cuando el paso de pruebas de la corrida anterior terminó y se leyó.
- Toda prueba que abre un núcleo vive en la suite serializada `OneCoreAtATime` (KairoKit) o en una suite `.serialized` (app).

## Global Constraints

- Solo el emulador: nada de juegos, ROMs, BIOS ni enlaces a ellos. Las ROMs de prueba las arma el código de prueba.
- Sin logos de Nintendo ni de Sony; el diseño es propio.
- El repositorio es público: ningún dato personal del dueño en archivos que se suben.
- Textos de la app en español neutro; los nombres de VoiceOver salen de los `aria-label` del lienzo.
- Cada commit termina con las dos líneas de atribución de la sesión. Sin nombres de modelos en commits, PR ni código.
- Nunca saltar ni apagar pruebas.

## Review Focus

1. Girar el iPhone con un dedo en la cruceta: se suelta todo y no queda un botón apretado. (Tarea 7, `rotatingReleasesEveryFinger`.)
2. Tocar CARGAR justo después de abrir un juego sin guardado, o dos veces seguidas: el aviso correcto y nada roto. (Tarea 8, `quickLoadWithoutSaveExplains`, `loadingTwiceUndoesToTheLatest`.)
3. Guardar en avance rápido y en pausa: el estado se escribe igual y el sonido no vuelve hasta 1x. (Tarea 2, `pauseAndResumeKeepFastForwardSilent`; Tarea 8, `quickSaveWhilePausedWorks`.)
4. Salir del juego en horizontal: Inicio queda en vertical. (Tarea 9, `testExitInLandscapeReturnsToPortrait`.)
5. Un estado que el núcleo no acepta (archivo dañado): aviso de error y el juego sigue. (Tarea 1, `rejectsDataThatIsNotAState`; Tarea 8, `damagedQuickSaveExplains`.)

---

## Tanda A (KairoKit)

### Tarea 1: guardar y cargar estados en el motor

**Files:**
- Modify: `Packages/KairoKit/Sources/KairoEmulation/LibretroCoreLibrary.swift`, `Session/CoreSession.swift`, `EmulationRunner.swift`
- Modify: `Packages/KairoKit/Sources/KairoTestSupport/TestROM.swift`
- Modify: `App/Game/GameSessionModel.swift` (mensajes de los errores nuevos)
- Test: `Packages/KairoKit/Tests/KairoEmulationTests/CoreSessionTests.swift`, `EmulationRunnerTests.swift`, `TestROMTests.swift`

**Interfaces:**
- Produces: `EmulationError.stateSaveFailed`, `.stateLoadFailed`; `CoreSession.saveState() throws(EmulationError) -> Data`, `CoreSession.loadState(_ data: Data) throws(EmulationError)`; `EmulationRunner.saveState() async throws(EmulationError) -> Data`, `EmulationRunner.loadState(_ data: Data) async throws(EmulationError)` (en el hilo de emulación; si el hilo terminó, el error de su dirección); `TestROM.gba(released:pressed:latching:)` con `latching: Bool = false`.

- [ ] **Prueba:** en `TestROMTests`, `latchingKeepsThePressedColor`: con `latching: true` la palabra en 0x0CC es `0xE59F_5030` (carga el color suelto en r5) y la de 0x0E0 es `0x059F_5018` (A apretado lo cambia y queda). En `CoreSessionTests`: `stateRoundTripRestoresTheScreen` (ROM con `latching: true`: 10 cuadros rojo → `saveState()` → A apretado 10 cuadros → verde → soltar 10 → sigue verde → `loadState` → 10 cuadros → rojo 0xF800) y `rejectsDataThatIsNotAState` (`loadState(Data(count: 100))` lanza `.stateLoadFailed`, después 10 cuadros siguen rojos). En `EmulationRunnerTests`: `runnerSavesAndLoadsOnItsThread` (lo mismo con `ManualTicker`, comparando `centerPixel` con rojo y verde) y `stateCallsAfterStopFail` (después de `stop()`, `saveState()` lanza `.stateSaveFailed` y `loadState` lanza `.stateLoadFailed`).
- [ ] **Código:** la ROM con traba usa r5 como color: después de DISPCNT, `ldr r5, [pc, #0x30]` (color suelto, 0x104); en el bucle, `ldreq r5, [pc, #0x18]` (color apretado, 0x100) en lugar del par `ldreq/ldrne r1`; llena con `str r5, [r0], #4` (`0xE480_5004`) y vuelve con `b` a 0x0D0 (`0xEAFF_FFF4`). Mismo largo: DISPCNT sigue en 0x0FC. La biblioteca resuelve `retro_serialize_size` (`@convention(c) () -> Int`), `retro_serialize` (`(UnsafeMutableRawPointer?, Int) -> Bool`) y `retro_unserialize` (`(UnsafeRawPointer?, Int) -> Bool`). `GameSessionModel.message(for:)` da "No se pudo hacer el guardado rápido." y "No se pudo cargar el guardado rápido.".

### Tarea 2: avance rápido y miniatura del cuadro

**Files:**
- Modify: `EmulationRunner.swift`, `Audio/AudioResampler.swift`, `Video/FrameMailbox.swift`
- Test: `EmulationRunnerTests.swift`, `AudioResamplerTests.swift`, `FrameMailboxTests.swift`

**Interfaces:**
- Produces: `EmulationRunner.maxSpeed = 8`; `EmulationRunner.setSpeed(_ multiplier: Int)` (se encola; queda entre 1 y 8); `AudioResampler.isPaused: Bool`; `FrameMailbox.latestFramePNG() -> Data?` (`nil` sin cuadros).

- [ ] **Prueba:** `fastForwardRunsSeveralFramesPerTick` (1 refresco → `setSpeed(4)` → 10 refrescos → la secuencia sube 40), `speedStaysBetweenOneAndEight` (`setSpeed(16)`: un refresco corre 8; `setSpeed(0)`: corre 1), `pauseAndResumeKeepFastForwardSilent` (`setSpeed(2)` → `isPaused`; `pause()`/`resume()` → sigue `isPaused`; `setSpeed(1)` → no), en `AudioResamplerTests` `reportsPause` (`setPaused(true)` → `isPaused`), en `FrameMailboxTests` `pngOfTheLatestFrame` (un cuadro RGB565 rojo de 240 × 160 → PNG de 240 × 160 cuyo centro es (255, 0, 0)) y `noPNGBeforeTheFirstFrame`.
- [ ] **Código:** el refresco corre `frames × speed` cuadros y así los anota en `meter`. El sonido queda en pausa con `paused || speed > 1` (un solo lugar que lo decide, usado por `pause`, `resume` y `setSpeed`). El PNG se arma con ImageIO desde el BGRA8 del buzón (`noneSkipFirst | byteOrder32Little`).

### Tarea 3: colores de la carcasa

**Files:**
- Modify: `Packages/KairoKit/Sources/KairoTheme/SkinToken.swift`, `Skin.swift`, `RGBColor.swift`, `Resources/skins.json`
- Test: `Packages/KairoKit/Tests/KairoThemeTests/SkinCatalogTests.swift`, `RGBColorTests.swift`

**Interfaces:**
- Produces: `SkinToken.sh` (carcasa) y `.shd` (fondo de la carcasa); `RGBColor.mixed(with: RGBColor, weight: Double) -> RGBColor` (como `color-mix(in srgb, self weight, other)`, redondeado); `RGBColor.white`, `RGBColor.black`.

- [ ] **Prueba:** `shellColorsMatchTheCanvas` con los ocho pares (arcade #2A44E0/#080D45, atardecer #6A2BA6/#1F0A35, selva #12804F/#04261A, glaciar #2A7FD4/#06264A, volcan #B8281F/#3D0907, neon #5F28BD/#18083A, oceano #128287/#03292B, grafito #4C505B/#141519) y `mixesLikeTheCanvas` (#252A34 al 80 % con blanco = (81, 85, 93); al 76 % = (89, 93, 101)).
- [ ] **Código:** los dos colores en cada skin de `skins.json`, y "16 colores" en los comentarios.

### Tarea 4: dos lienzos y controles por orientación

**Files:**
- Modify: `Packages/KairoKit/Sources/KairoEmulation/Input/CanvasMapping.swift`, `GBAControlLayout.swift`, `TouchTracker.swift`
- Modify (para que la app siga compilando y dibuje donde se toca): `App/Game/CanvasStage.swift`, `App/Game/ControlsTouchSurface.swift`, `App/Game/GBAControlsView.swift`, `AppTests/KairoTests/GBAControlsDrawingTests.swift`, `AppTests/KairoTests/GameSessionModelTests.swift`
- Test: `Packages/KairoKit/Tests/KairoEmulationTests/TouchControlsTests.swift`

**Interfaces:**
- Produces: `CanvasMapping(viewSize:canvasSize:)` con `canvasSize` por defecto `CanvasMapping.portrait` (390 × 844), `CanvasMapping.landscape` (844 × 390), `scale` = el menor de los dos cocientes, `origin` (centrado a lo ancho, arriba). `GBAControlLayout` pasa a `struct` (`Sendable`, `Equatable`) con `canvasSize`, `l`, `r`, `select`, `start`, `dpad`, `a`, `b`, `menu: CGRect`, `dpadCenter`, `dpadZone`, `targets(at:)`, `isOnDpad(_:)`, `dpadTargets(at:)`, y `static let vertical`, `static let horizontal` con los valores de la tabla del spec (§4.4). `TouchTracker(layout: GBAControlLayout = .vertical)` con `layout` público.

- [ ] **Prueba:** reescribir `TouchControlsTests` sobre los dos diseños: `centersHitTheirControl(layout:)` (vertical: L (72, 460), R (318, 460), Select (166, 460), Start (224, 460), A (318, 574), B (238, 642), MENÚ (195, 750); horizontal: L (112, 36), R (732, 36), Select (690, 318), Start (752, 318), A (750, 150), B (688, 216), MENÚ (124, 318)); `dpadEightDirections(layout:)` a 50 puntos del centro; `dpadDeadZone`; `dpadToleratesThumbDrift` (vertical (192, 608) y horizontal (210, 182) → derecha); `thumbDriftingTowardBStaysOnTheDpad` (de (150, 608) a (196, 640)); `emptySpaceHitsNothing` (vertical (370, 520) y (195, 810); horizontal (420, 200) y (800, 380)); `controlsFitInTheirCanvas`; los de deslizar, dos dedos, cancelar y el menú con los puntos verticales; `horizontalTrackerUsesItsLayout`; `mapsTheIPhone15` sin cambios y `mapsTheIPhone15InLandscape` (vista 852 × 393, lienzo horizontal: el punto de vista de (750, 150) vuelve a (750, 150) con error < 0,001 y `origin.x` ≈ 0,754).
- [ ] **Código:** la app usa `GBAControlLayout.vertical` donde usaba el `enum`, y `CanvasStage(canvasSize:)` escala con `mapping.scale` y corre el contenido `mapping.origin.x`.

### Tarea 5: la imagen llena la pantalla

**Files:**
- Modify: `Packages/KairoKit/Sources/KairoEmulation/Video/ScreenLayout.swift`, `Video/GameScreenRenderer.swift`
- Test: `ScreenLayoutTests.swift`, `GameScreenRendererTests.swift`

**Interfaces:**
- Produces: `ScreenLayout.aspectFit(aspectRatio: Double, in container: CGSize) -> CGRect` (en píxeles enteros, centrado). El renderer dibuja ahí con muestreo lineal y el corrimiento "bilineal nítido" en el fragmento (recibe el tamaño de la textura y el del rectángulo).

- [ ] **Prueba:** `aspectFitFillsAThreeByTwoScreen` (1,5 en 1143 × 762 → (0, 0, 1143, 762)), `aspectFitCentersFourByThree` (4/3 en 1143 × 762 → (63, 0, 1016, 762)); en el renderer, con una textura destino de 1143 × 762: `fillsTheScreen` (las cuatro esquinas y el centro rojos) y `scaledPixelsStaySharp` (columnas alternas rojo/azul de 240 × 160: el píxel del centro de cada columna del juego es rojo o azul puro, ±3). Se quita `drawsTheFrameWithExactPixels`, que probaba el modo anterior; `ScreenLayout.exactPixels` y sus pruebas quedan para M5.
- [ ] **Código:** el shader corre la coordenada de cada píxel con `f = (d − clamp(d, −r, r)) × escala + 0,5`, con `d` la distancia al centro del texel y `r = 0,5 − 0,5 / escala`, y muestrea con filtro lineal.

---

## Tanda B (app: Jugando nuevo y horizontal)

### Tarea 6: Jugando nuevo en vertical

**Files:**
- Create: `App/Game/JugandoLayout.swift` (lo que se ve, por orientación), `App/Game/ShellView.swift` (fondo `shd`, circuito, tinte `sh` del 82 % al 60 %, rejilla y brillo), `App/Game/ShellGuts.swift` (el circuito de cada tablero, con las coordenadas de su SVG), `App/Game/BezelView.swift` (marco negro, encabezado y vidrio de la pantalla), `App/Game/GameButtons.swift` (`SpeedButton`, `QuickButton`)
- Modify: `App/Game/GBAControlsView.swift` (dibujo nuevo), `App/Game/GameHeader.swift`, `App/Game/GameView.swift`
- Test: `AppTests/KairoTests/GBAControlsDrawingTests.swift`, `AppTests/KairoTests/Support/PixelCounting.swift`

**Interfaces:**
- Consumes: `GBAControlLayout.vertical`, `SkinToken.sh/.shd`, `RGBColor.mixed`.
- Produces: `JugandoLayout` con `controls`, `canvasSize`, `bezel`, `bezelCorners`, `screen`, `header`/`wordmark`, `quickLoad`, `quickSave`, `speed`, `toastCenter`, `grill`, `wells`, `captions`, `faceFontSize`, `guts`, y `static let vertical`; `GBAControlsView(layout: JugandoLayout, pressed:onMenu:onPress:)`; `ShellView(guts: ShellGuts, grill: CGRect?)`.

- [ ] **Prueba:** `everyControlLightsUpWhereItIsTouched` con argumentos (cada `ControlTarget` del diseño vertical): entre el dibujo suelto y el apretado, el centro de los píxeles que cambian más de 24 en algún canal cae en ese control (`layout.controls.targets(at:) == [target]`). Helper nuevo `centerOfChangedPixels(from:to:width:height:scale:threshold:)`. Se quita `pressedPadTurnsColorB` (el brazo apretado ahora es B al 88 % sobre el degradado).
- [ ] **Código:** medidas, degradados y sombras de `Jugando.dc.html`: hoyos (`.well`), L/R (`.sh`), Select/Start (`.mini`), cruceta (cruz con degradado `g1–g3`, sombra sólida de 4, centro y triángulos; brazos apretados en B al 88 % con brillo), A/B (degradado radial "circle at 34 % 28 %", sombra sólida de 5), MENÚ (píldora con borde A y la K), leyendas. El encabezado nuevo: luz, KAIRO, etiqueta GBA con fondo #1A1C25, FPS y `SpeedButton` a la derecha. CARGAR y GUARDAR se dibujan en su lugar (su acción llega en la Tarea 8).

### Tarea 7: horizontal y giro

**Files:**
- Create: `App/Game/OrientationLock.swift` (máscara que lee el delegado; `allowRotation(_:)`)
- Modify: `App/KairoApp.swift` (`@UIApplicationDelegateAdaptor`), `Config/Kairo-Info.plist` (más `LandscapeLeft` y `LandscapeRight`), `App/Game/JugandoLayout.swift` (`static let horizontal`, `static func forSize(_:)`), `App/Game/ShellGuts.swift`, `App/Game/GameView.swift`, `App/Game/ControlsTouchSurface.swift`
- Test: `AppTests/KairoTests/GBAControlsDrawingTests.swift`, `AppTests/KairoTests/TouchSurfaceTests.swift` (nuevo), `AppTests/KairoUITests/JugandoTests.swift`

**Interfaces:**
- Produces: `OrientationLock.mask`, `OrientationLock.allowRotation(_ allowed: Bool)`; `ControlsTouchSurface(layout: GBAControlLayout, onChange:)`; `TouchSurfaceView.layout` (al cambiar, suelta todo y avisa).

- [ ] **Prueba:** `everyControlLightsUpWhereItIsTouched` también con el diseño horizontal; `rotatingReleasesEveryFinger` (un `TouchSurfaceView` con un dedo en A: al cambiar `layout` llega un `TouchTracker` sin nada apretado); en la interfaz `testRotatesToLandscape` (girar a horizontal → el título dice "Jugando Prueba, en horizontal", los once controles existen y miden 44 o más, captura `08-jugando-horizontal`; volver a vertical → "Jugando Prueba").
- [ ] **Código:** `JugandoLayout.forSize` elige horizontal si el ancho pasa al alto. GameView permite girar al aparecer y vuelve a vertical al cerrar (antes de quitar la pantalla) y al desaparecer. En horizontal el nombre (luz, KAIRO, GBA) va abajo a la izquierda, CARGAR, velocidad y GUARDAR en la fila de abajo del marco, y la etiqueta de FPS en la esquina de la pantalla. Se esconde el indicador de inicio mientras se juega.

---

## Tanda C (app: guardado rápido y Pausa)

### Tarea 8: GUARDAR, CARGAR, Deshacer y velocidad

**Files:**
- Create: `App/Game/QuickSaveStore.swift`, `App/Game/GameToastView.swift`
- Modify: `App/Game/GameSessionModel.swift`, `App/Game/GameView.swift`, `App/RootView.swift` (la ROM de prueba usa una carpeta de estados temporal)
- Test: `AppTests/KairoTests/GameSessionModelTests.swift`, `AppTests/KairoTests/QuickSaveStoreTests.swift` (nuevo), `AppTests/KairoUITests/JugandoTests.swift`

**Interfaces:**
- Consumes: `EmulationRunner.saveState/loadState/setSpeed`, `FrameMailbox.latestFramePNG()`.
- Produces: `QuickSaveStore(directory:)`, `QuickSaveStore.forGame(named:in:)` (`<raíz>/GBA/<nombre sin extensión>`), `save(state:thumbnail:core:date:) throws`, `loadState() throws -> Data?`, `info() -> QuickSaveInfo?` (`date`, `thumbnail: UIImage?`); `GameSessionModel(game:ticker:playsSound:statesRoot:)`; en el modelo `toast: GameToast?` (`id`, `message`, `isInfo`, `offersUndo`), `dismissToast(_ id:)`, `quickSaveInfo`, `speed`, `@discardableResult quickSave() async -> Bool`, `quickLoad() async`, `undoQuickLoad() async`, `cycleSpeed()` (1 → 2 → 4 → 1; desde 8 vuelve a 1), `setSpeed(_:)`.

- [ ] **Prueba:** `quickLoadWithoutSaveExplains` ("Sin guardado rápido: toca GUARDAR", `isInfo`); `quickSaveThenLoadGoesBack` (ROM con traba: rojo → `quickSave` → "Guardado rápido listo" → A → verde → `quickLoad` → "Volviste al guardado rápido" con `offersUndo` → rojo → `undoQuickLoad` → "Listo: sigues donde estabas" → verde); `loadingTwiceUndoesToTheLatest`; `quickSaveSurvivesReopening` (otro modelo con la misma raíz ve `quickSaveInfo` y carga); `quickSaveWhilePausedWorks`; `damagedQuickSaveExplains` (`rapido.state` con 100 ceros → "No se pudo cargar el guardado rápido" y el juego sigue); `speedCyclesAndReachesTheRunner` (1 → 2 → 4 → 1; a 4x, 10 refrescos suben la secuencia 40); en `QuickSaveStoreTests` `writesTheThreeFiles` (`rapido.state`, `rapido.png`, `rapido.json` con `"tipo": "rapido"`) y `folderPerGame` (`Mi juego.gba` → `GBA/Mi juego`). En la interfaz `testQuickSaveAndLoad` (CARGAR → "Sin guardado rápido: toca GUARDAR"; GUARDAR → "Guardado rápido listo"; CARGAR → "Volviste al guardado rápido" y "Deshacer"; Deshacer → "Listo: sigues donde estabas") y `testSpeedButtonCycles` ("Avance rápido: 1x. Toca para cambiar" → "… 2x …").
- [ ] **Código:** el aviso (alto 34, fondo #050816 al 92 %, borde B, ícono de listo o de información, Deshacer en B) aparece desde 10 puntos arriba, dura 4,4 s y se anuncia a VoiceOver. Los botones van encima de la capa de toques.

### Tarea 9: Pausa nueva

**Files:**
- Create: `App/Game/PauseSheet.swift` (hoja vertical y panel horizontal)
- Modify: `App/Game/GameView.swift` (en pausa: marco y circuito de Pausa, la pantalla se corre en horizontal, oscurecida con "PAUSA"), `App/Game/ShellGuts.swift`
- Delete: `App/Game/PauseOverlay.swift`
- Test: `AppTests/KairoUITests/PausaTests.swift`

**Interfaces:**
- Consumes: el modelo de la Tarea 8.

- [ ] **Prueba:** `testMenuOpensPauseAndBackResumes` también revisa "Guardar estado ahora" y los botones "1x" a "8x"; `testSpeedFromPause` ("2x" → "Volver al juego" → el botón dice "Avance rápido: 2x. Toca para cambiar"); `testSaveFromPauseShowsTheCard` ("Guardar estado ahora" → aparece "Cargar el guardado rápido de las …"); `testPauseInLandscape` (captura `09-pausa-horizontal`); `testExitInLandscapeReturnsToPortrait` (salir en horizontal → Inicio con la ventana más alta que ancha).
- [ ] **Código:** medidas de `Menu.dc.html` y `MenuHorizontal.dc.html`: hoja (10, 364) hasta 10 del borde, o panel (456, 12) 376 × 366, fondo #07080C al 86 % con borde blanco al 9 %; Estados en tres columnas (Guardar con borde punteado B; la tarjeta rápida con miniatura 3:2, "RÁPIDO" y la hora); Avance rápido 1x–8x (el elegido en B); "Salir del juego" con borde A; "Volver al juego" con degradado radial de A. La hoja sube (o entra desde la derecha) y "PAUSA" parpadea 3 veces, salvo con "Reducir movimiento".

### Tarea 10: cierre

- [ ] Revisión de toda la rama (un revisor nuevo, el más capaz disponible), arreglos con su prueba.
- [ ] El paquete Kairo.zip de la última corrida verde sale del commit de la rama; mensaje al dueño con el enlace y los pasos de Xcode de siempre.
