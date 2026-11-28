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
