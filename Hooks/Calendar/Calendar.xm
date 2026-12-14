%config(generator=internal)

#import <UIKit/UIKit.h>
#import "../Compatibility/SHMRuntime.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../UI/CalendarView/SHMCalendarView.h"

@interface RootNavigationController : UINavigationController
- (void)shamsara_openCalendar:(id)sender;
@end

static char SHMButtonKey;
static char SHMPromptKey;
static char SHMUpdatingKey;
static char SHMRootObservedKey;

static void SHMUpdateCalendarPresentation(RootNavigationController *controller, UIViewController *shown) {
    if (!shown || shown.navigationController != controller ||
        objc_getAssociatedObject(shown, &SHMUpdatingKey)) return;
    objc_setAssociatedObject(shown, &SHMUpdatingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UINavigationItem *item = shown.navigationItem;
    UIBarButtonItem *button = objc_getAssociatedObject(shown, &SHMButtonKey);
    NSString *ownedPrompt = objc_getAssociatedObject(shown, &SHMPromptKey);
    BOOL enabled = [SHMPreferences isEnabledForModule:@"calendar"];
    NSDictionary *settings = [SHMPreferences settingsForModule:@"calendar"];
    if (enabled && (!item.prompt.length || [item.prompt isEqualToString:ownedPrompt])) {
        NSDate *now = NSDate.date;
        NSString *date = SHMFormattedDate(now, now, settings, NO);
        if (date.length) {
            NSString *prompt = [NSString stringWithFormat:@"%@ · %@",
                SHMLocal(@"Today", settings[@"language"]), [date stringByReplacingOccurrencesOfString:@"\n" withString:@" | "]];
            if (![item.prompt isEqualToString:prompt]) item.prompt = prompt;
            objc_setAssociatedObject(shown, &SHMPromptKey, prompt, OBJC_ASSOCIATION_COPY_NONATOMIC);
        }
    } else if (ownedPrompt && [item.prompt isEqualToString:ownedPrompt]) {
        item.prompt = nil;
        objc_setAssociatedObject(shown, &SHMPromptKey, nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }

    NSArray *currentRight = item.rightBarButtonItems ?: @[];
    NSArray *currentToolbar = shown.toolbarItems ?: @[];
    NSMutableArray *right = [currentRight mutableCopy];
    NSMutableArray *toolbar = [currentToolbar mutableCopy];
    if (button) {
        [right removeObjectIdenticalTo:button];
        [toolbar removeObjectIdenticalTo:button];
    }
    if (enabled && (right.count <= 1 || (!controller.isToolbarHidden && toolbar.count))) {
        if (!button) {
            button = [[UIBarButtonItem alloc] initWithTitle:@"☀" style:UIBarButtonItemStylePlain
                target:controller action:@selector(shamsara_openCalendar:)];
            objc_setAssociatedObject(shown, &SHMButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        button.accessibilityLabel = SHMLocal(@"Open Persian calendar", settings[@"language"]);
        if (right.count <= 1) [right addObject:button];
        else [toolbar addObject:button];
    }
    if (![right isEqualToArray:currentRight]) item.rightBarButtonItems = [right copy];
    if (![toolbar isEqualToArray:currentToolbar]) shown.toolbarItems = [toolbar copy];
    objc_setAssociatedObject(shown, &SHMUpdatingKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%group Calendar
%hook RootNavigationController
- (void)updateNavigationBarButtonItemsWithViewController:(UIViewController *)controller {
    %orig;
    SHMUpdateCalendarPresentation(self, controller);
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (!objc_getAssociatedObject(self, &SHMRootObservedKey)) {
        objc_setAssociatedObject(self, &SHMRootObservedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SHMObserveDates(self, @selector(shamsara_preferencesChanged:));
    }
    SHMUpdateCalendarPresentation(self, self.topViewController);
}
%new
- (void)shamsara_preferencesChanged:(NSNotification *)note {
    SHMUpdateCalendarPresentation(self, self.topViewController);
}
%new
- (void)shamsara_openCalendar:(id)sender {
    if (![SHMPreferences isEnabledForModule:@"calendar"] || self.presentedViewController) return;
    SHMCalendarView *calendar = [[SHMCalendarView alloc] initWithSettings:[SHMPreferences settingsForModule:@"calendar"] allowEvents:YES];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:calendar] animated:YES completion:nil];
}
%end
%end

static BOOL SHMInstallCalendarHook(void) {
    static BOOL installed;
    if (installed) return YES;
    Class cls = NSClassFromString(@"RootNavigationController");
    if (cls && [cls isSubclassOfClass:UINavigationController.class] &&
        SHMMethodAvailable(cls, @selector(updateNavigationBarButtonItemsWithViewController:), 'v', "@") &&
        SHMMethodAvailable(cls, @selector(viewDidAppear:), 'v', "B")) {
        installed = YES;
        %init(Calendar);
    }
    return installed;
}
%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.mobilecal"] ||
            NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12 || SHMPreferences.emergencyEnabled) return;
        SHMInstallCalendarHook();
        dispatch_async(dispatch_get_main_queue(), ^{
            BOOL hooked = SHMInstallCalendarHook();
            NSLog(@"[ShamsaraCalendar] hook=%@ master=%@ module=%@", hooked ? @"ready" : @"unavailable",
                  [SHMPreferences.settings[@"enabled"] boolValue] ? @"on" : @"off",
                  [SHMPreferences isEnabledForModule:@"calendar"] ? @"on" : @"off");
        });
    }
}
