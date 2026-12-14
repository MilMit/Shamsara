#import "SHMPreferences.h"
#import "../Formatting/SHMFormat.h"
#import <CoreFoundation/CoreFoundation.h>
#import <sys/stat.h>

NSString *const SHMPreferencesPath = @"/var/mobile/Library/Preferences/org.shamsara.calendar.plist";
NSString *const SHMEmergencyPath = @"/var/mobile/Library/Preferences/org.shamsara.calendar.disabled";
NSString *const SHMPreferencesChanged = @"org.shamsara.calendar.changed";

static NSDictionary *SHMSnapshot;
static BOOL SHMEmergency;

static void SHMNotifyChanges(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)SHMPreferencesChanged, NULL, NULL, YES);
}
static void SHMPreferencesCallback(CFNotificationCenterRef center, void *observer, CFStringRef name,
                                   const void *object, CFDictionaryRef userInfo) {
    [SHMPreferences invalidate];
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:SHMPreferencesChanged object:nil];
    });
}

@implementation SHMPreferences
+ (void)initialize {
    if (self != SHMPreferences.class) return;
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, SHMPreferencesCallback,
        (__bridge CFStringRef)SHMPreferencesChanged, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
}
+ (NSDictionary *)defaults {
    return @{@"schema": @1, @"enabled": @NO, @"mode": @(SHMCalendarPersian), @"language": @"fa",
        @"digits": @(SHMDigitsPersian), @"firstWeekday": @7, @"weekend": @[@6], @"tehran": @NO,
        @"separator": @"/", @"dateFormat": @"{weekday}، {d} {month} {yyyy}", @"time24": @YES,
        @"fontSize": @0, @"alignment": @0, @"color": @"", @"compact": @NO, @"dualStacked": @NO,
        @"showWeekday": @NO, @"holidays": @YES, @"nativeCalendarOption": @NO,
        @"categories": @{@"official": @YES, @"national": @YES, @"cultural": @YES, @"religious": @NO, @"personal": @YES},
        @"modules": @{@"lock": @YES, @"status": @NO, @"notifications": @NO, @"today": @NO,
                     @"control": @NO, @"calendar": @NO, @"safari": @NO, @"reminders": @NO,
                     @"messages": @NO, @"phone": @NO, @"photos": @NO, @"files": @NO}, @"moduleOptions": @{}, @"applications": @{},
        @"allow": @[], @"deny": @[]};
}
+ (NSDictionary *)validatedSettings:(id)input {
    NSDictionary *defaults = self.defaults;
    if (![input isKindOfClass:NSDictionary.class]) return defaults;
    NSMutableDictionary *settings = [defaults mutableCopy];
    NSNumber *schema = input[@"schema"];
    if (schema && (![schema isKindOfClass:NSNumber.class] || schema.integerValue < 0 || schema.integerValue > 1)) return defaults;
    for (NSString *key in @[@"enabled",@"tehran",@"time24",@"compact",@"dualStacked",@"showWeekday",@"holidays",@"nativeCalendarOption"]) {
        if ([input[key] isKindOfClass:NSNumber.class]) settings[key] = @([input[key] boolValue]);
    }
    NSDictionary *limits = @{@"mode": @[@0,@6], @"digits": @[@0,@2], @"firstWeekday": @[@1,@7],
                             @"fontSize": @[@0,@32], @"alignment": @[@0,@3]};
    for (NSString *key in limits) {
        id value = input[key];
        NSArray *range = limits[key];
        if ([value isKindOfClass:NSNumber.class] && [value doubleValue] == [value integerValue] &&
            [value compare:range[0]] != NSOrderedAscending && [value compare:range[1]] != NSOrderedDescending) settings[key] = value;
    }
    if ([@[@"en", @"fa"] containsObject:input[@"language"] ?: @""]) settings[@"language"] = input[@"language"];
    NSString *separator = input[@"separator"];
    if ([separator isKindOfClass:NSString.class] && separator.length && separator.length <= 5 &&
        [separator rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location == NSNotFound) settings[@"separator"] = separator;
    if (SHMValidPattern(input[@"dateFormat"])) settings[@"dateFormat"] = input[@"dateFormat"];
    NSString *color = input[@"color"];
    if ([color isKindOfClass:NSString.class] && color.length == 6 &&
        [color rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet]].location == NSNotFound) settings[@"color"] = color;
    for (NSString *key in @[@"modules", @"categories"]) {
        if (![input[key] isKindOfClass:NSDictionary.class]) continue;
        NSMutableDictionary *values = [defaults[key] mutableCopy];
        for (NSString *name in defaults[key]) {
            if ([input[key][name] isKindOfClass:NSNumber.class]) values[name] = @([input[key][name] boolValue]);
        }
        settings[key] = [values copy];
    }
    if (!schema && [input[@"lockScreen"] isKindOfClass:NSNumber.class] && !input[@"modules"]) {
        NSMutableDictionary *modules = [settings[@"modules"] mutableCopy];
        modules[@"lock"] = @([input[@"lockScreen"] boolValue]);
        settings[@"modules"] = [modules copy];
    }
    NSMutableArray *weekend = [NSMutableArray array];
    if ([input[@"weekend"] isKindOfClass:NSArray.class] && [input[@"weekend"] count] <= 7) {
        for (id value in input[@"weekend"]) {
            if ([value isKindOfClass:NSNumber.class] && [value integerValue] >= 1 && [value integerValue] <= 7 &&
                [value doubleValue] == [value integerValue] && ![weekend containsObject:value]) [weekend addObject:value];
        }
        settings[@"weekend"] = [weekend copy];
    }
    for (NSString *key in @[@"allow", @"deny"]) {
        id list = input[key];
        if (![list isKindOfClass:NSArray.class] || [list count] > 256) continue;
        NSMutableOrderedSet *identifiers = [NSMutableOrderedSet orderedSet];
        for (id value in list) {
            if ([value isKindOfClass:NSString.class] && [value length] && [value length] <= 160)
                [identifiers addObject:value];
        }
        settings[key] = identifiers.array;
    }
    for (NSString *key in @[@"moduleOptions", @"applications"]) {
        id overrides = input[key];
        if (![overrides isKindOfClass:NSDictionary.class] || [overrides count] > 256) continue;
        NSMutableDictionary *clean = [NSMutableDictionary dictionary];
        [overrides enumerateKeysAndObjectsUsingBlock:^(id name, id options, BOOL *stop) {
            if (![name isKindOfClass:NSString.class] || [name length] > 160 ||
                ![options isKindOfClass:NSDictionary.class]) return;
            if ([key isEqual:@"moduleOptions"] && !defaults[@"modules"][name]) return;
            NSMutableDictionary *entry = [NSMutableDictionary dictionary];
            for (NSString *field in @[@"mode", @"digits", @"enabled"]) {
                NSNumber *value = options[field];
                if (![value isKindOfClass:NSNumber.class] || value.doubleValue != value.integerValue) continue;
                if ([field isEqual:@"mode"] && (value.integerValue < 0 || value.integerValue > 6 ||
                                               value.integerValue == SHMCalendarPerApplication)) continue;
                if ([field isEqual:@"digits"] && (value.integerValue < 0 || value.integerValue > 2)) continue;
                entry[field] = [field isEqual:@"enabled"] ? @(value.boolValue) : value;
            }
            clean[name] = [entry copy];
        }];
        settings[key] = [clean copy];
    }
    return [settings copy];
}
+ (void)invalidate {
    @synchronized(self) { SHMSnapshot = nil; }
}
+ (NSDictionary *)settings {
    @synchronized(self) {
        if (!SHMSnapshot) {
            SHMEmergency = [NSFileManager.defaultManager fileExistsAtPath:SHMEmergencyPath];
            NSDictionary *raw = [NSDictionary dictionaryWithContentsOfFile:SHMPreferencesPath];
            SHMSnapshot = [self validatedSettings:raw];
        }
        return SHMSnapshot;
    }
}
+ (BOOL)emergencyEnabled {
    @synchronized(self) {
        [self settings];
        return SHMEmergency;
    }
}
+ (NSString *)bundleForModule:(NSString *)module {
    if ([module isEqual:@"calendar"]) return @"com.apple.mobilecal";
    if ([module isEqual:@"safari"]) return @"com.apple.mobilesafari";
    if ([module isEqual:@"reminders"]) return @"com.apple.reminders";
    if ([module isEqual:@"messages"]) return @"com.apple.MobileSMS";
    if ([module isEqual:@"phone"]) return @"com.apple.mobilephone";
    if ([module isEqual:@"photos"]) return @"com.apple.mobileslideshow";
    if ([module isEqual:@"files"]) return @"com.apple.DocumentsApp";
    return nil;
}
+ (NSDictionary *)settingsForModule:(NSString *)module {
    NSDictionary *settings = self.settings;
    NSMutableDictionary *resolved = [settings mutableCopy];
    if ([settings[@"mode"] integerValue] == SHMCalendarPerApplication) resolved[@"mode"] = @(SHMCalendarOriginal);
    [resolved addEntriesFromDictionary:settings[@"moduleOptions"][module] ?: @{}];
    NSString *bundle = [self bundleForModule:module];
    if (bundle && [settings[@"mode"] integerValue] == SHMCalendarPerApplication) {
        NSDictionary *options = settings[@"applications"][bundle];
        [resolved addEntriesFromDictionary:options ?: @{}];
    }
    return [resolved copy];
}
+ (BOOL)isEnabledForModule:(NSString *)module {
    NSDictionary *settings = self.settings;
    if (self.emergencyEnabled || ![settings[@"enabled"] boolValue] || ![settings[@"modules"][module] boolValue]) return NO;
    NSString *bundle = [self bundleForModule:module];
    if (bundle && ([settings[@"deny"] containsObject:bundle] ||
                   ([settings[@"allow"] count] && ![settings[@"allow"] containsObject:bundle]))) return NO;
    NSDictionary *resolved = [self settingsForModule:module];
    return [resolved[@"enabled"] boolValue] && [resolved[@"mode"] integerValue] != SHMCalendarOriginal;
}
+ (BOOL)save:(NSDictionary *)settings error:(NSError **)error {
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:[self validatedSettings:settings]
        format:NSPropertyListBinaryFormat_v1_0 options:0 error:error];
    if (!data || ![data writeToFile:SHMPreferencesPath options:NSDataWritingAtomic error:error]) return NO;
    [self invalidate];
    SHMNotifyChanges();
    return YES;
}
+ (BOOL)setEmergency:(BOOL)enabled error:(NSError **)error {
    if (enabled) {
        if (![[NSData data] writeToFile:SHMEmergencyPath options:NSDataWritingAtomic error:error]) return NO;
    } else if ([NSFileManager.defaultManager fileExistsAtPath:SHMEmergencyPath] &&
               ![NSFileManager.defaultManager removeItemAtPath:SHMEmergencyPath error:error]) return NO;
    [self invalidate];
    SHMNotifyChanges();
    return YES;
}
@end
