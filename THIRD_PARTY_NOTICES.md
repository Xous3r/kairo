# Avisos de terceros

Kairo se publica con la licencia GPL-3.0 (ver [`LICENSE`](LICENSE)). La app incluye los
componentes de abajo, cada uno con su propia licencia. Kairo no incluye juegos, BIOS ni
firmware.

## Núcleos de emulación

El código de cada núcleo está en su submódulo, fijado al commit que dice la tabla.

| Núcleo | Consola | Repositorio | Commit | Licencia | Texto de la licencia |
|---|---|---|---|---|---|
| mGBA | Game Boy Advance | https://github.com/libretro/mgba | `7a12d6d4b9acb14c0ae62c9166b6a2f3d08007f6` | MPL-2.0 | [`Cores/mgba/src/LICENSE`](Cores/mgba/src/LICENSE) |
| Nestopia UE | NES | https://github.com/libretro/nestopia | `349bc90ce4963b73120104590b3d6d893c9df8ce` | GPL-2.0 o posterior | [`Cores/nestopia/src/COPYING`](Cores/nestopia/src/COPYING) |
| bsnes | Super Nintendo | https://github.com/libretro/bsnes | `63ee22f7af8f5d1ada295c2c98fd7bf261fa62a7` | GPL-3.0, solo la versión 3 | [`Cores/bsnes/src/LICENSE.txt`](Cores/bsnes/src/LICENSE.txt) y [`Cores/bsnes/src/GPLv3.txt`](Cores/bsnes/src/GPLv3.txt) |

El archivo de licencia de bsnes también cubre libco, nall, ruby y hiro, del mismo autor,
con una licencia tipo ISC.

## Letras

Las tres vienen de https://github.com/google/fonts, commit
`5026800714d07231937d92eb4cceabf06e05d74e`, con la licencia SIL Open Font License 1.1
(OFL-1.1). Van dentro de la app junto con su licencia, en
[`App/Resources/Fonts/`](App/Resources/Fonts/).

| Letra | Para qué | Archivos | Licencia |
|---|---|---|---|
| Chakra Petch | Títulos | `ChakraPetch-Medium.ttf`, `ChakraPetch-SemiBold.ttf` y `ChakraPetch-Bold.ttf`, de `ofl/chakrapetch/` | [`OFL-ChakraPetch.txt`](App/Resources/Fonts/OFL-ChakraPetch.txt) |
| Manrope | Texto | `Manrope-Medium.ttf`, `Manrope-SemiBold.ttf`, `Manrope-Bold.ttf` y `Manrope-ExtraBold.ttf`: los pesos 500, 600, 700 y 800 de `ofl/manrope/Manrope[wght].ttf`, sacados con fontTools 4.55.0 (`fontTools.varLib.instancer`) | [`OFL-Manrope.txt`](App/Resources/Fonts/OFL-Manrope.txt) |
| Silkscreen | Etiquetas pixel | `Silkscreen-Regular.ttf` y `Silkscreen-Bold.ttf`, de `ofl/silkscreen/` | [`OFL-Silkscreen.txt`](App/Resources/Fonts/OFL-Silkscreen.txt) |

Ninguna de las tres licencias reserva el nombre de la letra, así que las versiones fijas de
Manrope conservan el suyo.

## Otros componentes

| Componente | Para qué | Origen | Licencia | Dónde está |
|---|---|---|---|---|
| `libretro.h` | La interfaz con la que Kairo habla con los núcleos | https://github.com/libretro/libretro-common, commit `ae22debd425c33fe355ac2e51d9a140d7e8b3fa6`, `include/libretro.h` | MIT (el texto está al principio del archivo) | [`Packages/KairoKit/Sources/LibretroC/include/libretro.h`](Packages/KairoKit/Sources/LibretroC/include/libretro.h) |
