#ifndef KAIRO_LOG_H
#define KAIRO_LOG_H

#include <stdarg.h>

#include "libretro.h"

#ifdef __cplusplus
extern "C" {
#endif

/// Recibe cada mensaje de un núcleo ya armado (hasta 1023 caracteres) y su nivel
/// (un valor de `enum retro_log_level`).
typedef void (*kairo_log_handler_t)(int level, const char *message);

/// Cambia el manejador. Con NULL, los mensajes se descartan.
void kairo_set_log_handler(kairo_log_handler_t handler);

/// Arma el mensaje con `vsnprintf` en un búfer de 1024 bytes y se lo pasa al manejador.
void kairo_log_vprintf(enum retro_log_level level, const char *fmt, va_list args);

/// Lo mismo que `kairo_log_vprintf`, con la firma de `retro_log_printf_t`: es la función
/// que Kairo les da a los núcleos para su registro.
void kairo_log_printf(enum retro_log_level level, const char *fmt, ...);

/// Pone `kairo_log_printf` en el `struct retro_log_callback` que pide un núcleo con
/// `RETRO_ENVIRONMENT_GET_LOG_INTERFACE`. Recibe `void *` porque Swift no ve el campo `log`:
/// es un puntero a una función con argumentos variables. Con NULL no hace nada.
void kairo_log_install(void *callback);

#ifdef __cplusplus
}
#endif

#endif
