# Kairo: Jugando nuevo, horizontal y guardado rápido (GBA)

- Fecha: 2026-12-06
- Estado: pedido por el dueño sobre el lienzo, versión 16, que ya revisó ("te quedó muy bien")
- Completa el diseño del 2026-11-28 (`2026-11-28-kairo-ios-design.md`); donde los dos difieren,
  manda este.

## 1. Qué pidió y para qué

El dueño encuentra chica la pantalla del juego y quiere en la app lo que aprobó en el lienzo:
la carcasa transparente nueva en vertical y en horizontal, los menús de pausa nuevos y que
CARGAR y GUARDAR, debajo de la pantalla, guarden y carguen la partida de verdad. Por ahora
solo la GBA, que es la consola que ya corre en su iPhone.

## 2. Metas

1. **Jugando en vertical** como `Jugando.dc.html`: carcasa con circuito, tinte del color de la
   skin y brillo; marco negro con encabezado (luz, KAIRO, GBA, FPS si está prendido y el botón
   de velocidad); pantalla de 378 × 252 (antes 342 × 228); CARGAR y GUARDAR debajo de la
   pantalla; los controles en sus lugares nuevos, con sus hoyos, cruceta, A, B, Select, Start
   y MENÚ.
2. **Jugando en horizontal** como `JugandoHorizontal.dc.html`. Al girar el iPhone con un juego
   abierto, Jugando y Pausa pasan a su versión horizontal. El resto de la app sigue en vertical.
3. **Guardado rápido**, una ranura por juego. GUARDAR la escribe y avisa "Guardado rápido
   listo". CARGAR vuelve a ella y avisa "Volviste al guardado rápido" con Deshacer; Deshacer
   vuelve a donde estaba y avisa "Listo: sigues donde estabas". Sin guardado: "Sin guardado
   rápido: toca GUARDAR". Queda guardado al salir y al volver a abrir el juego.
4. **Avance rápido**: el botón del encabezado pasa por 1x, 2x y 4x; Pausa ofrece 1x, 2x, 4x y
   8x. Mientras va rápido no suena.
5. **Pausa nueva** en vertical (`Menu.dc.html`, hoja abajo) y en horizontal
   (`MenuHorizontal.dc.html`, panel a la derecha): el juego en pausa en su marco, Estados con
   "Guardar" y la tarjeta del guardado rápido, Avance rápido, "Salir del juego" y "Volver al
   juego".

## 3. Lo que no entra (llega en su hito)

- Estado automático, reanudar y partidas de batería (M4). No se muestra el aviso "Guardado
  automático" del lienzo.
- Varias ranuras y "Ver todos" (M4).
- Las filas de Pausa que todavía no existen: Rebobinar, Traducir pantalla, Filtro de pantalla,
  Transmitir a la TV y Skin del control (regla 9.6 del diseño: lo que no se programa se
  esconde).
- NES y SNES (M2), elegir skin, transparencia, tamaño y letras de los controles (M5). La
  carcasa usa los colores de la skin actual.

## 4. Decisiones de Claude

1. **La imagen llena la pantalla.** Con "Píxeles exactos" la GBA crece solo en múltiplos
   enteros: en la pantalla vertical nueva (1143 × 762 píxeles en el iPhone 15) seguiría en
   960 × 640, igual que hoy. La imagen se agranda a lo que mide la pantalla con "bilineal
   nítido": cada píxel del juego queda parejo y solo su borde se suaviza un píxel. Cambia §8.3:
   "Píxeles exactos" queda en el código para el ajuste de M5, apagado por defecto.
2. **Girar solo en el juego.** `Info.plist` acepta vertical y horizontal; el delegado de la app
   permite girar solo mientras hay un juego abierto, y al salir la app vuelve a vertical. Cambia
   la decisión 9.4 ("solo vertical").
3. **Dos lienzos:** 390 × 844 y 844 × 390. El lienzo se escala para caber en la pantalla,
   arriba y centrado a lo ancho.
4. **Dónde se toca** (rectángulos y círculos del lienzo, sacados del dibujo):

   | Control | Vertical | Horizontal |
   |---|---|---|
   | L | (12, 438) 120 × 44 | (52, 14) 120 × 44 |
   | R | (258, 438) 120 × 44 | (672, 14) 120 × 44 |
   | Select | (142, 438) 48 × 44 | (666, 296) 48 × 44 |
   | Start | (200, 438) 48 × 44 | (728, 296) 48 × 44 |
   | Cruceta | (22, 530) 156 × 156 | (53,8; 111,8) 140,4 × 140,4 |
   | A | centro (333, 578), radio 33 | centro (752, 154), radio 30 |
   | B | centro (264, 638), radio 33 | centro (697, 212), radio 30 |
   | MENÚ | (161, 728) 68 × 44 | (90, 296) 68 × 44 |

   Las tolerancias no cambian: A y B 8 puntos, la cruceta 24 y su centro muerto 12.

   El 7 de diciembre, después de probarlo en el iPhone, A y B quedaron medianos (66 y 60
   puntos en vez de 80 y 72) y más lejos de la cruceta, con sus hoyos y los anillos del
   circuito detrás; el lienzo (versión 16) todavía los muestra grandes.
5. **CARGAR, GUARDAR, velocidad y Deshacer** son botones encima de la capa de toques: los toca
   cualquier dedo sin soltar la cruceta. Los controles del juego siguen en la capa de toques.
6. **Dónde se guarda:** `Application Support/Kairo/Estados/GBA/<nombre del archivo sin
   extensión>/` con `rapido.state` (lo que da `retro_serialize`), `rapido.png` (el último
   cuadro, para la tarjeta de Pausa) y `rapido.json` (fecha, tipo y núcleo con su versión). El
   juego se reconoce por el nombre del archivo, como las partidas de batería (§8.4); M3 puede
   pasarlo al identificador de la biblioteca.
7. **Deshacer:** antes de cargar, Kairo guarda en memoria cómo estaba el juego. El aviso con
   Deshacer dura 4,4 s, como en el lienzo.
8. **Avance rápido:** corre 2, 4 u 8 cuadros por refresco y calla el sonido; al volver a 1x el
   sonido se vuelve a llenar como después de una pausa. "Mostrar FPS" muestra los cuadros que de
   verdad corren (120 a 2x).
9. **Avisos con error:** "No se pudo hacer el guardado rápido" y "No se pudo cargar el guardado
   rápido", con el ícono de información.
10. **Colores de la carcasa:** dos colores nuevos por skin, `sh` y `shd`, con los valores del
    lienzo.
11. **La tarjeta del guardado rápido** en Pausa muestra su miniatura, la etiqueta "RÁPIDO" y la
    hora; al tocarla carga y vuelve al juego, con el aviso y su Deshacer.
12. **Sin rayas de pantalla:** las líneas tipo LCD del dibujo son el "Filtro de pantalla" de M5;
    hasta entonces la pantalla lleva solo el reflejo del vidrio.
13. **FPS en horizontal:** si "Mostrar FPS" está prendido, la etiqueta va en la esquina de
    arriba a la izquierda de la pantalla, porque el nombre de abajo no tiene lugar.
14. **La cruceta, como una de verdad** (7 de diciembre, después de probarla en el iPhone): cada
    brazo aprieta su dirección aunque el pulgar se corra hasta 30 puntos hacia un costado (27
    en horizontal); entre dos brazos se aprietan las dos si el pulgar va en diagonal (entre
    22,5° y 67,5°). En el medio, el dedo sigue en el eje por el que venía, así deslizar de
    izquierda a derecha no aprieta arriba ni abajo. Antes eran ocho sectores iguales desde el
    centro, y cerca del medio un pulgar apenas corrido ya apretaba una diagonal.

## 5. Para quien construye

Los colores, radios, sombras y tamaños de letra salen del lienzo (CSS de cada tablero). Los
nombres para VoiceOver salen de sus `aria-label`. Las animaciones respetan "Reducir
movimiento".

## 6. Pruebas

- **KairoKit (Mac):** guardar y cargar un estado de mGBA con una ROM de prueba que se queda en
  verde después de apretar A; avance rápido (cuadros por refresco y sonido callado); los dos
  diseños de controles y el lienzo horizontal; la imagen que llena la pantalla y se ve nítida;
  la miniatura PNG; los colores de la carcasa.
- **App (simulador):** cada control se dibuja donde se toca, en vertical y en horizontal;
  guardar, cargar y deshacer en el modelo, también después de cerrar y volver a abrir; la
  velocidad.
- **Interfaz (simulador):** GUARDAR, CARGAR y Deshacer con sus avisos; el botón de velocidad;
  girar a horizontal y volver; Pausa en las dos orientaciones; salir en horizontal deja Inicio
  en vertical.
- **En el iPhone del dueño:** que se vea como el lienzo, guardar y cargar en un juego suyo,
  girar.
