# Kairo para iPhone: diseño de la fase 1 (GBA, NES y SNES)

- Fecha: 2026-11-28
- Estado: borrador para que Gabriel lo apruebe
- Prototipo aprobado (lienzo, versión 13): https://claude.ai/artifact/BxPtF2MDndjMapMxkzFUbW
  (copia de referencia en `docs/design/prototype/` y colores en `docs/design/skins.json`)
- Investigación previa: https://claude.ai/artifact/NzXEvjm7SLUhQegmYWKmyf

## 1. Intención

Gabriel quiere **Kairo**, su propio emulador para su iPhone 15 (chip A16), con el diseño
"v2" que ya aprobó: fondo oscuro tipo panel gamer, rosado `#FF2E63` para jugar y acciones,
cian `#08D9D6` para lo activo, mascota pixel, tarjetas con forma de cartucho y skins que
cambian el color de toda la app.

Esta fase convierte el prototipo en una app real que corre juegos de **Game Boy Advance,
NES y Super Nintendo** que el propio usuario importa. Después vendrán DS, N64, PSP, 3DS y
PS2 (ver la investigación), así que la base tiene que permitir sumar consolas sin rehacerla.

Kairo es solo el emulador. Nunca trae, descarga ni enlaza juegos, BIOS ni firmware.

Por qué ahora: el prototipo ya está aprobado y Gabriel quiere jugar en su iPhone con su
propia app. Pidió además que cada paso quede guardado en su GitHub (`Xous3r/kairo`).

## 2. Qué significa "listo" en esta fase

En el iPhone 15 de Gabriel, instalada desde su Mac con Xcode:

1. Importa un archivo `.gba`, `.nes`, `.sfc`/`.smc` (o un `.zip` con uno de ellos) desde
   la app Archivos, desde "Compartir" o dejándolo en la carpeta Kairo › Juegos, y aparece en
   Colección con su consola.
2. Abre la ficha, toca **Jugar** y el juego corre a velocidad completa (60 cuadros por
   segundo) con sonido y los controles de su consola en pantalla, como en el lienzo.
3. Pausa, guarda y carga estados, y usa el avance rápido.
4. Cierra la app (incluso a la fuerza) y al volver sigue donde quedó.
5. La skin elegida pinta toda la app y los controles.
6. Juega 10 minutos seguidos de cada consola sin bajones de velocidad ni sonido cortado.

## 3. Objetivos de esta fase

- App iOS nativa en SwiftUI para iPhone, en vertical.
- Pantallas del lienzo: Inicio, Colección, Ficha del juego, Jugando (GBA, NES, SNES),
  Pausa, Ajustes (Básico y Avanzado) y Skins.
- Emulación de GBA, NES y SNES con núcleos open source a través de la API de libretro.
- Importar juegos desde Archivos, desde "Compartir/Abrir en", desde la carpeta
  Kairo › Juegos visible en la app Archivos, y desde `.zip`.
- Biblioteca guardada en el teléfono: favoritos, listas propias, estados (Nuevo, Sin jugar,
  Jugando, Terminado), tiempo jugado, última partida, búsqueda, filtros y orden.
- Partidas de batería (`.srm`) guardadas solas; estados guardados manuales y automático,
  con miniatura; reanudar al abrir.
- Avance rápido 1x, 2x, 4x y 8x.
- Controles táctiles por consola, multitáctiles, con vibración suave; mandos físicos
  (MFi, Xbox, PlayStation) con un mapeo por defecto.
- Las 8 skins del prototipo, colores A/B propios, transparencia, tamaño y letras.
- Filtros de pantalla: ninguno, LCD y tele antigua (CRT), con "Automático" como en Ajustes.
- Todo en español.

## 4. No-objetivos (quedan para después)

- DS, N64, PSP, 3DS y PS2.
- Publicar en el App Store o TestFlight.
- Rebobinar, trucos, traducir pantalla, transmitir a la TV, iCloud, portadas descargadas,
  modo horizontal e inglés. El prototipo muestra algunas de estas funciones; en esta fase
  **se esconden** hasta que existan, para no mostrar botones que no hacen nada.
- Importar BIOS. GBA funciona sin BIOS gracias al BIOS libre que trae mGBA; NES y SNES no
  la necesitan.

## 5. Anti-objetivos (cosas que harían fracasar la fase aunque "funcione")

- Incluir, descargar o enlazar juegos, BIOS o firmware, o sugerir dónde conseguirlos.
- Usar logos o marcas de Nintendo o Sony en el nombre o el ícono de la app, o copiar la
  forma exacta de sus consolas. Los nombres de consola se usan solo para describir
  ("GBA", "Game Boy Advance").
- Copiar código de otras apps sin cumplir su licencia (por ejemplo Delta, AGPL, o Manic EMU).
- Controles con retraso o que pierden toques: la sensación al jugar importa más que todo.
- Que se vea "genérico": las pantallas deben seguir el lienzo aprobado.

## 6. Restricciones

- **Teléfono:** iPhone 15, iOS 17 o más nuevo (versión exacta por confirmar). Pantalla de
  393 × 852 puntos a 3x, 60 Hz, con Dynamic Island.
- **Compilar:** solo en macOS con Xcode. Gabriel tiene una Mac (modelo, macOS y versión de
  Xcode por confirmar). Mínimo previsto: Xcode 16.
- **Ambiente de Claude:** Linux, sin Swift ni herramientas de Apple. Claude no puede
  compilar la app aquí: compila y prueba en la Mac de Gabriel con Remote Control, o en
  GitHub Actions (macOS), que en un repositorio privado tiene pocos minutos al mes.
- **Firma:** con el Apple ID de Gabriel. Si es gratuito, la app dura 7 días instalada y se
  vuelve a instalar desde Xcode; si es de pago (USD 99/año), dura un año.
- **Licencias:** mGBA es MPL-2.0, Nestopia UE es GPL-2.0 o posterior, bsnes es GPL-3.0
  (solo versión 3). Por eso Kairo se publica como **GPL-3.0**, con los avisos de terceros y
  una pantalla de Licencias en Ajustes. Snes9x queda fuera: su licencia no comercial no se
  puede mezclar con la GPL.
- **Sin red:** en esta fase Kairo no usa internet (ni analíticas, ni descargas).

## 7. Enfoques que consideramos

| Enfoque | A favor | En contra |
|---|---|---|
| **A. App propia en SwiftUI + núcleos libretro (elegido)** | Queda igual al lienzo; sumar consolas después es agregar un núcleo; licencias claras | Más trabajo antes de ver el primer juego: hay que conectar imagen, sonido, controles y tiempos |
| B. Partir de Provenance (frontend open source) y cambiarle la cara | Un juego andando antes | Trae su propia estructura y pantallas; habría que rehacer casi toda la interfaz y se heredan sus errores |
| C. Escribir los emuladores desde cero | Control total | Meses por consola y peor compatibilidad (descartado) |
| D. Usar RetroArch | Muchísimos núcleos | No se puede dejar con el diseño de Kairo (descartado) |

Gabriel habló del resultado y no del cómo, así que Claude eligió **A** (le avisó en el hilo
el 2026-11-28; puede cambiarlo al aprobar este documento).

## 8. Diseño

### 8.1 Vista general

```
┌──────────────────────────────────────────────┐
│ App (SwiftUI): Inicio, Colección, Ficha,      │
│ Jugando, Pausa, Ajustes, Skins, tema y skins  │
├──────────────────────────────────────────────┤
│ KairoLibrary: importar, detectar consola,     │
│ identificar, biblioteca (SwiftData), archivos │
├──────────────────────────────────────────────┤
│ KairoEmulation: cargar núcleo, sesión de      │
│ juego, video, audio, entrada, partidas        │
├──────────────────────────────────────────────┤
│ Núcleos libretro (C/C++): mGBA, Nestopia, bsnes│
└──────────────────────────────────────────────┘
```

Solo la capa de abajo cambia por consola. Estados guardados, skins, controles y biblioteca
se programan una vez para todas.

### 8.2 Núcleos y cómo se empaquetan

| Consola | Núcleo | Repositorio | Licencia | Cómo se compila |
|---|---|---|---|---|
| GBA | mGBA | `libretro/mgba` | MPL-2.0 | CMake con `BUILD_LIBRETRO=ON` y lo demás apagado |
| NES | Nestopia UE | `libretro/nestopia` | GPL-2.0+ | `libretro/Makefile` con `platform=ios-arm64` |
| SNES | bsnes | `libretro/bsnes` | GPL-3.0 | `Makefile` con `platform=ios-arm64` |

Respaldo si un núcleo falla: NES con FCEUmm (GPL-2.0+) o QuickNES (LGPL-2.1+); SNES con
Mesen-S (GPL-3.0). Antes de fijar un núcleo hay que revisar su archivo de licencia en el
commit elegido.

- Cada núcleo entra como **submódulo de git** en `Cores/<núcleo>/src`, fijado a un commit.
- `Cores/build-cores.sh` compila cada núcleo como biblioteca dinámica y la envuelve en un
  **XCFramework** con tres partes: iPhone (`ios-arm64`), simulador (`ios-arm64-simulator`)
  y Mac (`macos-arm64`, para las pruebas automáticas). El resultado queda en `Cores/build/`
  (fuera de git) y solo se recompila si cambia el commit del núcleo o el script.
- La app **incrusta y firma** los tres frameworks pero **no los enlaza**: los abre al jugar
  con `dlopen` y busca sus funciones con `dlsym`. Así cada núcleo vive en su propio espacio
  y no chocan sus funciones `retro_*`, que se llaman igual en todos. Abrir frameworks
  incluidos en la app está permitido en iOS; nada se descarga.
- Una fase de compilación de Xcode llama a `build-cores.sh` antes de compilar la app, así
  Gabriel solo abre el proyecto y aprieta Run.
- Requisitos en la Mac: Xcode y Homebrew con `cmake` (mGBA lo necesita) y `xcodegen`.
  `Scripts/bootstrap.sh` revisa e instala lo que falte.

### 8.3 Sesión de emulación (KairoEmulation)

**Puente con libretro.** Un módulo C (`LibretroC`) trae `libretro.h` (MIT) y un archivo
`shim.c` mínimo para lo que Swift no puede hacer directo (la función de log con argumentos
variables). `LibretroCore` guarda el `dlopen` y los punteros a las funciones del núcleo.
Los callbacks de libretro no llevan contexto, así que pasan por funciones globales que
apuntan a la sesión activa (solo corre un juego a la vez).

**Comandos de entorno** que hay que responder como mínimo: directorios de sistema y de
partidas, formato de píxel (RGB565 y XRGB8888), opciones del núcleo en su forma clásica
(`SET_VARIABLES`, `GET_VARIABLE`, `GET_VARIABLE_UPDATE`; versión de opciones 0), interfaz
de log, `GET_CAN_DUPE`, `GET_INPUT_BITMASKS`, `SET_GEOMETRY`, `SET_SYSTEM_AV_INFO`,
idioma español. Lo desconocido responde "no".

**Opciones por defecto de Kairo:** mGBA sin BIOS externa; bsnes con PPU y DSP rápidos (para
cuidar batería); el resto, lo que traiga cada núcleo. Quien construye confirma los nombres
exactos de cada opción en el código del núcleo.

**Hilo y tiempos.** Todo lo que toca al núcleo corre en un hilo propio de alta prioridad,
nunca en el principal. La pantalla manda el ritmo: un `CADisplayLink` en ese hilo corre un
cuadro del núcleo por refresco (60 Hz). Como las consolas no van exactamente a 60
(GBA ~59,73; NES y SNES ~60,10), el audio se ajusta a esa diferencia y además usa
**control dinámico de tasa** (±0,5 % según qué tan lleno esté el búfer) para no cortarse
nunca. Avance rápido: varios cuadros por refresco y audio en silencio mientras dure. La UI
manda órdenes por una cola (pausar, seguir, guardar estado, cargar, reiniciar, velocidad).

**Video.** El núcleo entrega cada cuadro; se copia a un búfer triple y una vista Metal
(`MTKView`) dibuja el último completo. RGB565 se sube como textura `b5g6r5Unorm` y
XRGB8888 como `bgra8Unorm`. El tamaño en pantalla sigue al lienzo (GBA 3:2, NES y SNES
4:3) usando la relación de aspecto que informa el núcleo. Para que los píxeles no se vean
disparejos con un tamaño no entero se usa "bilineal nítido" (agrandar a un entero y luego
suavizar apenas). Los filtros LCD y CRT son shaders de Metal encima.

**Audio.** El núcleo entrega bloques estéreo de 16 bits a su propia frecuencia (por
ejemplo ~32 kHz en SNES). Van a un búfer circular sin bloqueos (un productor, un
consumidor) y un `AVAudioSourceNode` los saca, remuestreando a la frecuencia del teléfono.
Por defecto el sonido respeta el modo silencio (`.ambient`); en Ajustes se puede pedir que
suene igual (`.playback`). Una llamada o Siri pausan el juego.

**Entrada.** Un mapa de bits por jugador con los botones de libretro (B, Y, Select, Start,
arriba, abajo, izquierda, derecha, A, X, L, R). Los controles táctiles y los mandos físicos
escriben ahí; el núcleo lo lee en cada cuadro.

### 8.4 Partidas: batería, estados y reanudar

- **Partida de batería (`.srm`):** al cargar el juego se copia a la memoria del núcleo; se
  guarda al pausar, al ir a segundo plano, al salir y cada pocos segundos si cambió.
- **Estados guardados:** `retro_serialize` a un archivo por ranura, más una miniatura PNG
  del último cuadro y un JSON con fecha y tipo (manual o automático).
- **Estado automático:** se guarda al salir del juego, al ir a segundo plano y al cerrar.
  Al abrir de nuevo el juego, Kairo lo carga y sigue donde quedaste.
- Al ir a segundo plano el juego se pausa; al volver se muestra Pausa con "Volver al juego".

### 8.5 Biblioteca (KairoLibrary)

**Carpetas** (dentro de la app, con `UIFileSharingEnabled` y
`LSSupportsOpeningDocumentsInPlace` para que se vean en la app Archivos):

- `Documents/Juegos/`: los juegos (es la carpeta "Kairo › Juegos" que menciona el lienzo).
- `Documents/Partidas/`: las partidas de batería, visibles para que el usuario las respalde.
- `Application Support/Kairo/Estados/`: estados guardados y miniaturas.

**Formas de importar:**

1. Botón **+** (selector de Archivos) con los tipos de juego y `.zip`; el archivo se copia a
   `Juegos/`.
2. "Compartir" o "Abrir en Kairo" desde otra app (tipos de documento declarados en
   `Info.plist`).
3. Archivos dejados en `Juegos/` con la app Archivos o con el Finder de la Mac: Kairo revisa
   la carpeta al abrirse y al volver al frente.

**Detectar la consola** por extensión y revisando el encabezado: GBA (byte `0xB2` = `0x96`),
NES (encabezado `NES\x1A`), SNES (encabezado interno en `0x7FC0` o `0xFFC0` con suma de
verificación, y quitando el encabezado de copiadora de 512 bytes si existe). Los `.zip` se
abren con ZIPFoundation (MIT) y se toma el primer juego válido. Si algo no sirve, Kairo lo
dice en español y sin tecnicismos.

**Identidad del juego:** SHA-1 del contenido (sin encabezado de copiadora). Importar dos
veces el mismo juego avisa "Ya está en tu colección".

**Nombre:** se toma del nombre de archivo, decodificado (que "Legend%20of" se vea como
"Legend of") y sin las etiquetas entre paréntesis o corchetes al mostrarlo. El nombre
original se ve en la ficha.

**Datos (SwiftData):** `Game` (id = SHA-1, título, consola, archivo, tamaño, fecha de
agregado, última partida, segundos jugados, favorito, terminado, semilla del arte),
`GameList` (nombre, juegos, fecha). Los ajustes van en `UserDefaults`.

**Estado de cada juego:** Nuevo (agregado hace menos de 24 h y nunca jugado), Sin jugar,
Jugando (ya se jugó) y Terminado (lo marca el usuario en la ficha).

**Arte sin portada:** como en el lienzo, un ícono pixel (espada, estrella, corazón, corona,
bandera, sombrero, bellota, gato, gema) elegido por el id del juego, sobre un cartucho del
color de su consola (GBA color A, NES color B, SNES color de texto).

### 8.6 Pantallas, tema y skins

- **Referencia visual:** el lienzo versión 13 manda. Las medidas del lienzo (390 × 844) se
  escalan al ancho del teléfono (393) y se acomodan a las áreas seguras.
- **Navegación:** barra inferior con Inicio, Colección, Skins y Ajustes; Jugando ocupa toda
  la pantalla y Pausa aparece encima del juego detenido.
- **Inicio:** saludo según la hora ("Buenas noches") más el nombre si el usuario lo escribió
  en Ajustes; tarjeta "Continuar" con el último juego; filtros por consola con cantidad;
  "Tu colección" con los recientes. Si no hay juegos, una tarjeta para agregar el primero.
- **Colección:** todo lo del lienzo: estantes (Todos, Favoritos, Jugando, Terminados,
  Sin jugar y listas propias), búsqueda sin importar tildes, filtros por consola, orden
  (Recientes, Nombre A–Z, Más jugado), vista en cuadrícula o lista, corazones, etiquetas de
  estado, nueva lista con hoja para elegir juegos, borrar lista con dos toques, tarjeta
  "¿Falta un juego?" y tarjeta de importación con progreso.
- **Ficha:** arte, consola, nombre, "Importado desde Archivos el …", horas jugadas, estados
  guardados y última partida; pestañas Estados y Ajustes (Trucos se esconde en esta fase);
  favorito; "Lo terminé" en la pestaña Ajustes; botón Jugar.
- **Jugando:** encabezado KAIRO con la consola y el botón de velocidad; pantalla del juego
  en su marco; controles de la consola (ver 8.7).
- **Pausa:** estados (guardar y cargar), avance rápido, filtro de pantalla, skin del control,
  "Salir del juego" (vuelve a donde estabas) y "Volver al juego".
- **Ajustes:** Básico y Avanzado, cada ajuste con una línea de ayuda en español simple
  (Gabriel no conoce los ajustes de emuladores). Incluye la pantalla de Licencias.
- **Skins:** las 8 del prototipo (Kairo Arcade, Atardecer, Selva, Glaciar, Volcán, Neón,
  Océano, Grafito), colores de A y B tomados de otra skin, transparencia 50/75/100 %, tamaño
  chico/normal/grande y letras sí/no. Los valores exactos están en `docs/design/skins.json`.
- **Letras:** Chakra Petch (títulos), Manrope (texto) y Silkscreen (etiquetas pixel), todas
  con licencia OFL, incluidas en la app con su licencia.
- **Accesibilidad:** zonas táctiles de 44 puntos o más, etiquetas de VoiceOver en español
  (salen de los `aria-label` del prototipo), respeto a "Reducir movimiento" y contraste
  mínimo 4,5:1 en texto (las skins ya se revisaron con ese criterio).

### 8.7 Controles

- **Diseño por consola** (coordenadas del lienzo de 390 × 844):
  - GBA: L y R (128 × 46 en y 372), cruceta (26, 470, 156 × 156), A (276, 488) y B
    (188, 552) de 80, Select, Menú y Start abajo. Pantalla 342 × 228.
  - NES: sin L ni R; B (194, 508) y A (290, 508) de 80, lado a lado. Pantalla 304 × 228.
  - SNES: L y R; rombo de 60 con X (254, 460), Y (196, 518), A (312, 518), B (254, 576);
    X e Y son círculos de tarjeta con borde de color. Pantalla 304 × 228.
- **Toques:** una capa UIKit transparente sigue cada dedo (varios a la vez) y decide qué
  botón está debajo; la cruceta acepta diagonales por ángulo y se puede deslizar el dedo de
  un botón a otro. Encima va el dibujo en SwiftUI, que se hunde al apretar. Vibración suave
  al apretar (se puede apagar).
- **Skins en los controles:** transparencia, tamaño y letras como en el prototipo.
- **Mandos físicos** (`GameController`): al conectar uno se esconden los controles táctiles
  (ajustable). Mapeo por posición, al estilo de las consolas: botón derecho = A, de abajo =
  B, de arriba = X, izquierdo = Y; gatillos L y R; botón de menú abre Pausa.

### 8.8 Estructura del repositorio

```
kairo/
  README.md                 cómo abrir y correr la app
  LICENSE                   GPL-3.0
  THIRD_PARTY_NOTICES.md    núcleos, ZIPFoundation, letras, libretro.h
  project.yml               definición del proyecto (XcodeGen)
  Kairo.xcodeproj/          proyecto generado, guardado en git para abrir y correr
  Config/                   xcconfig base y de firma (Signing.local.xcconfig fuera de git)
  App/                      app SwiftUI: pantallas, componentes, tema, recursos, Info.plist
  Packages/KairoKit/        paquete Swift: LibretroC, KairoEmulation, KairoLibrary y pruebas
  Cores/                    submódulos de los núcleos, build-cores.sh, build/ (fuera de git)
  Scripts/                  bootstrap.sh y ayudas
  docs/design/              prototipo y skins
  docs/superpowers/         este diseño y los planes
  .github/workflows/        CI en macOS
```

El identificador de la app y el equipo de firma se ponen en un solo lugar
(`Config/Signing.local.xcconfig`). Con un Apple ID gratuito el identificador tiene que ser
único en Apple (por ejemplo `com.<nombre>.kairo`).

### 8.9 Cómo se compila, se prueba y se guarda en GitHub

- **Dónde se compila:** en la Mac de Gabriel con una sesión de Remote Control de Claude
  (necesita la app de escritorio de Claude con Remote Control encendido y la carpeta del
  repositorio). Si la Mac no está disponible, en GitHub Actions.
- **CI:** un workflow en macOS que corre en cada pull request hacia `main`: compila los
  núcleos (con caché), corre las pruebas de KairoKit y compila la app para el simulador.
  Como el repositorio es privado y los minutos de Mac son pocos, corre solo en pull requests
  y con caché agresiva.
- **Cada paso en GitHub:** una rama por hito, un commit por tarea del plan, push después de
  cada tarea y un pull request por hito con la descripción en español.
- **Capturas:** en cada hito, capturas del simulador de cada pantalla para compararlas con
  el lienzo antes de pedirle a Gabriel que pruebe en su iPhone.

### 8.10 Pruebas

- **Unitarias (KairoKit, en la Mac):** detección de consola con encabezados sintéticos,
  limpieza de nombres, SHA-1, `.zip`, filtros y órdenes de la biblioteca (los mismos casos
  que se simularon en el prototipo), skins, búfer de audio, mapa de botones, nombres de
  archivos de partidas.
- **De núcleos (en la Mac):** con los núcleos compilados para macOS y **ROMs de prueba
  generadas por el propio código de prueba** (programas mínimos que pintan la pantalla de un
  color; no son juegos): correr 120 cuadros y revisar tamaño, formato y color del cuadro;
  guardar y cargar un estado; ida y vuelta de la partida de batería.
- **De interfaz (simulador):** abrir la app, Colección vacía, importar una ROM de prueba,
  abrir la ficha, jugar, abrir Pausa y salir.
- **En el iPhone (Gabriel, con sus juegos):** lista corta por consola: 10 minutos a 60 fps,
  sonido sin cortes, controles sin retraso, guardar y cargar, cerrar a la fuerza y seguir.

### 8.11 Hitos

Cada hito termina con algo que Gabriel puede instalar y probar.

| Hito | Qué trae | Listo cuando |
|---|---|---|
| M0 Esqueleto | Repositorio, licencias, proyecto Xcode, núcleos compilando, CI, app con tema y barra inferior | Gabriel instala la app vacía en su iPhone |
| M1 Primer juego (GBA) | Puente libretro, video Metal, audio, controles GBA, tiempos | Un juego de GBA suyo corre 10 min a 60 fps con sonido |
| M2 NES y SNES | Núcleos, controles y pantallas 4:3 | Un juego de cada una corre bien |
| M3 Biblioteca | Importar (4 formas), Colección, Inicio y Ficha con datos reales | Importa, encuentra y abre sus juegos |
| M4 Partidas | Batería, estados con miniatura, reanudar, Pausa, avance rápido | Cierra a la fuerza y sigue donde estaba |
| M5 Skins y Ajustes | Skins, Ajustes Básico y Avanzado, filtros, mandos, vibración | Cambia la skin y se ve en toda la app |
| M6 Pulido | Accesibilidad, estados vacíos, ícono, Licencias, revisión en el iPhone | Gabriel aprueba la fase |

## 9. Decisiones que tomó Claude (para que Gabriel las revise)

1. Enfoque A: app propia en SwiftUI con núcleos libretro.
2. Núcleos mGBA, Nestopia UE y bsnes; Snes9x fuera por su licencia.
3. Kairo con licencia GPL-3.0 (lo exigen los núcleos).
4. iOS 17 como mínimo, solo iPhone y solo vertical en esta fase.
5. Las funciones del prototipo que aún no se programan se esconden hasta que existan.
6. El sonido respeta el modo silencio por defecto.
7. Compilar y probar en la Mac de Gabriel con Remote Control; CI solo en pull requests.
8. El repositorio sigue privado.
9. El saludo de Inicio usa la hora del día y un nombre opcional en Ajustes (el prototipo
   tenía un nombre fijo).
10. Mandos físicos con mapeo por posición estilo consola.

## 10. Lo que queda en manos de quien construye

Commits exactos de cada núcleo; nombres y valores de las opciones de cada núcleo; detalles
del remuestreo de audio y del control dinámico de tasa; shaders; esquema exacto de
SwiftData; versión de XcodeGen y si usar carpetas sincronizadas de Xcode 16; claves de caché
de CI; cómo se dibuja el arte pixel del prototipo en SwiftUI; el ícono de la app (a partir de
la mascota, sin formas de consolas reales).
