#import "IL2CPP.h"
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <string.h>
#import <strings.h>
#import <stdlib.h>
#include <vector>

// ---- il2cpp exported API (UnityFramework) ----
typedef void      *(*t_domain_get)(void);
typedef void     **(*t_domain_get_assemblies)(void *domain, size_t *size);
typedef void      *(*t_assembly_get_image)(void *assembly);
typedef const char*(*t_image_get_name)(void *image);
typedef void      *(*t_class_from_name)(void *image, const char *ns, const char *name);
typedef void      *(*t_class_get_field_from_name)(void *klass, const char *name);
typedef size_t     (*t_field_get_offset)(void *field);
typedef void      *(*t_class_get_method_from_name)(void *klass, const char *name, int args);
typedef void      *(*t_string_new)(const char *str);
typedef void      *(*t_object_new)(void *klass);
typedef void      *(*t_runtime_invoke)(void *method, void *obj, void **params, void **exc);

static void *gUnityHandle = NULL;
static uintptr_t gUnityBase = 0;

static t_domain_get                p_domain_get = NULL;
static t_domain_get_assemblies     p_domain_get_assemblies = NULL;
static t_assembly_get_image        p_assembly_get_image = NULL;
static t_image_get_name            p_image_get_name = NULL;
static t_class_from_name           p_class_from_name = NULL;
static t_class_get_field_from_name p_class_get_field_from_name = NULL;
static t_field_get_offset          p_field_get_offset = NULL;
static t_class_get_method_from_name p_class_get_method_from_name = NULL;
static t_string_new                p_string_new = NULL;
static t_object_new                p_object_new = NULL;
static t_runtime_invoke            p_runtime_invoke = NULL;

static std::vector<void *> gImages;

uintptr_t IL2CPP_Base(void) {
    return gUnityBase;
}

bool IL2CPP_Init(void) {
    if (gUnityHandle) return true;

    const char *path = NULL;
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char *n = _dyld_get_image_name(i);
        if (n && strstr(n, "UnityFramework")) {
            path = n;
            gUnityBase = (uintptr_t)_dyld_get_image_header(i);
            break;
        }
    }
    if (!path) {
        gUnityBase = (uintptr_t)_dyld_get_image_header(0);
        path = _dyld_get_image_name(0);
    }

    gUnityHandle = path ? dlopen(path, RTLD_LAZY) : NULL;
    if (!gUnityHandle) gUnityHandle = RTLD_DEFAULT;

    #define RESOLVE(dst, sym) \
        dst = (decltype(dst))dlsym(gUnityHandle, #sym); \
        if (!dst) dst = (decltype(dst))dlsym(RTLD_DEFAULT, #sym);

    RESOLVE(p_domain_get,                il2cpp_domain_get)
    RESOLVE(p_domain_get_assemblies,     il2cpp_domain_get_assemblies)
    RESOLVE(p_assembly_get_image,        il2cpp_assembly_get_image)
    RESOLVE(p_image_get_name,            il2cpp_image_get_name)
    RESOLVE(p_class_from_name,           il2cpp_class_from_name)
    RESOLVE(p_class_get_field_from_name, il2cpp_class_get_field_from_name)
    RESOLVE(p_field_get_offset,          il2cpp_field_get_offset)
    RESOLVE(p_class_get_method_from_name,il2cpp_class_get_method_from_name)
    RESOLVE(p_string_new,                il2cpp_string_new)
    RESOLVE(p_object_new,                il2cpp_object_new)
    RESOLVE(p_runtime_invoke,            il2cpp_runtime_invoke)
    #undef RESOLVE

    return p_domain_get != NULL;
}

void *IL2CPP_Domain(void) {
    if (!p_domain_get) return NULL;
    static void *dom = NULL;
    if (!dom) dom = p_domain_get();
    return dom;
}

bool IL2CPP_IsReady(void) {
    return IL2CPP_Domain() != NULL;
}

static void BuildImageList(void) {
    if (!gImages.empty()) return;
    void *dom = IL2CPP_Domain();
    if (!dom || !p_domain_get_assemblies || !p_assembly_get_image) return;

    size_t count = 0;
    void **asms = p_domain_get_assemblies(dom, &count);
    if (!asms) return;

    for (size_t i = 0; i < count; i++) {
        void *img = p_assembly_get_image(asms[i]);
        if (img) gImages.push_back(img);
    }
}

void *IL2CPP_Class(const char *ns, const char *name) {
    if (!p_class_from_name) return NULL;
    BuildImageList();
    for (void *img : gImages) {
        void *klass = p_class_from_name(img, ns, name);
        if (klass) return klass;
    }
    return NULL;
}

uintptr_t IL2CPP_FieldOffset(void *klass, const char *field) {
    if (!klass || !field || !p_class_get_field_from_name || !p_field_get_offset) return 0;
    void *f = p_class_get_field_from_name(klass, field);
    if (!f) return 0;
    return p_field_get_offset(f);
}

// MethodInfo->methodPointer is at offset 0 (both 2019..2022 layouts start with a fn pointer)
void *IL2CPP_Method(void *klass, const char *name, int argc) {
    if (!klass || !name || !p_class_get_method_from_name) return NULL;
    void *mi = p_class_get_method_from_name(klass, name, argc);
    if (!mi) return NULL;
    return *(void **)mi;
}
