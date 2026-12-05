# Kairo

Emulador de consolas clásicas para iPhone. La primera fase trae Game Boy Advance, NES y
Super Nintendo; después vendrán más consolas.

Kairo es solo el emulador: no trae, no descarga y no enlaza juegos, BIOS ni firmware. Cada
persona importa los juegos que ya tiene.

## Estado

Primer hito: la app abre con sus cuatro pestañas (Inicio, Colección, Skins y Ajustes), y
Ajustes › Acerca de Kairo muestra los tres motores incluidos con su versión. Todavía no abre
juegos.

- Diseño de la fase 1: [docs/superpowers/specs/2026-11-28-kairo-ios-design.md](docs/superpowers/specs/2026-11-28-kairo-ios-design.md)
- Prototipo aprobado (versión 13) y skins: [docs/design/](docs/design/)

## Qué necesitas

- Una Mac con Apple Silicon (M1 o más nueva).
- Xcode 16 o más nuevo, desde el App Store. Ábrelo una vez para aceptar la licencia.
- [Homebrew](https://brew.sh). Con él se instalan `cmake` y `xcodegen`.
- Para instalarla en tu iPhone: un cable y tu Apple ID. Sirve uno gratis.

## Primera vez

```bash
git clone https://github.com/Xous3r/kairo.git
cd kairo
Scripts/bootstrap.sh
open Kairo.xcodeproj
```

`Scripts/bootstrap.sh` revisa Xcode y Homebrew, instala lo que falte, trae los tres motores
(mGBA, Nestopia UE y bsnes), los compila y arma `Kairo.xcodeproj`. La primera vez tarda unos
minutos; después solo recompila lo que cambió, así que se puede volver a correr cuando
quieras. Si algo falta, dice qué es y cómo arreglarlo.

Cuando actualices Xcode, corre `Scripts/bootstrap.sh` otra vez antes de abrir el proyecto: los
motores se vuelven a compilar con la Xcode nueva, y así ves el avance. Si no, el primer Run
tarda unos minutos más sin mostrar nada.

En Xcode, elige un simulador de iPhone arriba y aprieta Run (⌘R).

## Instalar en tu iPhone

1. En Xcode › Settings › Accounts, agrega tu Apple ID con el botón +.
2. Busca tu Team ID, que son 10 letras o números:

   ```bash
   defaults read com.apple.dt.Xcode | grep -E "teamID|teamType"
   ```

   Si tienes más de un equipo, `teamType` dice cuál es cuál: «Personal Team» es el del Apple
   ID gratis.
3. Guarda tu firma. El bundle ID tiene que ser solo tuyo; por ejemplo, con tu usuario de
   GitHub:

   ```bash
   Scripts/bootstrap.sh --team ABCDE12345 --bundle-id io.github.tuusuario.kairo
   ```

   Queda en `Config/Signing.local.xcconfig`, que no se sube a git.
4. Conecta el iPhone por cable con Xcode abierto y toca «Confiar» en el iPhone. La primera vez,
   Xcode tarda unos minutos en preparar el iPhone.
5. Activa el Modo de desarrollador en el iPhone, en Ajustes › Privacidad y seguridad › Modo de
   desarrollador. La opción aparece después de conectarlo a Xcode, y el iPhone se reinicia.
6. En Xcode, elige tu iPhone arriba y aprieta Run.
7. La primera vez, el iPhone no deja abrir la app hasta que confías en tu perfil: Ajustes ›
   General › VPN y gestión de dispositivos › tu Apple ID › Confiar. Después aprieta Run otra
   vez.

### Con un Apple ID gratis

La app instalada dura 7 días. Cuando deje de abrir, conecta el iPhone y aprieta Run de nuevo:
se reinstala sin borrar lo que tenías guardado. Un Apple ID gratis deja tener hasta 3 apps
tuyas instaladas a la vez.

### Sin la Terminal

Cada cambio que pasa todas las pruebas deja `Kairo.zip` en la versión «Kairo para probar» de
este repositorio (Releases). Trae el proyecto ya generado y los motores ya compilados: se
descomprime, se abre `Kairo.xcodeproj`, se elige el Team en Signing & Capabilities y se aprieta
Run. Su bundle ID es el del dueño del repositorio (`io.github.<dueño>.kairo`); para otro, sigue
los pasos de arriba. Lo arma `Scripts/package.sh`.

## Si algo falla

- Xcode dice «Faltan los núcleos de Kairo» o «There is no XCFramework found at …»: corre
  `Scripts/bootstrap.sh` en la carpeta de Kairo y aprieta Run otra vez.
- Xcode dice «Signing for "Kairo" requires a development team»: haz el paso 3 de «Instalar en
  tu iPhone».
- Si falla la compilación de un motor, el script muestra los errores y dónde quedó el registro
  completo.

## Licencias

Kairo se publica con la licencia GPL-3.0 ([LICENSE](LICENSE)). Los motores y las letras que
trae tienen sus propias licencias: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
