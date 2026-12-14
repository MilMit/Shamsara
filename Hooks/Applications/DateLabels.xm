%config(generator=internal)

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import "../Compatibility/SHMRuntime.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Core/Calendar/SHMDateParser.h"
#import "../../UI/PhotoDay/SHMPhotoDayViewController.h"
#import "SHMDateConvertActivity.h"
#import <math.h>

@interface UIDateLabel : UILabel
@end
@interface CKConversationListCell : UITableViewCell
@end
@interface MPRecentsTableViewCell : UITableViewCell
@end
@interface PUPhotoBrowserTitleViewController : UIViewController
@end
@interface PUPhotosSectionHeaderView : UICollectionReusableView
@end
@interface DOCItemInfoViewController : UIViewController
@end
@interface PhotosApplication : NSObject
- (void)applicationOpenURL:(NSURL *)url;
@end

static char SHMDateLabelModuleKey;
static char SHMPhotoCalendarButtonKey;
static char SHMMessageDateButtonKey;
static char SHMMessageDateValueKey;
static char SHMMessageTextValueKey;

static NSDate *SHMDateFromPhotoDayURL(NSURL *url) {
    if (![url.scheme isEqualToString:@"photos-redirect"] || ![url.host isEqualToString:@"shamsara-day"]) return nil;
    NSURLComponents *components = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    NSString *value = nil;
    for (NSURLQueryItem *item in components.queryItems) if ([item.name isEqual:@"date"]) { value = item.value; break; }
    if (!value.length || value.length > 16) return nil;
    NSCharacterSet *digits = [NSCharacterSet characterSetWithCharactersInString:@"0123456789.-"];
    if ([value rangeOfCharacterFromSet:digits.invertedSet].location != NSNotFound) return nil;
    NSScanner *scanner = [NSScanner scannerWithString:value];
    double seconds = 0;
    if (![scanner scanDouble:&seconds] || !scanner.isAtEnd || !isfinite(seconds) || seconds < -6311390400.0 || seconds > 15778608000.0) return nil;
    return [NSDate dateWithTimeIntervalSinceReferenceDate:seconds];
}
static void SHMAddPhotoCalendarButton(PUPhotoBrowserTitleViewController *controller) {
    if (![SHMPreferences isEnabledForModule:@"photos"] || !controller.navigationController) return;
    NSDate *date = SHMGetter(controller, @selector(creationDate));
    if (![date isKindOfClass:NSDate.class]) return;
    UIBarButtonItem *button = objc_getAssociatedObject(controller, &SHMPhotoCalendarButtonKey);
    if (!button) {
        button = [[UIBarButtonItem alloc] initWithTitle:@"☼" style:UIBarButtonItemStylePlain
            target:controller action:@selector(shamsara_openCalendarForPhotoDate:)];
        button.accessibilityLabel = SHMLocal(@"Open this day in Calendar", SHMPreferences.settings[@"language"]);
        objc_setAssociatedObject(controller, &SHMPhotoCalendarButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSArray *current = controller.navigationItem.rightBarButtonItems ?: @[];
    if (![current containsObject:button] && current.count < 2) controller.navigationItem.rightBarButtonItems = [current arrayByAddingObject:button];
}

static void SHMTagDateLabel(id label, NSString *module, BOOL refresh) {
    if (![label isKindOfClass:NSClassFromString(@"UIDateLabel")] ||
        objc_getAssociatedObject(label, &SHMDateLabelModuleKey)) return;
    objc_setAssociatedObject(label, &SHMDateLabelModuleKey, module, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SEL update = @selector(_didUpdateDate);
    if (refresh && SHMMethodAvailable(object_getClass(label), update, 'v', "")) {
        ((void (*)(id, SEL))objc_msgSend)(label, update);
    }
}
static NSString *SHMDateForApp(NSDate *date, NSString *module, BOOL compact) {
    if (![date isKindOfClass:NSDate.class] || ![SHMPreferences isEnabledForModule:module]) return nil;
    NSDictionary *settings = [SHMPreferences settingsForModule:module];
    return SHMFormattedDate(date, NSDate.date, settings, compact);
}
static void SHMUpdateMessageDateButton(UITextView *view) {
    UIButton *button = objc_getAssociatedObject(view, &SHMMessageDateButtonKey);
    NSString *text = view.text;
    if (!view.window || view.isEditable || ![SHMPreferences isEnabledForModule:@"messages"] ||
        !text.length || text.length > 512) {
        [button removeFromSuperview];
        objc_setAssociatedObject(view, &SHMMessageDateButtonKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &SHMMessageDateValueKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &SHMMessageTextValueKey, nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
        return;
    }
    NSString *last = objc_getAssociatedObject(view, &SHMMessageTextValueKey);
    NSDate *date = objc_getAssociatedObject(view, &SHMMessageDateValueKey);
    if (![last isEqualToString:text]) {
        date = SHMDateFromText(text, NSDate.date, SHMDisplayZone([SHMPreferences settingsForModule:@"messages"]));
        objc_setAssociatedObject(view, &SHMMessageTextValueKey, text, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(view, &SHMMessageDateValueKey, date, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!date) {
        [button removeFromSuperview];
        objc_setAssociatedObject(view, &SHMMessageDateButtonKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (!button) {
        button = [UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:@"☼" forState:UIControlStateNormal];
        button.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.88];
        button.layer.cornerRadius = 15;
        button.layer.shadowColor = UIColor.blackColor.CGColor;
        button.layer.shadowOpacity = 0.18;
        button.layer.shadowRadius = 2;
        button.layer.shadowOffset = CGSizeMake(0, 1);
        button.accessibilityLabel = SHMLocal(@"Open date in Persian calendar", SHMPreferences.settings[@"language"]);
        [button addTarget:view action:@selector(shamsara_openDetectedMessageDate:) forControlEvents:UIControlEventTouchUpInside];
        objc_setAssociatedObject(view, &SHMMessageDateButtonKey, button, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [view addSubview:button];
    }
    CGFloat side = 30;
    button.frame = CGRectMake(MAX(0, CGRectGetWidth(view.bounds) - side - 4), MAX(0, CGRectGetHeight(view.bounds) - side - 4), side, side);
}

%group ScopedDateLabel
%hook UIDateLabel
- (NSString *)_dateString {
    NSString *original = %orig;
    NSString *module = objc_getAssociatedObject(self, &SHMDateLabelModuleKey);
    if (!module || !original.length || ![SHMPreferences isEnabledForModule:module]) return original;
    NSDate *date = SHMGetter(self, @selector(date));
    if (![date isKindOfClass:NSDate.class]) return original;
    NSDictionary *settings = [SHMPreferences settingsForModule:module];
    NSDate *now = NSDate.date;
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone = SHMDisplayZone(settings);
    if ([calendar isDate:date inSameDayAsDate:now]) return SHMFormattedTime(date, settings);
    return SHMFormattedDate(date, now, settings, YES) ?: original;
}
%end
%end

%group MessagesDates
%hook UITextView
- (void)layoutSubviews {
    %orig;
    SHMUpdateMessageDateButton(self);
}
%new
- (void)shamsara_openDetectedMessageDate:(id)sender {
    NSDate *date = objc_getAssociatedObject(self, &SHMMessageDateValueKey);
    if (![date isKindOfClass:NSDate.class]) return;
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"calshow:%.0f", date.timeIntervalSinceReferenceDate]];
    if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
}
%end
%hook CKConversationListCell
- (void)updateContentsForConversation:(id)conversation fastPreview:(BOOL)fastPreview {
    SHMTagDateLabel(SHMObjectIvar(self, "_dateLabel"), @"messages", NO);
    %orig;
    SHMTagDateLabel(SHMObjectIvar(self, "_dateLabel"), @"messages", YES);
}
%end
%end

%group PhoneDates
%hook MPRecentsTableViewCell
- (void)setItem:(id)item {
    SHMTagDateLabel(SHMGetter(self, @selector(callerDateLabel)), @"phone", NO);
    %orig;
    SHMTagDateLabel(SHMGetter(self, @selector(callerDateLabel)), @"phone", YES);
}
%end
%end

%group PhotoDates
%hook PUPhotoBrowserTitleViewController
- (void)_setDayDescription:(NSString *)description {
    NSString *preferred = description.length ? SHMDateForApp(SHMGetter(self, @selector(creationDate)), @"photos", NO) : nil;
    %orig(preferred ?: description);
    dispatch_async(dispatch_get_main_queue(), ^{ SHMAddPhotoCalendarButton(self); });
}
%new
- (void)shamsara_openCalendarForPhotoDate:(id)sender {
    NSDate *date = SHMGetter(self, @selector(creationDate));
    if (![date isKindOfClass:NSDate.class]) return;
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"calshow:%.0f", date.timeIntervalSinceReferenceDate]];
    if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
}
%end
%end

%group PhotoDayRouter
%hook PhotosApplication
- (void)applicationOpenURL:(NSURL *)url {
    NSDate *date = SHMDateFromPhotoDayURL(url);
    if (date) { SHMShowPhotoDay(date); return; }
    %orig;
}
%end
%end

%group DateShare
%hook UIActivityViewController
- (instancetype)initWithActivityItems:(NSArray *)activityItems applicationActivities:(NSArray *)applicationActivities {
    return %orig(activityItems, SHMDateConvertActivities(applicationActivities));
}
%end
%end

%group PhotoHeaders
%hook PUPhotosSectionHeaderView
- (void)_updateDateLabel {
    %orig;
    if (![SHMPreferences isEnabledForModule:@"photos"]) return;
    UILabel *label = SHMObjectIvar(self, "_dateLabel");
    NSDate *start = SHMGetter(self, @selector(sectionStartDate));
    NSDate *end = SHMGetter(self, @selector(sectionEndDate));
    if (![label isKindOfClass:UILabel.class] || !label.text.length ||
        ![start isKindOfClass:NSDate.class] || ![end isKindOfClass:NSDate.class]) return;
    NSDictionary *settings = [SHMPreferences settingsForModule:@"photos"];
    SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:SHMDisplayZone(settings) firstWeekday:7];
    BOOL range = ![calendar.gregorian isDate:start inSameDayAsDate:end];
    NSString *first = SHMDateForApp(start, @"photos", range);
    NSString *second = range ? SHMDateForApp(end, @"photos", YES) : nil;
    if (first.length) label.text = second.length ?
        [NSString stringWithFormat:@"\u2068%@\u2069 – \u2068%@\u2069", first, second] : first;
}
%end
%end

static void SHMFileDate(id controller, SEL labelSelector, id item, SEL dateSelector) {
    id label = SHMGetter(controller, labelSelector);
    NSArray *keys = SHMGetter(controller, @selector(labelLabels));
    NSArray *values = SHMGetter(controller, @selector(valueLabels));
    if (![keys isKindOfClass:NSArray.class] || ![values isKindOfClass:NSArray.class] || keys.count != values.count) return;
    NSUInteger index = [keys indexOfObjectIdenticalTo:label];
    if (index >= values.count || ![values[index] isKindOfClass:UILabel.class]) return;
    NSString *display = SHMDateForApp(SHMGetter(item, dateSelector), @"files", NO);
    UILabel *value = values[index];
    if (display.length && value.text.length) value.text = display;
}
%group FileDates
%hook DOCItemInfoViewController
- (void)updateAttributesWithItem:(id)item {
    %orig;
    if (![SHMPreferences isEnabledForModule:@"files"]) return;
    SHMFileDate(self, @selector(createdLabel), item, @selector(creationDate));
    SHMFileDate(self, @selector(modifiedLabel), item, @selector(contentModificationDate));
}
%end
%end

static BOOL SHMInstallVisibleDates(NSString *bundle) {
    static BOOL installed;
    if (installed) return YES;
    if ([bundle isEqualToString:@"com.apple.MobileSMS"] || [bundle isEqualToString:@"com.apple.mobilephone"]) {
        Class label = NSClassFromString(@"UIDateLabel");
        if (!SHMMethodAvailable(label, @selector(_dateString), '@', "") ||
            !SHMMethodAvailable(label, @selector(date), '@', "")) return NO;
        if ([bundle isEqualToString:@"com.apple.MobileSMS"]) {
            Class cell = NSClassFromString(@"CKConversationListCell");
            if (!cell || !class_getInstanceVariable(cell, "_dateLabel") ||
                !SHMMethodAvailable(cell, @selector(updateContentsForConversation:fastPreview:), 'v', "@B")) return NO;
            %init(MessagesDates);
        } else {
            Class cell = NSClassFromString(@"MPRecentsTableViewCell");
            if (!SHMMethodAvailable(cell, @selector(setItem:), 'v', "@") ||
                !SHMMethodAvailable(cell, @selector(callerDateLabel), '@', "")) return NO;
            %init(PhoneDates);
        }
        %init(ScopedDateLabel);
    } else if ([bundle isEqualToString:@"com.apple.mobileslideshow"]) {
        Class controller = NSClassFromString(@"PUPhotoBrowserTitleViewController");
        if (!SHMMethodAvailable(controller, @selector(_setDayDescription:), 'v', "@") ||
            !SHMMethodAvailable(controller, @selector(creationDate), '@', "")) return NO;
        %init(PhotoDates);
        Class app = NSClassFromString(@"PhotosApplication");
        if (SHMMethodAvailable(app, @selector(applicationOpenURL:), 'v', "@")) %init(PhotoDayRouter);
        Class header = NSClassFromString(@"PUPhotosSectionHeaderView");
        if (header && class_getInstanceVariable(header, "_dateLabel") &&
            SHMMethodAvailable(header, @selector(sectionStartDate), '@', "") &&
            SHMMethodAvailable(header, @selector(sectionEndDate), '@', "") &&
            SHMMethodAvailable(header, @selector(_updateDateLabel), 'v', "")) {
            %init(PhotoHeaders);
        }
    } else if ([bundle isEqualToString:@"com.apple.DocumentsApp"]) {
        Class controller = NSClassFromString(@"DOCItemInfoViewController");
        if (!SHMMethodAvailable(controller, @selector(updateAttributesWithItem:), 'v', "@") ||
            !SHMMethodAvailable(controller, @selector(createdLabel), '@', "") ||
            !SHMMethodAvailable(controller, @selector(modifiedLabel), '@', "") ||
            !SHMMethodAvailable(controller, @selector(labelLabels), '@', "") ||
            !SHMMethodAvailable(controller, @selector(valueLabels), '@', "")) return NO;
        %init(FileDates);
    } else return NO;
    installed = YES;
    return YES;
}
static BOOL SHMInstallDateShareActivity(NSString *bundle) {
    static BOOL installed;
    NSArray *supported = @[@"com.apple.MobileSMS", @"com.apple.mobilephone", @"com.apple.mobileslideshow",
        @"com.apple.DocumentsApp", @"com.apple.mobilesafari", @"com.apple.reminders", @"com.apple.mobilecal"];
    if (installed || ![supported containsObject:bundle ?: @""]) return installed;
    Class cls = NSClassFromString(@"UIActivityViewController");
    if (!SHMMethodAvailable(cls, @selector(initWithActivityItems:applicationActivities:), '@', "@@")) return NO;
    %init(DateShare);
    installed = YES;
    return YES;
}
%ctor {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12 || SHMPreferences.emergencyEnabled) return;
        NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
        NSArray *dateSupported = @[@"com.apple.MobileSMS", @"com.apple.mobilephone", @"com.apple.mobileslideshow", @"com.apple.DocumentsApp"];
        NSArray *shareSupported = @[@"com.apple.MobileSMS", @"com.apple.mobilephone", @"com.apple.mobileslideshow",
            @"com.apple.DocumentsApp", @"com.apple.mobilesafari", @"com.apple.reminders", @"com.apple.mobilecal"];
        if (![dateSupported containsObject:bundle ?: @""] && ![shareSupported containsObject:bundle ?: @""]) return;
        if ([dateSupported containsObject:bundle]) SHMInstallVisibleDates(bundle);
        SHMInstallDateShareActivity(bundle);
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([dateSupported containsObject:bundle] && SHMInstallVisibleDates(bundle))
                NSLog(@"[Shamsara] Date presentation available in %@", bundle);
            SHMInstallDateShareActivity(bundle);
        });
    }
}
