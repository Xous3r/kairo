# Diseño visual de Kairo

El diseño aprobado vive en el lienzo de Claude Design (versión 13, 28 de noviembre de 2026):
https://claude.ai/artifact/BxPtF2MDndjMapMxkzFUbW

Esta carpeta guarda una copia de referencia para programar sin depender del enlace:

- `prototype/`: las 9 pantallas del lienzo y `canvas.json` con la posición de cada una.
  - `Main` = Inicio, `Coleccion` = Colección, `Juego` = ficha del juego
  - `Jugando` = jugando GBA, `JugandoNES`, `JugandoSNES`
  - `Menu` = Pausa, `Ajustes`, `Skins`

  Son archivos del lienzo, no de la app: sirven para leer medidas, colores, textos, etiquetas
  de accesibilidad y comportamiento. Los juegos que aparecen son ejemplos con nombres de
  juegos homebrew; no hay ningún juego incluido. En `Main`, el nombre del saludo se cambió
  por «Tu nombre»: en la app ese nombre es opcional y se escribe en Ajustes.
- Las 8 skins, con el valor exacto de cada color y una leyenda de qué pinta cada uno, están
  en `Packages/KairoKit/Sources/KairoTheme/Resources/skins.json` (la app las lee de ahí).

Si el lienzo cambia, esta copia se actualiza en el mismo cambio que lo use.
