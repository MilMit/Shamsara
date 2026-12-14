#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString *const SHMPreferencesPath;
FOUNDATION_EXPORT NSString *const SHMEmergencyPath;
FOUNDATION_EXPORT NSString *const SHMPreferencesChanged;

@interface SHMPreferences : NSObject
+ (NSDictionary *)defaults;
+ (NSDictionary *)validatedSettings:(id)settings;
+ (NSDictionary *)settings;
+ (NSDictionary *)settingsForModule:(NSString *)module;
+ (BOOL)isEnabledForModule:(NSString *)module;
+ (BOOL)save:(NSDictionary *)settings error:(NSError **)error;
+ (BOOL)setEmergency:(BOOL)enabled error:(NSError **)error;
+ (BOOL)emergencyEnabled;
+ (void)invalidate;
@end
