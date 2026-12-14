#import "SHMCalendarView.h"
#import "../DatePicker/SHMDatePicker.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Core/Calendar/SHMDateParser.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Holidays/SHMHolidays.h"
#import "SHMCalendarToolsViewController.h"
#import <EventKitUI/EventKitUI.h>
#import <math.h>

@interface SHMCalendarView () <EKEventEditViewDelegate>
@property(nonatomic) NSDictionary *settings;
@property(nonatomic) SHMCalendar *calendar;
@property(nonatomic) NSDate *selected;
@property(nonatomic) UILabel *heading;
@property(nonatomic) UIStackView *grid;
@property(nonatomic) UISegmentedControl *scale;
@property(nonatomic) EKEventStore *store;
@property(nonatomic) EKEventStore *editingStore;
@property(nonatomic) NSArray<EKEvent *> *events;
@property(nonatomic) NSArray<NSDictionary *> *occasions;
@property(nonatomic) NSDictionary<NSNumber *, NSDate *> *gridDates;
@property(nonatomic) BOOL followsToday;
@property(nonatomic) NSArray<NSDate *> *memoryDates;
@end

@interface SHMTimeZonePickerController : UIViewController <UIPickerViewDataSource, UIPickerViewDelegate>
@property(nonatomic, copy) void (^completion)(NSTimeZone *zone);
@property(nonatomic) NSArray<NSString *> *zoneNames;
@property(nonatomic) UIPickerView *picker;
@property(nonatomic) NSString *initialZone;
- (instancetype)initWithInitialZone:(NSString *)zone completion:(void (^)(NSTimeZone *zone))completion;
@end

@implementation SHMTimeZonePickerController
- (instancetype)initWithInitialZone:(NSString *)zone completion:(void (^)(NSTimeZone *))completion {
    if ((self = [super init])) {
        _zoneNames = [NSTimeZone knownTimeZoneNames];
        _initialZone = [zone copy];
        _completion = [completion copy];
        self.title = SHMLocal(@"Destination time zone", SHMPreferences.settings[@"language"]);
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    self.picker = [UIPickerView new];
    self.picker.dataSource = self;
    self.picker.delegate = self;
    [self.view addSubview:self.picker];
    self.picker.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [self.picker.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.picker.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.picker.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor]
    ]];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
        target:self action:@selector(cancel)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:SHMLocal(@"Done", SHMPreferences.settings[@"language"])
        style:UIBarButtonItemStyleDone target:self action:@selector(done)];
    NSInteger selected = [self.zoneNames indexOfObject:self.initialZone ?: @""];
    if (selected == NSNotFound) selected = [self.zoneNames indexOfObject:@"UTC"];
    if (selected != NSNotFound) [self.picker selectRow:selected inComponent:0 animated:NO];
}
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)picker { return 1; }
- (NSInteger)pickerView:(UIPickerView *)picker numberOfRowsInComponent:(NSInteger)component { return self.zoneNames.count; }
- (NSString *)pickerView:(UIPickerView *)picker titleForRow:(NSInteger)row forComponent:(NSInteger)component {
    return self.zoneNames[row];
}
- (void)cancel { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)done {
    NSInteger row = [self.picker selectedRowInComponent:0];
    NSTimeZone *zone = row >= 0 && row < (NSInteger)self.zoneNames.count ?
        [NSTimeZone timeZoneWithName:self.zoneNames[row]] : nil;
    [self dismissViewControllerAnimated:YES completion:^{
        if (zone && self.completion) self.completion(zone);
    }];
}
@end

@implementation SHMCalendarView
- (instancetype)initWithSettings:(NSDictionary *)settings allowEvents:(BOOL)allowEvents {
    if ((self = [super initWithStyle:UITableViewStyleGrouped])) {
        _settings = settings;
        _calendar = [[SHMCalendar alloc] initWithTimeZone:SHMDisplayZone(settings)
                                           firstWeekday:[settings[@"firstWeekday"] integerValue]];
        _selected = NSDate.date;
        _followsToday = YES;
        if (allowEvents && [EKEventStore authorizationStatusForEntityType:EKEntityTypeEvent] == EKAuthorizationStatusAuthorized) {
            _store = [EKEventStore new];
        }
    }
    return self;
}
- (NSString *)localized:(NSString *)key { return SHMLocal(key, self.settings[@"language"]); }
- (NSString *)number:(NSInteger)number {
    return SHMNumber([NSString stringWithFormat:@"%ld", (long)number], [self.settings[@"digits"] integerValue]);
}
- (UIButton *)button:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.numberOfLines = 1;
    button.titleLabel.adjustsFontSizeToFitWidth = YES;
    button.titleLabel.minimumScaleFactor = 0.6;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [self localized:@"Shamsara Calendar"];
    self.view.semanticContentAttribute = [self.settings[@"language"] isEqual:@"fa"] ?
        UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    if (self.navigationController.viewControllers.firstObject == self) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
            target:self action:@selector(close)];
    }
    if (self.store.defaultCalendarForNewEvents.allowsContentModifications) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
            target:self action:@selector(addEvent)];
    }
    [self rebuild];
    for (NSNotificationName name in @[UIApplicationSignificantTimeChangeNotification, NSCalendarDayChangedNotification,
                                    UIApplicationWillEnterForegroundNotification, NSSystemTimeZoneDidChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(timeChanged:) name:name object:nil];
    }
    if (self.store) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(timeChanged:) name:EKEventStoreChangedNotification object:self.store];
    }
}
- (void)timeChanged:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.calendar = [[SHMCalendar alloc] initWithTimeZone:SHMDisplayZone(self.settings)
            firstWeekday:[self.settings[@"firstWeekday"] integerValue]];
        if (self.followsToday) self.selected = NSDate.date;
        [self rebuild];
    });
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSDate *)offsetDate:(NSDate *)date days:(NSInteger)days {
    return [self.calendar.persian dateByAddingUnit:NSCalendarUnitDay value:days toDate:date options:0];
}
- (NSDate *)noonOf:(NSDate *)date {
    NSDateComponents *p = [self.calendar persianComponents:date];
    return [self.calendar dateFromPersianYear:p.year month:p.month day:p.day hour:12 minute:0] ?: date;
}
- (void)changeBy:(NSInteger)delta {
    NSDate *next;
    switch (self.scale.selectedSegmentIndex) {
        case 0: next = [self offsetDate:self.selected days:delta]; break;
        case 1: next = [self offsetDate:self.selected days:7 * delta]; break;
        case 3: next = [self.calendar moveDate:[self noonOf:self.selected] byMonths:12 * delta]; break;
        default: next = [self.calendar moveDate:[self noonOf:self.selected] byMonths:delta]; break;
    }
    if (next) {
        self.selected = next;
        self.followsToday = NO;
        [self rebuild];
    }
}
- (void)previous { [self changeBy:-1]; }
- (void)next { [self changeBy:1]; }
- (void)today { self.selected = NSDate.date; self.followsToday = YES; [self rebuild]; }
- (void)jump {
    SHMDatePicker *picker = [[SHMDatePicker alloc] initWithDate:self.selected minimum:nil maximum:nil
        timeZone:self.calendar.timeZone settings:self.settings completion:^(NSDate *date) {
            self.selected = date;
            self.followsToday = NO;
            [self rebuild];
        }];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:picker] animated:YES completion:nil];
}
- (void)openDateTools {
    SHMCalendarToolsViewController *tools = [[SHMCalendarToolsViewController alloc] initWithSettings:self.settings
        calendar:self.calendar eventStore:self.store selectedDate:self.selected events:self.events occasions:self.occasions
        openDate:^(NSDate *date) {
            self.selected = date;
            self.followsToday = NO;
            [self rebuild];
        }];
    [self.navigationController pushViewController:tools animated:YES];
}
- (void)selectGridDate:(UIButton *)button {
    self.selected = self.gridDates[@(button.tag)] ?: self.selected;
    self.followsToday = NO;
    if (self.scale.selectedSegmentIndex == 3) self.scale.selectedSegmentIndex = 2;
    [self rebuild];
}
- (NSArray<NSDictionary *> *)savedBookmarks {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:@"org.shamsara.calendar.bookmarks"];
    if (![value isKindOfClass:NSArray.class]) return @[];
    NSMutableArray *clean = [NSMutableArray array];
    for (id item in value) {
        if (![item isKindOfClass:NSDictionary.class] || ![item[@"date"] isKindOfClass:NSNumber.class]) continue;
        double timestamp = [item[@"date"] doubleValue];
        if (!isfinite(timestamp) || timestamp < -6311390400.0 || timestamp > 15778608000.0) continue;
        [clean addObject:@{@"date": @((long long)timestamp), @"title": @""}];
        if (clean.count == 100) break;
    }
    return [clean copy];
}
- (BOOL)isSelectedDateBookmarked {
    NSDate *day = [self.calendar.persian startOfDayForDate:self.selected];
    for (NSDictionary *entry in [self savedBookmarks]) {
        NSDate *date = [NSDate dateWithTimeIntervalSinceReferenceDate:[entry[@"date"] doubleValue]];
        if ([self.calendar.persian isDate:date inSameDayAsDate:day]) return YES;
    }
    return NO;
}
- (void)toggleBookmark {
    NSDate *day = [[self noonOf:self.selected] copy];
    NSMutableArray *bookmarks = [[self savedBookmarks] mutableCopy];
    NSUInteger match = [bookmarks indexOfObjectPassingTest:^BOOL(NSDictionary *entry, NSUInteger idx, BOOL *stop) {
        NSDate *date = [NSDate dateWithTimeIntervalSinceReferenceDate:[entry[@"date"] doubleValue]];
        return [self.calendar.persian isDate:date inSameDayAsDate:day];
    }];
    if (match != NSNotFound) [bookmarks removeObjectAtIndex:match];
    else {
        if (bookmarks.count >= 100) {
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Bookmark limit"]
                message:[self localized:@"Remove a saved day before adding another."] preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
            [self presentViewController:alert animated:YES completion:nil];
            return;
        }
        [bookmarks addObject:@{@"date": @((long long)day.timeIntervalSinceReferenceDate), @"title": @""}];
    }
    [NSUserDefaults.standardUserDefaults setObject:[bookmarks copy] forKey:@"org.shamsara.calendar.bookmarks"];
    [NSUserDefaults.standardUserDefaults synchronize];
    [self rebuild];
}
- (NSString *)shareText {
    NSMutableDictionary *persian = [self.settings mutableCopy];
    persian[@"mode"] = @(SHMCalendarPersian);
    NSMutableDictionary *gregorian = [self.settings mutableCopy];
    gregorian[@"mode"] = @(SHMCalendarGregorian);
    NSString *fa = SHMFormattedDate(self.selected, self.selected, persian, NO);
    NSString *en = SHMFormattedDate(self.selected, self.selected, gregorian, NO);
    return [NSString stringWithFormat:@"%@\n%@", fa ?: @"", en ?: @""];
}
- (void)shareSelectedDate {
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[[self shareText]] applicationActivities:nil];
    if (share.popoverPresentationController) {
        share.popoverPresentationController.sourceView = self.view;
        share.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMaxY(self.view.bounds) - 40, 1, 1);
    }
    [self presentViewController:share animated:YES completion:nil];
}
- (void)convertCopiedDate {
    NSString *source = UIPasteboard.generalPasteboard.string;
    NSDate *date = SHMDateFromText(source, NSDate.date, self.calendar.timeZone);
    if (!date) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Date not recognized"]
            message:[self localized:@"Copy a Persian month date or a year-month-day date first."] preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    NSMutableDictionary *persian = [self.settings mutableCopy];
    persian[@"mode"] = @(SHMCalendarPersian);
    NSMutableDictionary *gregorian = [self.settings mutableCopy];
    gregorian[@"mode"] = @(SHMCalendarGregorian);
    NSString *message = [NSString stringWithFormat:@"%@\n%@", SHMFormattedDate(date, date, persian, NO),
        SHMFormattedDate(date, date, gregorian, NO)];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Converted date"]
        message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)compareDestinationTimeZone {
    SHMTimeZonePickerController *picker = [[SHMTimeZonePickerController alloc] initWithInitialZone:NSTimeZone.localTimeZone.name
        completion:^(NSTimeZone *zone) {
            NSMutableDictionary *settings = [self.settings mutableCopy];
            settings[@"timeZone"] = zone.name;
            NSMutableDictionary *persian = [settings mutableCopy];
            persian[@"mode"] = @(SHMCalendarPersian);
            NSMutableDictionary *gregorian = [settings mutableCopy];
            gregorian[@"mode"] = @(SHMCalendarGregorian);
            NSString *message = [NSString stringWithFormat:@"%@\n%@ · %@", SHMFormattedDate(self.selected, self.selected, persian, NO),
                SHMFormattedDate(self.selected, self.selected, gregorian, NO), SHMFormattedTime(self.selected, settings)];
            NSString *title = [NSString stringWithFormat:@"%@ · %@", zone.name, SHMFormattedTime(self.selected, settings)];
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message
                preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
            [self presentViewController:alert animated:YES completion:nil];
        }];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:picker] animated:YES completion:nil];
}
- (void)openPhotosForSelectedDay {
    NSURLComponents *components = [NSURLComponents componentsWithString:@"photos-redirect://shamsara-day"];
    components.queryItems = @[[NSURLQueryItem queryItemWithName:@"date"
        value:[NSString stringWithFormat:@"%.0f", [self noonOf:self.selected].timeIntervalSinceReferenceDate]]];
    NSURL *url = components.URL;
    if (!url) return;
    [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL success) {
        if (success) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Photos unavailable"]
            message:[self localized:@"Could not open photos for this day."] preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }];
}
- (void)openBookmark:(NSIndexPath *)index {
    NSArray *bookmarks = [self savedBookmarks];
    if (index.row >= (NSInteger)bookmarks.count) return;
    self.selected = [NSDate dateWithTimeIntervalSinceReferenceDate:[bookmarks[index.row][@"date"] doubleValue]];
    self.followsToday = NO;
    if (self.scale.selectedSegmentIndex == 3) self.scale.selectedSegmentIndex = 2;
    [self rebuild];
}
- (void)rebuild {
    NSInteger scale = self.scale ? self.scale.selectedSegmentIndex : 2;
    NSDateComponents *p = [self.calendar persianComponents:self.selected];
    self.heading = [UILabel new];
    self.heading.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle3];
    self.heading.adjustsFontForContentSizeCategory = YES;
    self.heading.textAlignment = NSTextAlignmentCenter;
    self.heading.numberOfLines = 0;
    self.heading.text = scale == 3 ? [self number:p.year] : [NSString stringWithFormat:@"%@ %@",
        SHMMonth(p.month, self.settings[@"language"]), [self number:p.year]];
    UIButton *previous = [self button:@"‹" action:@selector(previous)];
    previous.accessibilityLabel = [self localized:@"Previous"];
    UIButton *next = [self button:@"›" action:@selector(next)];
    next.accessibilityLabel = [self localized:@"Next"];
    UIStackView *navigation = [[UIStackView alloc] initWithArrangedSubviews:@[previous, self.heading, next]];
    navigation.alignment = UIStackViewAlignmentCenter;
    [previous.widthAnchor constraintEqualToConstant:44].active = YES;
    [next.widthAnchor constraintEqualToConstant:44].active = YES;
    [navigation.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
    self.scale = [[UISegmentedControl alloc] initWithItems:@[[self localized:@"Day"], [self localized:@"Week"],
        [self localized:@"Month"], [self localized:@"Year"]]];
    self.scale.selectedSegmentIndex = scale;
    [self.scale addTarget:self action:@selector(rebuild) forControlEvents:UIControlEventValueChanged];
    self.grid = [UIStackView new];
    self.grid.axis = UILayoutConstraintAxisVertical;
    self.grid.spacing = 2;

    NSDate *rangeStart = [self.calendar.persian startOfDayForDate:self.selected];
    NSDate *rangeEnd = [self offsetDate:rangeStart days:1];
    NSDate *first = [self.calendar startOfPersianMonth:self.selected];
    NSUInteger days = [self.calendar daysInPersianYear:p.year month:p.month];
    NSInteger weekday = self.calendar.persian.firstWeekday;
    NSInteger offset = ([self.calendar persianComponents:first].weekday - weekday + 7) % 7;
    NSDate *gridStart = first;
    NSInteger rows = (offset + (NSInteger)days + 6) / 7;
    NSInteger columns = 7;

    if (scale == 1) {
        rangeStart = [self offsetDate:rangeStart days:-((p.weekday - weekday + 7) % 7)];
        rangeEnd = [self offsetDate:rangeStart days:7];
        gridStart = rangeStart;
        days = 7;
        offset = 0;
        rows = 1;
    } else if (scale == 2) {
        rangeStart = first;
        rangeEnd = [self offsetDate:first days:days];
    } else if (scale == 3) {
        rows = 4;
        columns = 3;
        self.events = @[];
    }

    NSArray *rangeEvents = (self.store && scale != 3 && rangeStart && rangeEnd) ?
        [self.store eventsMatchingPredicate:[self.store predicateForEventsWithStartDate:rangeStart endDate:rangeEnd calendars:nil]] : @[];
    self.events = [rangeEvents filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(EKEvent *event, NSDictionary *bindings) {
        if (scale == 1) return YES;
        NSDate *day = [self.calendar.persian startOfDayForDate:self.selected];
        NSDate *end = [self offsetDate:day days:1];
        return [event.startDate compare:end] == NSOrderedAscending &&
            ([event.endDate compare:day] == NSOrderedDescending || [self.calendar.persian isDate:event.startDate inSameDayAsDate:day]);
    }]];
    self.events = [self.events sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"startDate" ascending:YES]]];
    self.occasions = [SHMHolidays occasionsOn:self.selected calendar:self.calendar settings:self.settings];
    NSMutableArray *pastDays = [NSMutableArray array];
    for (NSInteger yearsAgo = 1; yearsAgo <= 5; yearsAgo++) {
        NSDate *past = [self.calendar dateFromPersianYear:p.year - yearsAgo month:p.month day:p.day hour:12 minute:0];
        if (past) [pastDays addObject:past];
    }
    self.memoryDates = [pastDays copy];

    NSMutableDictionary *dates = [NSMutableDictionary dictionary];
    if (scale == 1 || scale == 2) {
        UIStackView *headings = [UIStackView new];
        headings.distribution = UIStackViewDistributionFillEqually;
        for (NSInteger column = 0; column < 7; column++) {
            NSString *full = SHMWeekday((weekday + column - 1) % 7 + 1, self.settings[@"language"]);
            UILabel *label = [UILabel new];
            label.text = [full substringToIndex:MIN(full.length, 2)];
            label.accessibilityLabel = full;
            label.isAccessibilityElement = YES;
            label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1];
            label.textAlignment = NSTextAlignmentCenter;
            [headings addArrangedSubview:label];
        }
        [self.grid addArrangedSubview:headings];
    }
    for (NSInteger row = 0; scale != 0 && row < rows; row++) {
        UIStackView *week = [UIStackView new];
        week.distribution = UIStackViewDistributionFillEqually;
        [week.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
        for (NSInteger column = 0; column < columns; column++) {
            NSInteger index = row * columns + column;
            NSInteger dayIndex = index - offset;
            if (scale != 3 && (dayIndex < 0 || dayIndex >= (NSInteger)days)) {
                [week addArrangedSubview:[UIView new]];
                continue;
            }
            NSDate *date = scale == 3 ?
                [self.calendar dateFromPersianYear:p.year month:index + 1 day:1 hour:12 minute:0] :
                [self offsetDate:gridStart days:dayIndex];
            if (!date) {
                [week addArrangedSubview:[UIView new]];
                continue;
            }
            NSDateComponents *parts = [self.calendar persianComponents:date];
            NSDate *end = [self offsetDate:date days:1];
            BOOL hasEvent = NO;
            for (EKEvent *event in rangeEvents) {
                if ([event.startDate compare:end] == NSOrderedAscending &&
                    ([event.endDate compare:date] == NSOrderedDescending ||
                     [self.calendar.persian isDate:event.startDate inSameDayAsDate:date])) { hasEvent = YES; break; }
            }
            NSArray *occasions = scale == 3 ? @[] : [SHMHolidays occasionsOn:date calendar:self.calendar settings:self.settings];
            NSString *title = scale == 3 ? SHMMonth(index + 1, self.settings[@"language"]) : [self number:parts.day];
            if (hasEvent) title = [title stringByAppendingString:@"•"];
            UIButton *button = [self button:title action:@selector(selectGridDate:)];
            button.tag = index;
            dates[@(index)] = date;
            button.accessibilityLabel = [NSString stringWithFormat:@"%@ %@", [self number:parts.day],
                SHMMonth(parts.month, self.settings[@"language"])];
            if (hasEvent) button.accessibilityValue = [self localized:@"Calendar events"];
            if ([self.calendar.persian isDate:date inSameDayAsDate:NSDate.date] ||
                [self.calendar.persian isDate:date inSameDayAsDate:self.selected]) {
                button.backgroundColor = [self.view.tintColor colorWithAlphaComponent:0.14];
                button.layer.cornerRadius = 7;
                if ([self.calendar.persian isDate:date inSameDayAsDate:self.selected]) button.accessibilityTraits |= UIAccessibilityTraitSelected;
            }
            if ([self.settings[@"weekend"] containsObject:@(parts.weekday)] || occasions.count) {
                NSString *category = occasions.firstObject[@"category"];
                UIColor *color = [category isEqual:@"cultural"] ? [UIColor colorWithRed:0.55 green:0.28 blue:0.0 alpha:1] :
                    [category isEqual:@"national"] ? [UIColor colorWithRed:0 green:0.40 blue:0.32 alpha:1] :
                    [category isEqual:@"religious"] ? [UIColor colorWithRed:0.42 green:0.22 blue:0.63 alpha:1] :
                    [category isEqual:@"personal"] ? self.view.tintColor : [UIColor colorWithRed:0.72 green:0.15 blue:0.16 alpha:1];
                [button setTitleColor:color forState:UIControlStateNormal];
            }
            [week addArrangedSubview:button];
        }
        [self.grid addArrangedSubview:week];
    }
    self.gridDates = [dates copy];

    UILabel *selection = [UILabel new];
    selection.numberOfLines = 0;
    selection.textAlignment = NSTextAlignmentCenter;
    NSMutableDictionary *format = [self.settings mutableCopy];
    if ([format[@"mode"] integerValue] == SHMCalendarOriginal) format[@"mode"] = @(SHMCalendarPersian);
    selection.text = SHMFormattedDate(self.selected, NSDate.date, format, NO);
    UIScrollView *toolScroll = [UIScrollView new];
    toolScroll.showsHorizontalScrollIndicator = NO;
    NSArray<UIButton *> *tools = @[
        [self button:[self localized:@"Today"] action:@selector(today)],
        [self button:[self localized:@"Go to date"] action:@selector(jump)],
        [self button:[self localized:[self isSelectedDateBookmarked] ? @"Remove bookmark" : @"Bookmark day"] action:@selector(toggleBookmark)],
        [self button:[self localized:@"Share date"] action:@selector(shareSelectedDate)],
        [self button:[self localized:@"Convert copied date"] action:@selector(convertCopiedDate)],
        [self button:[self localized:@"Photos on this day"] action:@selector(openPhotosForSelectedDay)],
        [self button:[self localized:@"Compare destination time"] action:@selector(compareDestinationTimeZone)],
        [self button:[self localized:@"Date tools"] action:@selector(openDateTools)]
    ];
    NSArray<NSNumber *> *toolWidths = @[@78, @108, @126, @94, @132, @122, @162, @92];
    CGFloat toolX = 0;
    for (NSUInteger index = 0; index < tools.count; index++) {
        UIButton *tool = tools[index];
        CGFloat width = toolWidths[index].doubleValue;
        tool.frame = CGRectMake(toolX, 0, width, 44);
        [toolScroll addSubview:tool];
        toolX += width + 4;
    }
    toolScroll.contentSize = CGSizeMake(toolX, 44);
    [toolScroll.heightAnchor constraintEqualToConstant:44].active = YES;
    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[navigation,self.scale,self.grid,selection,toolScroll]];
    header.axis = UILayoutConstraintAxisVertical;
    header.spacing = 8;
    header.layoutMarginsRelativeArrangement = YES;
    header.layoutMargins = UIEdgeInsetsMake(6, 12, 6, 12);
    CGFloat width = CGRectGetWidth(self.tableView.bounds);
    if (width <= 0) width = 320;
    CGFloat height = [header systemLayoutSizeFittingSize:CGSizeMake(width, 0)
        withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel].height;
    header.frame = CGRectMake(0, 0, width, ceil(height));
    self.tableView.tableHeaderView = header;
    [self.tableView reloadData];
}
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    [coordinator animateAlongsideTransition:nil completion:^(__unused id<UIViewControllerTransitionCoordinatorContext> context) {
        [self rebuild];
    }];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 4; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return self.occasions.count;
    if (section == 1) return self.events.count;
    if (section == 2) return [self savedBookmarks].count;
    return self.memoryDates.count;
}
- (NSString *)tableView:(UITableView *)table titleForHeaderInSection:(NSInteger)section {
    if (section == 0 && self.occasions.count) return [self localized:@"Occasions"];
    if (section == 1 && self.events.count) return [self localized:@"Calendar events"];
    if (section == 2 && [self savedBookmarks].count) return [self localized:@"Bookmarked days"];
    if (section == 3 && self.memoryDates.count) return [self localized:@"Same day in previous years"];
    return nil;
}
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)index {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    if (index.section == 0) {
        NSDictionary *occasion = self.occasions[index.row];
        cell.textLabel.text = occasion[self.settings[@"language"]] ?: occasion[@"en"];
        cell.textLabel.numberOfLines = 0;
        NSString *status = occasion[@"status"];
        NSString *category = [self localized:[occasion[@"category"] capitalizedString]];
        cell.detailTextLabel.text = [status isEqual:@"estimated"] ?
            [NSString stringWithFormat:@"%@ · %@", category, [self localized:@"Estimated"]] : category;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else if (index.section == 1) {
        EKEvent *event = self.events[index.row];
        cell.textLabel.text = event.title;
        cell.detailTextLabel.text = event.isAllDay ? [self localized:@"All-day"] :
            [NSString stringWithFormat:@"%@ · %@", SHMFormattedDate(event.startDate, NSDate.date,
                @{@"mode":@(SHMCalendarPersian), @"language": self.settings[@"language"], @"digits":self.settings[@"digits"],
                  @"tehran":self.settings[@"tehran"]}, YES), SHMFormattedTime(event.startDate, self.settings)];
        cell.accessoryType = [self supportsPersianEdit:event] ?
            UITableViewCellAccessoryDetailDisclosureButton : UITableViewCellAccessoryDisclosureIndicator;
    } else if (index.section == 2) {
        NSDictionary *entry = [self savedBookmarks][index.row];
        NSDate *date = [NSDate dateWithTimeIntervalSinceReferenceDate:[entry[@"date"] doubleValue]];
        cell.textLabel.text = SHMFormattedDate(date, NSDate.date, self.settings, NO);
        cell.detailTextLabel.text = [entry[@"title"] isKindOfClass:NSString.class] ? entry[@"title"] : nil;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else {
        NSDate *date = self.memoryDates[index.row];
        cell.textLabel.text = SHMFormattedDate(date, NSDate.date, self.settings, NO);
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}
- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)index {
    [table deselectRowAtIndexPath:index animated:YES];
    if (index.section == 2) { [self openBookmark:index]; return; }
    if (index.section == 3) {
        self.selected = self.memoryDates[index.row];
        self.followsToday = NO;
        [self rebuild];
        return;
    }
    if (index.section != 1) return;
    EKEventViewController *viewer = [EKEventViewController new];
    viewer.event = self.events[index.row];
    viewer.allowsEditing = viewer.event.calendar.allowsContentModifications;
    [self.navigationController pushViewController:viewer animated:YES];
}
- (BOOL)tableView:(UITableView *)table canEditRowAtIndexPath:(NSIndexPath *)index {
    return index.section == 2;
}
- (void)tableView:(UITableView *)table commitEditingStyle:(UITableViewCellEditingStyle)style
    forRowAtIndexPath:(NSIndexPath *)index {
    if (style != UITableViewCellEditingStyleDelete || index.section != 2) return;
    NSMutableArray *bookmarks = [[self savedBookmarks] mutableCopy];
    if (index.row >= (NSInteger)bookmarks.count) return;
    [bookmarks removeObjectAtIndex:index.row];
    [NSUserDefaults.standardUserDefaults setObject:[bookmarks copy] forKey:@"org.shamsara.calendar.bookmarks"];
    [NSUserDefaults.standardUserDefaults synchronize];
    [self rebuild];
}
- (BOOL)supportsPersianEdit:(EKEvent *)event {
    return event.calendar.allowsContentModifications && event.eventIdentifier.length && !event.isAllDay &&
        !event.hasRecurrenceRules && !event.isDetached && !event.hasAttendees;
}
- (void)tableView:(UITableView *)table accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)index {
    if (index.section != 1 || index.row >= (NSInteger)self.events.count) return;
    EKEvent *source = self.events[index.row];
    if (![self supportsPersianEdit:source]) return;
    NSString *identifier = source.eventIdentifier;
    NSTimeZone *zone = source.timeZone ?: NSTimeZone.localTimeZone;
    SHMDatePicker *picker = [[SHMDatePicker alloc] initWithDate:source.startDate minimum:nil maximum:nil
        timeZone:zone settings:self.settings completion:^(NSDate *date) {
            EKEventStore *store = [EKEventStore new];
            EKEvent *event = [store eventWithIdentifier:identifier];
            if (![self supportsPersianEdit:event] || ![event.startDate isEqualToDate:source.startDate] ||
                ![event.endDate isEqualToDate:source.endDate] || (event.lastModifiedDate != source.lastModifiedDate &&
                 ![event.lastModifiedDate isEqualToDate:source.lastModifiedDate])) {
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Event changed"]
                    message:[self localized:@"Reopen the event before editing its date."] preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
                [self rebuild];
                [self presentViewController:alert animated:YES completion:nil];
                return;
            }
            NSTimeInterval duration = [event.endDate timeIntervalSinceDate:event.startDate];
            event.startDate = date;
            event.endDate = [date dateByAddingTimeInterval:duration];
            self.editingStore = store;
            [self presentEditorForEvent:event store:store];
        }];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:picker] animated:YES completion:nil];
}
- (void)addEvent {
    SHMDatePicker *picker = [[SHMDatePicker alloc] initWithDate:self.selected minimum:nil maximum:nil
        timeZone:NSTimeZone.localTimeZone settings:self.settings completion:^(NSDate *date) {
            EKEvent *event = [EKEvent eventWithEventStore:self.store];
            event.calendar = self.store.defaultCalendarForNewEvents;
            if (!event.calendar.allowsContentModifications) return;
            event.startDate = date;
            event.endDate = [date dateByAddingTimeInterval:3600];
            [self presentEditorForEvent:event store:self.store];
        }];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:picker] animated:YES completion:nil];
}
- (void)presentEditorForEvent:(EKEvent *)event store:(EKEventStore *)store {
    EKEventEditViewController *editor = [EKEventEditViewController new];
    editor.eventStore = store;
    editor.event = event;
    editor.editViewDelegate = self;
    [self presentViewController:editor animated:YES completion:nil];
}
- (void)eventEditViewController:(EKEventEditViewController *)controller didCompleteWithAction:(EKEventEditViewAction)action {
    [controller dismissViewControllerAnimated:YES completion:^{
        self.editingStore = nil;
        [self rebuild];
    }];
}
@end
