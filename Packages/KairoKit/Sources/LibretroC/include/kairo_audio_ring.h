#ifndef KAIRO_AUDIO_RING_H
#define KAIRO_AUDIO_RING_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Un búfer circular de cuadros de audio estéreo (`int16_t` intercalados: izquierdo, derecho)
/// para un solo productor, el hilo de emulación, y un solo consumidor, el hilo de audio. Leer y
/// escribir nunca esperan ni piden memoria.
typedef struct kairo_audio_ring kairo_audio_ring;

/// La capacidad se redondea a la potencia de 2 que sigue. Devuelve NULL si falta memoria.
kairo_audio_ring *kairo_audio_ring_create(size_t capacity_frames);
void kairo_audio_ring_destroy(kairo_audio_ring *ring);

/// Cuántos cuadros caben.
size_t kairo_audio_ring_capacity(const kairo_audio_ring *ring);
/// Cuántos cuadros hay para leer.
size_t kairo_audio_ring_available(const kairo_audio_ring *ring);
/// Solo el productor: escribe lo que cabe de `count` cuadros y devuelve cuántos escribió.
size_t kairo_audio_ring_write(kairo_audio_ring *ring, const int16_t *frames, size_t count);
/// Solo el consumidor: lee hasta `count` cuadros y devuelve cuántos leyó.
size_t kairo_audio_ring_read(kairo_audio_ring *ring, int16_t *out, size_t count);
/// Solo el consumidor: descarta todo lo que hay para leer.
void kairo_audio_ring_discard(kairo_audio_ring *ring);

#ifdef __cplusplus
}
#endif

#endif
