%config(generator=internal)

#import <UIKit/UIKit.h>
#import <objc/message.h>
#import "../Compatibility/SHMRuntime.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Holidays/SHMHolidays.h"

@interface SBFLockScreenDateView : UIView
@end
@interface NCNotificationShortLookView : UIView
@end
@interface SBHomeScreenTodayViewController : UIViewController
@end
@interface CCUIModularControlCenterOverlayViewController : UIViewController
@end

@interface SHMLabelState : NSObject
@property(nonatomic, weak) UIView *original;
@property(nonatomic) CGFloat alpha;
@property(nonatomic) UILabel *label;
@end
@implementation SHMLabelState
@end

static char SHMStateKey;
static char SHMObservedKey;
static const CGFloat SHMTodayHeaderHeight = 38;
static char SHMTodayTapKey;
static BOOL SHMEnabled(NSString *module) {
    return [SHMPreferences isEnabledForModule:module] && !SHMConflictingTweak(module);
}
static void SHMRestore(id owner) {
    SHMLabelState *state = objc_getAssociatedObject(owner, &SHMStateKey);
    if (!state) return;
    if (state.original && state.original.alpha == 0) state.original.alpha = state.alpha;
    state.original = nil;
    state.label.hidden = YES;
}
static UILabel *SHMLabel(id owner, UIView *parent) {
    SHMLabelState *state = objc_getAssociatedObject(owner, &SHMStateKey);
    if (!state) {
        state = [SHMLabelState new];
        state.label = [UILabel new];
        state.label.adjustsFontSizeToFitWidth = YES;
        state.label.minimumScaleFactor = 0.70;
        state.label.lineBreakMode = NSLineBreakByTruncatingTail;
        state.label.userInteractionEnabled = NO;
        state.label.isAccessibilityElement = YES;
        objc_setAssociatedObject(owner, &SHMStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (state.label.superview != parent) [parent addSubview:state.label];
    return state.label;
}
static void SHMObserveView(UIView *view) {
    if (objc_getAssociatedObject(view, &SHMObservedKey)) return;
    objc_setAssociatedObject(view, &SHMObservedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SHMObserveDates(view, @selector(shamsara_preferencesChanged:));
}
static void SHMHideOriginal(id owner, UIView *original) {
    SHMLabelState *state = objc_getAssociatedObject(owner, &SHMStateKey);
    state.original = original;
    state.alpha = original.alpha;
    original.alpha = 0;
}
static UIColor *SHMColor(NSString *hex) {
    if (hex.length != 6) return nil;
    unsigned int rgb = 0;
    if (![[NSScanner scannerWithString:hex] scanHexInt:&rgb]) return nil;
    return [UIColor colorWithRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1];
}

static void SHMLockLayout(SBFLockScreenDateView *view) {
    SHMObserveView(view);
    if (!view.window || !SHMEnabled(@"lock") || SHMGetter(view, @selector(customSubtitleView))) return;
    id date = SHMGetter(view, @selector(date));
    UIView *native = SHMObjectIvar(view, "_dateSubtitleView") ?: SHMObjectIvar(view, "_dateLabel");
    if (![date isKindOfClass:NSDate.class] || ![native isKindOfClass:UIView.class] || native.hidden ||
        native.alpha < 0.05 || ![native isDescendantOfView:view]) return;
    CGRect frame = [native convertRect:native.bounds toView:view];
    if (CGRectGetWidth(view.bounds) < 60 || CGRectGetHeight(frame) < 10) return;
    UIView *clock = SHMObjectIvar(view, "_timeLabel");
    CGRect displayFrame = CGRectMake(8, CGRectGetMinY(frame), CGRectGetWidth(view.bounds) - 16, CGRectGetHeight(frame));
    if ([clock isKindOfClass:UIView.class] && !clock.hidden && clock.alpha > 0.05 &&
        [clock isDescendantOfView:view] &&
        CGRectIntersectsRect(displayFrame, [clock convertRect:clock.bounds toView:view])) return;
    NSDictionary *settings = [SHMPreferences settingsForModule:@"lock"];
    NSString *text = SHMFormattedDate(date, NSDate.date, settings, [settings[@"compact"] boolValue]);
    if (!text.length) return;
    UILabel *label = SHMLabel(view, view);
    label.numberOfLines = [text containsString:@"\n"] && CGRectGetHeight(frame) >= 30 ? 2 : 1;
    label.text = label.numberOfLines > 1 ? text : [text stringByReplacingOccurrencesOfString:@"\n" withString:@" | "];
    NSString *hex = settings[@"color"];
    UIColor *nativeColor = SHMGetter(view, @selector(textColor));
    label.textColor = SHMColor(hex) ?: ([nativeColor isKindOfClass:UIColor.class] ? nativeColor : UIColor.whiteColor);
    CGFloat size = [settings[@"fontSize"] doubleValue];
    if (size < 9) size = 17;
    label.font = [UIFont systemFontOfSize:MIN(size, CGRectGetHeight(frame) / label.numberOfLines)];
    NSInteger alignment = [settings[@"alignment"] integerValue];
    label.textAlignment = alignment == 1 ? NSTextAlignmentLeft : alignment == 3 ? NSTextAlignmentRight : NSTextAlignmentCenter;
    label.frame = displayFrame;
    label.alpha = native.alpha;
    label.hidden = NO;
    SHMHideOriginal(view, native);
}

static void SHMNotificationLayout(NCNotificationShortLookView *view) {
    SHMObserveView(view);
    if (!view.window || !SHMEnabled(@"notifications")) return;
    SEL bannerSelector = @selector(_isBanner);
    if (!SHMMethodAvailable(object_getClass(view), bannerSelector, 'B', "") ||
        ((BOOL (*)(id, SEL))objc_msgSend)(view, bannerSelector)) return;
    NSDate *date = SHMGetter(view, @selector(date));
    UIView *header = SHMGetter(view, @selector(_headerContentView));
    UILabel *native = SHMGetter(header, @selector(_dateLabel));
    UILabel *title = SHMGetter(header, @selector(_titleLabel));
    if (![date isKindOfClass:NSDate.class] || ![header isKindOfClass:UIView.class] ||
        ![native isKindOfClass:UILabel.class] || ![title isKindOfClass:UILabel.class] ||
        native.hidden || native.alpha < 0.05 || native.superview != title.superview || !native.superview) return;
    CGRect frame = native.frame;
    if (CGRectGetHeight(frame) < 10 || CGRectGetWidth(frame) < 16) return;
    NSDictionary *settings = [SHMPreferences settingsForModule:@"notifications"];
    NSString *text = SHMRelativeDate(date, NSDate.date, settings);
    if (!text.length) return;
    NSString *compact = SHMFormattedDate(date, NSDate.date, settings, YES);
    if ([text isEqual:@"Today"] || [text isEqual:@"Yesterday"] || [text isEqual:@"امروز"] || [text isEqual:@"دیروز"]) {
        text = [NSString stringWithFormat:@"%@ %@", text, SHMFormattedTime(date, settings)];
    } else {
        text = compact;
    }
    UILabel *label = SHMLabel(view, native.superview);
    label.textAlignment = native.textAlignment;
    label.textColor = native.textColor;
    label.font = native.font;
    label.text = text;
    CGFloat needed = ceil([label sizeThatFits:CGSizeMake(CGFLOAT_MAX, frame.size.height)].width);
    if (CGRectGetMinX(native.frame) >= CGRectGetMaxX(title.frame)) {
        CGFloat width = MIN(needed, CGRectGetMaxX(frame) - CGRectGetMaxX(title.frame) - 5);
        if (width > frame.size.width) frame = CGRectMake(CGRectGetMaxX(frame) - width, frame.origin.y, width, frame.size.height);
    } else if (CGRectGetMaxX(native.frame) <= CGRectGetMinX(title.frame)) {
        frame.size.width = MAX(frame.size.width, MIN(needed, CGRectGetMinX(title.frame) - frame.origin.x - 5));
    }
    if (needed * label.minimumScaleFactor > frame.size.width) return;
    label.frame = frame;
    label.alpha = native.alpha;
    label.hidden = NO;
    SHMHideOriginal(view, native);
}
static void SHMControlLayout(UIViewController *controller) {
    SHMRestore(controller);
    UIView *parent = controller.viewIfLoaded;
    UIView *modules = SHMGetter(controller, @selector(overlayModuleCollectionView));
    UIView *leading = SHMGetter(controller, @selector(overlayLeadingStatusBar));
    UIViewController *status = SHMGetter(controller, @selector(overlayStatusLabelViewController));
    UIView *header = SHMGetter(controller, @selector(overlayHeaderView));
    if (!parent.window || !SHMEnabled(@"control") || ![modules isKindOfClass:UIView.class] ||
        ![leading isKindOfClass:UIView.class] || ![status isKindOfClass:UIViewController.class] ||
        ![header isKindOfClass:UIView.class] || ![modules isDescendantOfView:parent]) return;
    NSDictionary *settings = [SHMPreferences settingsForModule:@"control"];
    NSString *text = SHMFormattedDate(NSDate.date, NSDate.date, settings, YES);
    if (!text.length) return;
    CGFloat y = CGRectGetMinY([modules convertRect:modules.bounds toView:parent]) - 22;
    CGRect frame = CGRectMake(12, y, CGRectGetWidth(parent.bounds) - 24, 18);
    if (!CGRectContainsRect(UIEdgeInsetsInsetRect(parent.bounds, parent.safeAreaInsets), frame)) return;
    for (UIView *view in @[leading, header, status.viewIfLoaded ?: leading]) {
        if (view.superview && !view.hidden && view.alpha > 0.05 &&
            CGRectIntersectsRect(frame, [view convertRect:view.bounds toView:parent])) return;
    }
    UILabel *label = SHMLabel(controller, parent);
    label.textColor = UIColor.whiteColor;
    label.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    label.textAlignment = NSTextAlignmentCenter;
    label.text = text;
    label.frame = frame;
    label.hidden = NO;
}

%group Lock
%hook SBFLockScreenDateView
- (void)layoutSubviews {
    SHMRestore(self);
    %orig;
    SHMLockLayout(self);
}
- (void)setDate:(NSDate *)date {
    %orig;
    if (SHMEnabled(@"lock")) [self setNeedsLayout];
}
- (void)didMoveToWindow {
    %orig;
    if (self.window) [self setNeedsLayout];
}
%new
- (void)shamsara_preferencesChanged:(NSNotification *)note { [self setNeedsLayout]; }
%end
%end

%group Notifications
%hook NCNotificationShortLookView
- (void)layoutSubviews {
    SHMRestore(self);
    %orig;
    SHMNotificationLayout(self);
}
%new
- (void)shamsara_preferencesChanged:(NSNotification *)note { [self setNeedsLayout]; }
%end
%end

static void SHMUpdateTodayHeader(UIViewController *controller) {
    UIScrollView *scroll = SHMGetter(controller, @selector(_majorScrollView));
    if (![scroll isKindOfClass:UIScrollView.class] || !scroll.window ||
        scroll.adjustedContentInset.top < SHMTodayHeaderHeight || CGRectGetWidth(scroll.bounds) < 160 ||
        !SHMEnabled(@"today")) {
        SHMRestore(controller);
        return;
    }
    NSDictionary *settings = [SHMPreferences settingsForModule:@"today"];
    NSDate *now = NSDate.date;
    NSString *date = SHMFormattedDate(now, now, settings, NO);
    if (!date.length) {
        SHMRestore(controller);
        return;
    }
    SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:SHMDisplayZone(settings) firstWeekday:7];
    NSDictionary *occasion = [SHMHolidays occasionsOn:now calendar:calendar settings:settings].firstObject;
    NSString *title = occasion[settings[@"language"]];
    if ([occasion[@"status"] isEqual:@"estimated"]) {
        title = [title stringByAppendingFormat:@" (%@)", SHMLocal(@"Estimated", settings[@"language"])];
    }
    date = [date stringByReplacingOccurrencesOfString:@"\n" withString:@" | "];
    UILabel *label = SHMLabel(controller, scroll);
    label.numberOfLines = 2;
    label.textAlignment = NSTextAlignmentCenter;
    label.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    label.textColor = UIColor.whiteColor;
    label.shadowColor = [UIColor colorWithWhite:0 alpha:0.65];
    label.shadowOffset = CGSizeMake(0, 1);
    NSString *text = title.length ? [NSString stringWithFormat:@"%@\n%@", date, title] : date;
    if (![label.text isEqualToString:text]) label.text = text;
    label.userInteractionEnabled = YES;
    if (!objc_getAssociatedObject(label, &SHMTodayTapKey)) {
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:controller action:@selector(shamsara_openTodayDate:)];
        [label addGestureRecognizer:tap];
        objc_setAssociatedObject(label, &SHMTodayTapKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        label.accessibilityHint = SHMLocal(@"Open today in Calendar", settings[@"language"]);
    }
    CGRect frame = CGRectMake(16, -SHMTodayHeaderHeight, CGRectGetWidth(scroll.bounds) - 32, SHMTodayHeaderHeight);
    if (!CGRectEqualToRect(label.frame, frame)) label.frame = frame;
    label.hidden = NO;
}

%group Today
%hook SBHomeScreenTodayViewController
- (UIEdgeInsets)widgetListViewEdgeInsetsIncludingSearchHeader:(BOOL)includingHeader {
    UIEdgeInsets insets = %orig;
    if (SHMEnabled(@"today")) insets.top += SHMTodayHeaderHeight;
    return insets;
}
- (void)viewDidLayoutSubviews {
    %orig;
    if (!objc_getAssociatedObject(self, &SHMObservedKey)) {
        objc_setAssociatedObject(self, &SHMObservedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SHMObserveDates(self, @selector(shamsara_preferencesChanged:));
    }
    SHMUpdateTodayHeader(self);
}
%new
- (void)shamsara_preferencesChanged:(NSNotification *)note {
    if (!self.isViewLoaded) return;
    SEL refreshInsets = @selector(_updateScrollViewContentInsetAndOffsetIfNecessary);
    if (SHMMethodAvailable(object_getClass(self), refreshInsets, 'v', "")) {
        ((void (*)(id, SEL))objc_msgSend)(self, refreshInsets);
    }
    [self.view setNeedsLayout];
}
%new
- (void)shamsara_openTodayDate:(id)sender {
    if (!SHMEnabled(@"today")) return;
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"calshow:%.0f", NSDate.date.timeIntervalSinceReferenceDate]];
    if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
}
%end
%end

%group Control
%hook CCUIModularControlCenterOverlayViewController
- (void)viewWillLayoutSubviews {
    %orig;
    UIView *view = self.viewIfLoaded;
    if (view && !objc_getAssociatedObject(self, &SHMObservedKey)) {
        objc_setAssociatedObject(self, &SHMObservedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SHMObserveDates(self, @selector(shamsara_preferencesChanged:));
    }
    SHMControlLayout(self);
}
%new
- (void)shamsara_preferencesChanged:(NSNotification *)note {
    SHMControlLayout(self);
}
%end
%end

static NSUInteger SHMInstallSpringBoardHooks(void) {
    static BOOL lock, notifications, today, control;
    Class cls = NSClassFromString(@"SBFLockScreenDateView");
    if (!lock && SHMMethodAvailable(cls, @selector(layoutSubviews), 'v', "") &&
        SHMMethodAvailable(cls, @selector(setDate:), 'v', "@") && SHMMethodAvailable(cls, @selector(date), '@', "") &&
        SHMMethodAvailable(cls, @selector(didMoveToWindow), 'v', "") &&
        (class_getInstanceVariable(cls, "_dateSubtitleView") || class_getInstanceVariable(cls, "_dateLabel"))) {
        lock = YES;
        %init(Lock);
    }
    cls = NSClassFromString(@"NCNotificationShortLookView");
    if (!notifications && SHMMethodAvailable(cls, @selector(layoutSubviews), 'v', "") &&
        SHMMethodAvailable(cls, @selector(date), '@', "") &&
        SHMMethodAvailable(cls, @selector(_headerContentView), '@', "")) {
        notifications = YES;
        %init(Notifications);
    }
    cls = NSClassFromString(@"SBHomeScreenTodayViewController");
    if (!today && SHMMethodAvailable(cls, @selector(_majorScrollView), '@', "") &&
        SHMMethodAvailable(cls, @selector(widgetListViewEdgeInsetsIncludingSearchHeader:), '{', "B") &&
        SHMMethodAvailable(cls, @selector(viewDidLayoutSubviews), 'v', "")) {
        today = YES;
        %init(Today);
    }
    cls = NSClassFromString(@"CCUIModularControlCenterOverlayViewController");
    if (!control && SHMMethodAvailable(cls, @selector(viewWillLayoutSubviews), 'v', "") &&
        SHMMethodAvailable(cls, @selector(overlayModuleCollectionView), '@', "")) {
        control = YES;
        %init(Control);
    }
    return ((NSUInteger)lock << 0) | ((NSUInteger)notifications << 1) |
        ((NSUInteger)today << 2) | ((NSUInteger)control << 3);
}
%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqual:@"com.apple.springboard"] ||
            NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12 || SHMPreferences.emergencyEnabled) return;
        SHMInstallSpringBoardHooks();
        dispatch_async(dispatch_get_main_queue(), ^{
            NSUInteger hooks = SHMInstallSpringBoardHooks();
            NSLog(@"[Shamsara] SpringBoard hooks=%02lx master=%@ lockConflict=%@",
                  (unsigned long)hooks, [SHMPreferences.settings[@"enabled"] boolValue] ? @"on" : @"off",
                  SHMConflictingTweak(@"lock") ? @"yes" : @"no");
        });
    }
}
