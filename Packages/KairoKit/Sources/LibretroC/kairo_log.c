#include "kairo_log.h"

#include <stdatomic.h>
#include <stdio.h>

// Los núcleos pueden escribir en el registro desde el hilo de emulación.
static _Atomic(kairo_log_handler_t) current_handler = NULL;

void kairo_set_log_handler(kairo_log_handler_t handler) {
    atomic_store(&current_handler, handler);
}

void kairo_log_vprintf(enum retro_log_level level, const char *fmt, va_list args) {
    kairo_log_handler_t handler = atomic_load(&current_handler);
    if (handler == NULL || fmt == NULL) {
        return;
    }
    char message[1024];
    if (vsnprintf(message, sizeof message, fmt, args) < 0) {
        message[0] = '\0';
    }
    handler((int)level, message);
}

void kairo_log_printf(enum retro_log_level level, const char *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    kairo_log_vprintf(level, fmt, args);
    va_end(args);
}

void kairo_log_install(void *callback) {
    if (callback == NULL) {
        return;
    }
    ((struct retro_log_callback *)callback)->log = kairo_log_printf;
}
