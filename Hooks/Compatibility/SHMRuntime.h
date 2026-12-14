#import <UIKit/UIKit.h>
#import <objc/runtime.h>

FOUNDATION_EXPORT BOOL SHMMethodAvailable(Class cls, SEL selector, char result, const char *arguments);
FOUNDATION_EXPORT id SHMObjectIvar(id object, const char *name);
FOUNDATION_EXPORT id SHMGetter(id object, SEL selector);
FOUNDATION_EXPORT void SHMObserveDates(id object, SEL selector);
FOUNDATION_EXPORT BOOL SHMConflictingTweak(NSString *module);
