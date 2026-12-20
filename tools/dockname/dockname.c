/* SeventySeven — nombre en el Dock para motores Wine sin el parche 0002.
 * Se carga con DYLD_INSERT_LIBRARIES y pone como nombre del proceso el valor de
 * S77_DOCK_NAME (macOS solo deja que cada proceso cambie su propio nombre).
 * LGPL-2.1, como el resto del motor. */
#include <CoreFoundation/CoreFoundation.h>
#include <dispatch/dispatch.h>
#include <stdlib.h>

typedef CFTypeRef (*get_asn_fn)(void);
typedef OSStatus (*set_item_fn)(int, CFTypeRef, CFStringRef, CFTypeRef, CFDictionaryRef *);

static CFStringRef name;
static get_asn_fn get_asn;
static set_item_fn set_item;
static CFStringRef key;
static int ticks;

static void apply(void *ctx)
{
    (void)ctx;
    CFTypeRef asn = get_asn();
    if (asn) set_item(-2, asn, key, name, NULL);
    /* La app se registra en el Dock más tarde y puede volver a ponerse "wine": repetir */
    ticks++;
    dispatch_after_f(dispatch_time(DISPATCH_TIME_NOW, (ticks < 60 ? 2 : 30) * NSEC_PER_SEC),
                     dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), NULL, apply);
}

__attribute__((constructor)) static void s77_dockname_init(void)
{
    const char *n = getenv("S77_DOCK_NAME");
    if (!n || !*n) return;
    CFBundleRef ls = CFBundleGetBundleWithIdentifier(CFSTR("com.apple.LaunchServices"));
    if (!ls) return;
    get_asn = (get_asn_fn)CFBundleGetFunctionPointerForName(ls, CFSTR("_LSGetCurrentApplicationASN"));
    set_item = (set_item_fn)CFBundleGetFunctionPointerForName(ls, CFSTR("_LSSetApplicationInformationItem"));
    CFStringRef *k = (CFStringRef *)CFBundleGetDataPointerForName(ls, CFSTR("_kLSDisplayNameKey"));
    if (!get_asn || !set_item || !k || !*k) return;
    key = *k;
    name = CFStringCreateWithCString(NULL, n, kCFStringEncodingUTF8);
    dispatch_async_f(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), NULL, apply);
}
