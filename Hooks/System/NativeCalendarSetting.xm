%config(generator=internal)

#import <UIKit/UIKit.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <objc/runtime.h>

@interface ISInternationalCalendarController : PSListController
@end

static NSString *const SHMCalendarSpecifierID = @"org.shamsara.native-persian-calendar";

static BOOL SHMShowNativeCalendarOption(void) {
    NSString *directory = @"/var/mobile/Library/Preferences";
    if ([NSFileManager.defaultManager fileExistsAtPath:
        [directory stringByAppendingPathComponent:@"org.shamsara.calendar.disabled"]]) return NO;
    if ([NSCalendar.currentCalendar.calendarIdentifier isEqualToString:NSCalendarIdentifierPersian]) return YES;
    NSDictionary *settings = [NSDictionary dictionaryWithContentsOfFile:
        [directory stringByAppendingPathComponent:@"org.shamsara.calendar.plist"]];
    id enabled = settings[@"enabled"];
    id nativeOption = settings[@"nativeCalendarOption"];
    return [enabled isKindOfClass:NSNumber.class] && [enabled boolValue] &&
        [nativeOption isKindOfClass:NSNumber.class] && [nativeOption boolValue];
}

%group NativeCalendar
%hook ISInternationalCalendarController
- (NSArray *)specifiers {
    NSArray *original = %orig;
    if (![original isKindOfClass:NSMutableArray.class]) return original;
    NSMutableArray *specifiers = (NSMutableArray *)original;
    BOOL show = SHMShowNativeCalendarOption();
    NSUInteger insertionIndex = NSNotFound;
    PSSpecifier *existing = nil;
    NSUInteger index = 0;
    for (PSSpecifier *specifier in specifiers) {
        id value = [specifier propertyForKey:@"value"];
        if ([value isEqual:NSCalendarIdentifierPersian]) {
            if ([[specifier propertyForKey:@"id"] isEqual:SHMCalendarSpecifierID]) existing = specifier;
            else return specifiers;
        }
        if ([value isEqual:NSCalendarIdentifierGregorian] || [value isEqual:NSCalendarIdentifierJapanese] ||
            [value isEqual:NSCalendarIdentifierBuddhist]) insertionIndex = index + 1;
        index++;
    }
    if (!show && existing) {
        [specifiers removeObjectIdenticalTo:existing];
    } else if (show && !existing && insertionIndex != NSNotFound) {
        PSSpecifier *persian = [PSSpecifier preferenceSpecifierNamed:@"Persian (هجری شمسی)"
            target:self set:NULL get:NULL detail:NSClassFromString(@"ISInternationalCalendarController")
            cell:PSListItemCell edit:Nil];
        if (!persian) return specifiers;
        [persian setProperty:NSCalendarIdentifierPersian forKey:@"value"];
        [persian setProperty:SHMCalendarSpecifierID forKey:@"id"];
        [specifiers insertObject:persian atIndex:insertionIndex];
    }
    return specifiers;
}
%end
%end

static void SHMInstallNativeCalendar(void) {
    static BOOL installed;
    if (installed) return;
    Class cls = NSClassFromString(@"ISInternationalCalendarController");
    Class representation = NSClassFromString(@"ISInternationalLocaleRepresentation");
    Method list = cls ? class_getInstanceMethod(cls, @selector(specifiers)) : NULL;
    Method selection = cls ? class_getInstanceMethod(cls, @selector(tableView:didSelectRowAtIndexPath:)) : NULL;
    if (!list || !selection || ![cls isSubclassOfClass:PSListController.class] ||
        method_getNumberOfArguments(list) != 2 || method_getNumberOfArguments(selection) != 4 ||
        !representation || !class_getInstanceMethod(representation, @selector(setCalendarIdentifier:))) return;
    char result[8];
    method_getReturnType(list, result, sizeof(result));
    if (result[0] != '@') return;
    installed = YES;
    %init(NativeCalendar);
    NSLog(@"[Shamsara] Native Calendar picker available");
}
%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.Preferences"] ||
            NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12) return;
        [NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil
            queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) { SHMInstallNativeCalendar(); }];
        dispatch_async(dispatch_get_main_queue(), ^{ SHMInstallNativeCalendar(); });
    }
}
