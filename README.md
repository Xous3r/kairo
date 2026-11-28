# Kairo

Emulador de consolas clásicas para iPhone. La primera fase trae Game Boy Advance, NES y
Super Nintendo; después vendrán más consolas.

Kairo es solo el emulador: no trae, no descarga y no enlaza juegos, BIOS ni firmware. Cada
persona importa los juegos que ya tiene.

## Estado

Diseño técnico en revisión. Todavía no hay código de la app.

- Diseño de la fase 1: [docs/superpowers/specs/2026-11-28-kairo-ios-design.md](docs/superpowers/specs/2026-11-28-kairo-ios-design.md)
- Prototipo aprobado (versión 13) y skins: [docs/design/](docs/design/)

## Cómo se va a construir

App nativa en SwiftUI con núcleos de emulación de código abierto (mGBA, Nestopia UE y
bsnes) a través de la API de libretro. Se compila en una Mac con Xcode y se instala en el
iPhone desde ahí. Los pasos para abrir y correr el proyecto se escriben aquí cuando exista
el proyecto de Xcode.
