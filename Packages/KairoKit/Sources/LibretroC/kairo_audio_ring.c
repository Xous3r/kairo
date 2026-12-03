#include "kairo_audio_ring.h"

#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

struct kairo_audio_ring {
    int16_t *samples;
    size_t capacity;
    size_t mask;
    // Cuadros escritos y leídos desde el principio. Solo el productor cambia `written` y solo
    // el consumidor cambia `read`; la resta da lo que hay, aunque den la vuelta.
    _Atomic size_t written;
    _Atomic size_t read;
};

kairo_audio_ring *kairo_audio_ring_create(size_t capacity_frames) {
    size_t capacity = 1;
    while (capacity < capacity_frames) {
        capacity <<= 1;
    }
    kairo_audio_ring *ring = calloc(1, sizeof *ring);
    if (ring == NULL) {
        return NULL;
    }
    ring->samples = calloc(capacity * 2, sizeof(int16_t));
    if (ring->samples == NULL) {
        free(ring);
        return NULL;
    }
    ring->capacity = capacity;
    ring->mask = capacity - 1;
    atomic_init(&ring->written, 0);
    atomic_init(&ring->read, 0);
    return ring;
}

void kairo_audio_ring_destroy(kairo_audio_ring *ring) {
    if (ring == NULL) {
        return;
    }
    free(ring->samples);
    free(ring);
}

size_t kairo_audio_ring_capacity(const kairo_audio_ring *ring) {
    return ring->capacity;
}

size_t kairo_audio_ring_available(const kairo_audio_ring *ring) {
    // Los atómicos de C11 no se leen a través de un puntero const en todas las versiones de clang.
    kairo_audio_ring *shared = (kairo_audio_ring *)ring;
    size_t read = atomic_load_explicit(&shared->read, memory_order_acquire);
    size_t written = atomic_load_explicit(&shared->written, memory_order_acquire);
    return written - read;
}

size_t kairo_audio_ring_write(kairo_audio_ring *ring, const int16_t *frames, size_t count) {
    size_t written = atomic_load_explicit(&ring->written, memory_order_relaxed);
    size_t read = atomic_load_explicit(&ring->read, memory_order_acquire);
    size_t space = ring->capacity - (written - read);
    if (count > space) {
        count = space;
    }
    if (count == 0 || frames == NULL) {
        return 0;
    }
    size_t offset = written & ring->mask;
    size_t first = ring->capacity - offset;
    if (first > count) {
        first = count;
    }
    memcpy(ring->samples + offset * 2, frames, first * 2 * sizeof(int16_t));
    memcpy(ring->samples, frames + first * 2, (count - first) * 2 * sizeof(int16_t));
    atomic_store_explicit(&ring->written, written + count, memory_order_release);
    return count;
}

size_t kairo_audio_ring_read(kairo_audio_ring *ring, int16_t *out, size_t count) {
    size_t read = atomic_load_explicit(&ring->read, memory_order_relaxed);
    size_t written = atomic_load_explicit(&ring->written, memory_order_acquire);
    size_t available = written - read;
    if (count > available) {
        count = available;
    }
    if (count == 0 || out == NULL) {
        return 0;
    }
    size_t offset = read & ring->mask;
    size_t first = ring->capacity - offset;
    if (first > count) {
        first = count;
    }
    memcpy(out, ring->samples + offset * 2, first * 2 * sizeof(int16_t));
    memcpy(out + first * 2, ring->samples, (count - first) * 2 * sizeof(int16_t));
    atomic_store_explicit(&ring->read, read + count, memory_order_release);
    return count;
}

void kairo_audio_ring_discard(kairo_audio_ring *ring) {
    size_t written = atomic_load_explicit(&ring->written, memory_order_acquire);
    atomic_store_explicit(&ring->read, written, memory_order_release);
}
