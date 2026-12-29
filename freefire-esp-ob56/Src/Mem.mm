#import "Mem.h"
#import <mach/mach.h>
#import <string.h>

// iOS SDK ما فيهش mach/mach_vm.h — الهيدر ديالو كيبقى غير #error "mach_vm.h unsupported."
// الـ vm_* functions كاينين فـ libsystem_kernel (exported)، فكنعلنوهم هنا يدوياً.
extern "C" {
extern vm_size_t vm_page_size;

kern_return_t vm_read_overwrite(vm_map_t target_task,
                                vm_address_t address,
                                vm_size_t size,
                                vm_address_t data,
                                vm_size_t *outsize);

kern_return_t vm_write(vm_map_t target_task,
                       vm_address_t address,
                       vm_offset_t data,
                       mach_msg_type_number_t dataCnt);

kern_return_t vm_protect(vm_map_t target_task,
                         vm_address_t address,
                         vm_size_t size,
                         boolean_t set_maximum,
                         vm_prot_t new_protection);
}

bool MemRead(uintptr_t addr, void *out, size_t len) {
    if (!addr || !out || !len) return false;
    vm_size_t got = 0;
    kern_return_t kr = vm_read_overwrite(mach_task_self(),
                                         (vm_address_t)addr,
                                         (vm_size_t)len,
                                         (vm_address_t)out,
                                         &got);
    return kr == KERN_SUCCESS && got == len;
}

bool MemWrite(uintptr_t addr, const void *in, size_t len) {
    if (!addr || !in || !len) return false;

    vm_size_t pageSize = vm_page_size ? vm_page_size : 0x4000;
    vm_address_t page = (vm_address_t)(addr & ~(uintptr_t)(pageSize - 1));
    vm_size_t span = (vm_size_t)((addr - page) + len);

    vm_protect(mach_task_self(), page, span, false,
               VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);

    kern_return_t kr = vm_write(mach_task_self(),
                                (vm_address_t)addr,
                                (vm_offset_t)in,
                                (mach_msg_type_number_t)len);
    return kr == KERN_SUCCESS;
}
