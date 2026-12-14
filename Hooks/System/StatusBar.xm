%config(generator=internal)

#import <UIKit/UIKit.h>
#import "../Compatibility/SHMRuntime.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Core/Formatting/SHMFormat.h"

@interface UIStatusBarTimeItemView : UIView
@end
@interface _UIStatusBarStringView : UILabel
@end
@interface _UIStatusBarTimeItem : NSObject
@end

static char SHMStatusClockKey;
static char SHMStatusLabelKey;
static char SHMStatusObserverKey;

static BOOL SHMStatusVacant(UIView *clock, UIView *parent, UIView *overlay, CGRect frame) {
    if (!CGRectContainsRect(CGRectInset(parent.bounds, 2, 0), frame)) return NO;
    UIView *branch = clock;
    for (UIView *ancestor = parent; ancestor; ancestor = ancestor.superview) {
        CGRect candidate = [parent convertRect:frame toView:ancestor];
        if (ancestor.clipsToBounds && !CGRectContainsRect(ancestor.bounds, candidate)) return NO;
        for (UIView *sibling in ancestor.subviews) {
            if (sibling == branch || sibling == overlay || sibling.hidden || sibling.alpha < 0.05) continue;
            if (CGRectIntersectsRect(candidate, [sibling convertRect:sibling.bounds toView:ancestor])) return NO;
        }
        UIView *next = ancestor.superview;
        if (!next || next == parent.window || CGRectGetHeight(next.bounds) > 80) break;
        branch = ancestor;
    }
    return YES;
}
static BOOL SHMStatusEnabled(void) {
    if (![SHMPreferences isEnabledForModule:@"status"] || SHMConflictingTweak(@"status")) return NO;
    NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
    if ([bundle isEqualToString:@"com.apple.springboard"]) return YES;
    NSDictionary *settings = SHMPreferences.settings;
    return bundle && ![settings[@"deny"] containsObject:bundle] &&
        (![settings[@"allow"] count] || [settings[@"allow"] containsObject:bundle]);
}
static void SHMStatusLayout(UIView *clock) {
    if (!objc_getAssociatedObject(clock, &SHMStatusObserverKey)) {
        objc_setAssociatedObject(clock, &SHMStatusObserverKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SHMObserveDates(clock, @selector(shamsara_statusDateChanged:));
    }
    UILabel *label = objc_getAssociatedObject(clock, &SHMStatusLabelKey);
    UIView *parent = clock.superview;
    if (!clock.window || clock.hidden || clock.alpha < 0.05 || !parent || CGRectGetHeight(parent.bounds) > 55 ||
        !SHMStatusEnabled()) {
        label.hidden = YES;
        return;
    }
    CGRect clockFrame = [clock convertRect:clock.bounds toView:parent];
    if (CGRectGetWidth(clockFrame) < 12 || CGRectGetHeight(clockFrame) < 9) {
        label.hidden = YES;
        return;
    }
    NSDictionary *settings = [SHMPreferences settingsForModule:@"status"];
    NSDate *now = NSDate.date;
    NSString *text = SHMFormattedDate(now, now, settings, YES);
    if (!text.length) {
        label.hidden = YES;
        return;
    }
    UILabel *native = [clock isKindOfClass:UILabel.class] ? (UILabel *)clock : nil;
    CGFloat pointSize = MIN(native.font.pointSize ?: 12, 12);
    UIFont *font = [UIFont systemFontOfSize:pointSize weight:UIFontWeightMedium];
    CGFloat width = ceil([text sizeWithAttributes:@{NSFontAttributeName:font}].width) + 2;
    width = MIN(width, [settings[@"showWeekday"] boolValue] ? 85 : 65);
    CGFloat height = ceil(font.lineHeight);
    CGFloat y = CGRectGetMidY(clockFrame) - height / 2;
    CGRect candidates[] = {
        CGRectMake(CGRectGetMaxX(clockFrame) + 3, y, width, height),
        CGRectMake(CGRectGetMinX(clockFrame) - width - 3, y, width, height),
        CGRectMake(CGRectGetMidX(clockFrame) - width / 2, CGRectGetMaxY(clockFrame) + 1, width, height)
    };
    CGRect frame = CGRectNull;
    for (NSUInteger index = 0; index < sizeof(candidates) / sizeof(candidates[0]); index++) {
        if (SHMStatusVacant(clock, parent, label, candidates[index])) {
            frame = candidates[index];
            break;
        }
    }
    if (CGRectIsNull(frame)) {
        label.hidden = YES;
        return;
    }
    if (!label) {
        label = [UILabel new];
        label.textAlignment = NSTextAlignmentCenter;
        label.adjustsFontSizeToFitWidth = YES;
        label.minimumScaleFactor = 0.70;
        label.lineBreakMode = NSLineBreakByTruncatingTail;
        label.userInteractionEnabled = NO;
        label.isAccessibilityElement = YES;
        objc_setAssociatedObject(clock, &SHMStatusLabelKey, label, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIColor *foreground = native.textColor ?: SHMGetter(clock, @selector(foregroundColor));
    UIColor *color = [foreground isKindOfClass:UIColor.class] ? foreground : UIColor.whiteColor;
    if (![label.font isEqual:font]) label.font = font;
    if (![label.textColor isEqual:color]) label.textColor = color;
    if (![label.text isEqualToString:text]) label.text = text;
    if (!CGRectEqualToRect(label.frame, frame)) label.frame = frame;
    if (label.superview != parent) [parent addSubview:label];
    if (label.alpha != clock.alpha) label.alpha = clock.alpha;
    if (label.hidden) label.hidden = NO;
}
static void SHMRemoveStatusDate(UIView *clock) {
    UILabel *label = objc_getAssociatedObject(clock, &SHMStatusLabelKey);
    [label removeFromSuperview];
}

%group LegacyStatus
%hook UIStatusBarTimeItemView
- (void)layoutSubviews {
    %orig;
    SHMStatusLayout(self);
}
- (void)didMoveToSuperview {
    SHMRemoveStatusDate(self);
    %orig;
    [self setNeedsLayout];
}
%new
- (void)shamsara_statusDateChanged:(NSNotification *)note { SHMStatusLayout(self); }
%end
%end

%group ModernStatus
%hook _UIStatusBarTimeItem
- (id)applyUpdate:(id)update toDisplayItem:(id)item {
    id result = %orig;
    for (NSString *name in @[@"timeView", @"shortTimeView"]) {
        UIView *clock = SHMGetter(self, NSSelectorFromString(name));
        if (![clock isKindOfClass:UIView.class]) continue;
        objc_setAssociatedObject(clock, &SHMStatusClockKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (clock.window) [clock setNeedsLayout];
    }
    return result;
}
%end
%hook _UIStatusBarStringView
- (void)layoutSubviews {
    %orig;
    if (objc_getAssociatedObject(self, &SHMStatusClockKey)) SHMStatusLayout(self);
}
- (void)didMoveToSuperview {
    SHMRemoveStatusDate(self);
    %orig;
    if (objc_getAssociatedObject(self, &SHMStatusClockKey)) [self setNeedsLayout];
}
%new
- (void)shamsara_statusDateChanged:(NSNotification *)note { SHMStatusLayout(self); }
%end
%end

static void SHMInstallStatusHooks(void) {
    static BOOL legacy, modern;
    Class cls = NSClassFromString(@"UIStatusBarTimeItemView");
    if (!legacy && SHMMethodAvailable(cls, @selector(dateTimeString), '@', "") &&
        SHMMethodAvailable(cls, @selector(layoutSubviews), 'v', "") &&
        SHMMethodAvailable(cls, @selector(didMoveToSuperview), 'v', "")) {
        legacy = YES;
        %init(LegacyStatus);
    }
    cls = NSClassFromString(@"_UIStatusBarTimeItem");
    Class stringView = NSClassFromString(@"_UIStatusBarStringView");
    if (!modern && SHMMethodAvailable(cls, @selector(applyUpdate:toDisplayItem:), '@', "@@") &&
        SHMMethodAvailable(cls, @selector(timeView), '@', "") &&
        SHMMethodAvailable(cls, @selector(shortTimeView), '@', "") &&
        SHMMethodAvailable(stringView, @selector(layoutSubviews), 'v', "") &&
        SHMMethodAvailable(stringView, @selector(didMoveToSuperview), 'v', "")) {
        modern = YES;
        %init(ModernStatus);
    }
}
%ctor {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12 || SHMPreferences.emergencyEnabled) return;
        NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
        NSArray *supported = @[@"com.apple.springboard", @"com.apple.mobilecal", @"com.apple.reminders",
            @"com.apple.mobilesafari", @"com.apple.MobileSMS", @"com.apple.mobilephone",
            @"com.apple.mobileslideshow", @"com.apple.DocumentsApp"];
        if (![supported containsObject:bundle ?: @""]) return;
        SHMInstallStatusHooks();
        dispatch_async(dispatch_get_main_queue(), ^{ SHMInstallStatusHooks(); });
    }
}
