%config(generator=internal)

#import <UIKit/UIKit.h>
#import "../Compatibility/SHMRuntime.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Core/Formatting/SHMFormat.h"

@interface HistoryTableViewController : UITableViewController
@end
@interface _RemindersDatePickerCell : UITableViewCell
@end

static char SHMNativeCalendarKey;
static char SHMObservedKey;

static void SHMObserveAdapter(id object) {
    if (objc_getAssociatedObject(object, &SHMObservedKey)) return;
    objc_setAssociatedObject(object, &SHMObservedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SHMObserveDates(object, @selector(shamsara_updatePresentation:));
}
static NSString *SHMSafariSection(id controller, NSInteger section) {
    if (section < 0 || ![SHMPreferences isEnabledForModule:@"safari"]) return nil;
    id dataSource = SHMObjectIvar(controller, "_historyDataSource");
    NSOrderedSet *sessions = SHMObjectIvar(dataSource, "_currentSessions");
    if (![sessions isKindOfClass:NSOrderedSet.class] || (NSUInteger)section >= sessions.count) return nil;
    NSDate *date = SHMGetter(sessions[(NSUInteger)section], @selector(sessionDate));
    if (![date isKindOfClass:NSDate.class]) return nil;
    NSMutableDictionary *settings = [[SHMPreferences settingsForModule:@"safari"] mutableCopy];
    settings[@"tehran"] = @NO;
    NSString *formatted = SHMFormattedDate(date, NSDate.date, settings, NO);
    return [formatted stringByReplacingOccurrencesOfString:@"\n" withString:@" | "];
}
static void SHMReminderCalendar(id cell) {
    UIDatePicker *picker = SHMGetter(cell, @selector(datePicker));
    if (![picker isKindOfClass:UIDatePicker.class]) return;
    SHMObserveAdapter(cell);
    NSCalendar *original = objc_getAssociatedObject(picker, &SHMNativeCalendarKey);
    BOOL enabled = [SHMPreferences isEnabledForModule:@"reminders"] &&
        (picker.datePickerMode == UIDatePickerModeDate || picker.datePickerMode == UIDatePickerModeDateAndTime);
    if (!enabled && !original) return;
    NSDictionary *settings = [SHMPreferences settingsForModule:@"reminders"];
    NSCalendarIdentifier identifier = [settings[@"mode"] integerValue] == SHMCalendarGregorian ?
        NSCalendarIdentifierGregorian : NSCalendarIdentifierPersian;
    if (enabled && [picker.calendar.calendarIdentifier isEqual:identifier]) return;
    NSDate *date = picker.date;
    NSTimeZone *zone = picker.timeZone ?: picker.calendar.timeZone;
    if (enabled) {
        if (!original) objc_setAssociatedObject(picker, &SHMNativeCalendarKey, picker.calendar, OBJC_ASSOCIATION_COPY_NONATOMIC);
        NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:identifier];
        calendar.timeZone = zone;
        picker.calendar = calendar;
    } else {
        picker.calendar = original;
        objc_setAssociatedObject(picker, &SHMNativeCalendarKey, nil, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    if (![date isEqualToDate:picker.date]) [picker setDate:date animated:NO];
}

%group Safari
%hook HistoryTableViewController
- (NSString *)tableView:(UITableView *)table titleForHeaderInSection:(NSInteger)section {
    NSString *original = %orig;
    SHMObserveAdapter(self);
    return original.length ? (SHMSafariSection(self, section) ?: original) : original;
}
- (void)tableView:(UITableView *)table willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    %orig;
    if (![view isKindOfClass:UITableViewHeaderFooterView.class]) return;
    NSString *text = SHMSafariSection(self, section);
    if (text.length) ((UITableViewHeaderFooterView *)view).textLabel.text = text;
}
%new
- (void)shamsara_updatePresentation:(NSNotification *)note {
    if (!self.isViewLoaded || !self.view.window || self.tableView.isEditing) return;
    for (NSInteger section = 0; section < self.tableView.numberOfSections; section++) {
        UITableViewHeaderFooterView *header = [self.tableView headerViewForSection:section];
        if (header) header.textLabel.text = [self tableView:self.tableView titleForHeaderInSection:section];
    }
}
%end
%end

%group Reminders
%hook _RemindersDatePickerCell
- (void)didMoveToWindow {
    %orig;
    if (self.window) SHMReminderCalendar(self);
}
%new
- (void)shamsara_updatePresentation:(NSNotification *)note {
    if (self.window) SHMReminderCalendar(self);
}
%end
%end

static void SHMInstallAdapter(NSString *bundle) {
    static BOOL installed;
    if (installed) return;
    if ([bundle isEqual:@"com.apple.mobilesafari"]) {
        Class cls = NSClassFromString(@"HistoryTableViewController");
        Class source = NSClassFromString(@"HistoryTableViewDataSource");
        Class session = NSClassFromString(@"HistoryTableViewDataSourceSession");
        if (cls && source && [cls isSubclassOfClass:UITableViewController.class] &&
            class_getInstanceVariable(cls, "_historyDataSource") && class_getInstanceVariable(source, "_currentSessions") &&
            SHMMethodAvailable(session, @selector(sessionDate), '@', "") &&
            SHMMethodAvailable(cls, @selector(tableView:titleForHeaderInSection:), '@', "@q") &&
            SHMMethodAvailable(cls, @selector(tableView:willDisplayHeaderView:forSection:), 'v', "@@q")) {
            installed = YES;
            %init(Safari);
        }
    } else if ([bundle isEqual:@"com.apple.reminders"]) {
        Class cls = NSClassFromString(@"_RemindersDatePickerCell");
        if (cls && [cls isSubclassOfClass:UITableViewCell.class] &&
            SHMMethodAvailable(cls, @selector(datePicker), '@', "") &&
            SHMMethodAvailable(cls, @selector(didMoveToWindow), 'v', "")) {
            installed = YES;
            %init(Reminders);
        }
    }
}
%ctor {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12 || SHMPreferences.emergencyEnabled) return;
        NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
        SHMInstallAdapter(bundle);
        dispatch_async(dispatch_get_main_queue(), ^{ SHMInstallAdapter(bundle); });
    }
}
