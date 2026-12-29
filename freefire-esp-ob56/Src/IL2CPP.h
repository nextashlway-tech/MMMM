#pragma once
#include <stdint.h>

bool IL2CPP_Init(void);
bool IL2CPP_IsReady(void);
uintptr_t IL2CPP_Base(void);

void *IL2CPP_Domain(void);
void *IL2CPP_Class(const char *ns, const char *name);
uintptr_t IL2CPP_FieldOffset(void *klass, const char *field);
void *IL2CPP_Method(void *klass, const char *name, int argc);
