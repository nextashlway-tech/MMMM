#pragma once
#include <stdint.h>
#include <stddef.h>

bool MemRead(uintptr_t addr, void *out, size_t len);
bool MemWrite(uintptr_t addr, const void *in, size_t len);

template <typename T>
static inline T MemReadT(uintptr_t addr, T def = (T)0) {
    T v = def;
    if (addr && MemRead(addr, &v, sizeof(T))) return v;
    return def;
}
