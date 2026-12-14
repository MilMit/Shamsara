#import "SHMRuntime.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import <objc/message.h>
#import <mach-o/dyld.h>

static char SHMType(const char *encoding) {
    if (!encoding) return '\0';
    while (*encoding && strchr("rnNoORV", *encoding)) encoding++;
    return *encoding;
}
BOOL SHMMethodAvailable(Class cls, SEL selector, char result, const char *arguments) {
    Method method = cls ? class_getInstanceMethod(cls, selector) : NULL;
    if (!method || method_getNumberOfArguments(method) != strlen(arguments) + 2) return NO;
    char *type = method_copyReturnType(method);
    BOOL matches = SHMType(type) == result;
    free(type);
    for (NSUInteger index = 0; matches && arguments[index]; index++) {
        type = method_copyArgumentType(method, (unsigned int)index + 2);
        matches = SHMType(type) == arguments[index];
        free(type);
    }
    return matches;
}
id SHMObjectIvar(id object, const char *name) {
    if (!object) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    const char *type = ivar ? ivar_getTypeEncoding(ivar) : NULL;
    return type && type[0] == '@' ? object_getIvar(object, ivar) : nil;
}
id SHMGetter(id object, SEL selector) {
    if (!object || !SHMMethodAvailable(object_getClass(object), selector, '@', "")) return nil;
    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}
void SHMObserveDates(id object, SEL selector) {
    for (NSNotificationName name in @[SHMPreferencesChanged, NSCalendarDayChangedNotification,
        NSSystemTimeZoneDidChangeNotification, UIApplicationSignificantTimeChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:object selector:selector name:name object:nil];
    }
}
BOOL SHMConflictingTweak(NSString *module) {
    static NSDictionary *conflicts;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        conflicts = @{
            @"lock": @[@"jellyfish", @"jellyfish12"],
            @"status": @[@"zeppelin", @"moveable12"],
            @"notifications": @[@"axon"],
            @"control": @[@"powerselector"]
        };
    });
    NSArray *names = conflicts[module];
    if (!names.count) return NO;
    static uint32_t previousCount = 0;
    static NSSet *loadedNames;
    @synchronized(conflicts) {
        uint32_t count = _dyld_image_count();
        if (previousCount != count || !loadedNames) {
            NSMutableSet *images = [NSMutableSet set];
            for (uint32_t index = 0; index < count; index++) {
                const char *path = _dyld_get_image_name(index);
                if (!path) continue;
                NSString *file = [NSString stringWithUTF8String:path];
                if (![file containsString:@"/DynamicLibraries/"] && ![file containsString:@"/TweakInject/"]) continue;
                [images addObject:file.lastPathComponent.stringByDeletingPathExtension.lowercaseString];
            }
            loadedNames = [images copy];
            previousCount = count;
        }
        for (NSString *name in names) {
            if ([loadedNames containsObject:name]) return YES;
        }
    }
    return NO;
}
