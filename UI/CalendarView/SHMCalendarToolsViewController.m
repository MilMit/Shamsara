#import "SHMCalendarToolsViewController.h"
#import "../DatePicker/SHMDatePicker.h"
#import "../../Core/Calendar/SHMDateParser.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Holidays/SHMHolidays.h"
#import <EventKitUI/EventKitUI.h>

@interface SHMCalendarToolsViewController ()
@property(nonatomic) NSDictionary *settings;
@property(nonatomic) SHMCalendar *calendar;
@property(nonatomic) EKEventStore *eventStore;
@property(nonatomic) NSDate *selectedDate;
@property(nonatomic) NSArray<EKEvent *> *events;
@property(nonatomic) NSArray<NSDictionary *> *occasions;
@property(nonatomic, copy) void (^openDate)(NSDate *date);
@end

@interface SHMBatchDateViewController : UIViewController <UITextViewDelegate>
@property(nonatomic) NSDictionary *settings;
@property(nonatomic) NSTimeZone *timeZone;
@property(nonatomic) UITextView *input;
@property(nonatomic) UITextView *output;
- (instancetype)initWithSettings:(NSDictionary *)settings timeZone:(NSTimeZone *)timeZone;
@end

@interface SHMAnnualEventsController : UITableViewController
@property(nonatomic) NSDictionary *settings;
@property(nonatomic) SHMCalendar *calendar;
@property(nonatomic) EKEventStore *store;
@property(nonatomic) NSArray<NSDictionary *> *rows;
- (instancetype)initWithSettings:(NSDictionary *)settings calendar:(SHMCalendar *)calendar store:(EKEventStore *)store;
@end

@interface SHMDayTimelineController : UITableViewController
@property(nonatomic) NSDictionary *settings;
@property(nonatomic) SHMCalendar *calendar;
@property(nonatomic) NSDate *date;
@property(nonatomic) NSArray<NSDictionary *> *rows;
- (instancetype)initWithDate:(NSDate *)date settings:(NSDictionary *)settings calendar:(SHMCalendar *)calendar
                      events:(NSArray<EKEvent *> *)events occasions:(NSArray<NSDictionary *> *)occasions;
@end

@implementation SHMCalendarToolsViewController
- (instancetype)initWithSettings:(NSDictionary *)settings calendar:(SHMCalendar *)calendar
                      eventStore:(EKEventStore *)eventStore selectedDate:(NSDate *)date
                          events:(NSArray<EKEvent *> *)events occasions:(NSArray<NSDictionary *> *)occasions
                       openDate:(void (^)(NSDate *))openDate {
    if ((self = [super initWithStyle:UITableViewStyleGrouped])) {
        _settings = settings;
        _calendar = calendar;
        _eventStore = eventStore;
        _selectedDate = date;
        _events = events ?: @[];
        _occasions = occasions ?: @[];
        _openDate = [openDate copy];
        self.title = SHMLocal(@"Date tools", settings[@"language"]);
    }
    return self;
}
- (NSString *)localized:(NSString *)key { return SHMLocal(key, self.settings[@"language"]); }
- (NSArray<NSString *> *)toolNames {
    return @[@"Date range calculator", @"Quick date search", @"Batch date conversion", @"Annual event forecast", @"Day timeline"];
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return [self toolNames].count; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)index {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    NSString *name = [self toolNames][index.row];
    cell.textLabel.text = [self localized:name];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    if (index.row == 3 && !self.eventStore) cell.detailTextLabel.text = [self localized:@"Calendar read access is unavailable"];
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)index {
    [tableView deselectRowAtIndexPath:index animated:YES];
    switch (index.row) {
        case 0: [self startRangeSelection]; break;
        case 1: [self quickDateSearch]; break;
        case 2: [self presentViewController:[[UINavigationController alloc] initWithRootViewController:
            [[SHMBatchDateViewController alloc] initWithSettings:self.settings timeZone:self.calendar.timeZone]] animated:YES completion:nil]; break;
        case 3: [self showAnnualEvents]; break;
        case 4: {
            SHMDayTimelineController *timeline = [[SHMDayTimelineController alloc] initWithDate:self.selectedDate
                settings:self.settings calendar:self.calendar events:self.events occasions:self.occasions];
            [self.navigationController pushViewController:timeline animated:YES];
        } break;
        default: break;
    }
}
- (void)presentDatePicker:(NSDate *)date completion:(void (^)(NSDate *))completion {
    SHMDatePicker *picker = [[SHMDatePicker alloc] initWithDate:date minimum:nil maximum:nil
        timeZone:self.calendar.timeZone settings:self.settings completion:completion];
    [self presentViewController:[[UINavigationController alloc] initWithRootViewController:picker] animated:YES completion:nil];
}
- (void)startRangeSelection {
    [self presentDatePicker:self.selectedDate completion:^(NSDate *start) {
        [self presentDatePicker:start completion:^(NSDate *end) { [self showRange:start end:end]; }];
    }];
}
- (void)showRange:(NSDate *)first end:(NSDate *)last {
    NSDate *start = [self.calendar.persian startOfDayForDate:first];
    NSDate *end = [self.calendar.persian startOfDayForDate:last];
    if ([start compare:end] == NSOrderedDescending) { NSDate *swap = start; start = end; end = swap; }
    NSInteger elapsed = [[self.calendar.persian components:NSCalendarUnitDay fromDate:start toDate:end options:0] day];
    if (elapsed < 0 || elapsed > 36525) {
        [self showMessage:[self localized:@"Choose a range of ten years or less."] title:[self localized:@"Date range"]];
        return;
    }
    NSDateComponents *duration = [self.calendar.persian components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay
        fromDate:start toDate:end options:0];
    NSInteger workdays = 0, weekends = 0, holidays = 0;
    for (NSInteger offset = 0; offset <= elapsed; offset++) {
        NSDate *day = [self.calendar.persian dateByAddingUnit:NSCalendarUnitDay value:offset toDate:start options:0];
        NSInteger weekday = [self.calendar persianComponents:day].weekday;
        NSArray *dayOccasions = [SHMHolidays occasionsOn:day calendar:self.calendar settings:self.settings];
        if ([self.settings[@"weekend"] containsObject:@(weekday)]) weekends++;
        else if (dayOccasions.count) holidays++;
        else workdays++;
    }
    NSString *message = [NSString stringWithFormat:
        @"%@\n%@ %@ · %@ %@ · %@ %@\n%@ %@\n%@ %@ · %@ %@",
        [NSString stringWithFormat:@"%@ — %@", SHMFormattedDate(start, NSDate.date, self.settings, NO),
            SHMFormattedDate(end, NSDate.date, self.settings, NO)],
        [self number:duration.year], [self localized:@"years"], [self number:duration.month], [self localized:@"months"],
        [self number:duration.day], [self localized:@"days"], [self number:elapsed + 1], [self localized:@"Total days"],
        [self number:workdays], [self localized:@"Working days"], [self number:weekends], [self localized:@"Weekend days"]];
    if (holidays) message = [message stringByAppendingFormat:@"\n%@ %@", [self number:holidays], [self localized:@"Holiday days"]];
    [self showMessage:message title:[self localized:@"Date range"]];
}
- (NSString *)number:(NSInteger)value { return SHMNumber([NSString stringWithFormat:@"%ld", (long)value], [self.settings[@"digits"] integerValue]); }
- (void)quickDateSearch {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[self localized:@"Quick date search"]
        message:[self localized:@"Try 45 days later, اول مهر, or نوروز سال بعد."] preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) { field.placeholder = [self localized:@"Enter a date or phrase"]; }];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Cancel"] style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"Find date"] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSDate *date = SHMDateFromText(alert.textFields.firstObject.text, self.selectedDate, self.calendar.timeZone);
        if (!date) { [self showMessage:[self localized:@"Date not recognized"] title:[self localized:@"Quick date search"]]; return; }
        NSString *result = SHMFormattedDate(date, NSDate.date, self.settings, NO);
        UIAlertController *found = [UIAlertController alertControllerWithTitle:result message:nil preferredStyle:UIAlertControllerStyleAlert];
        [found addAction:[UIAlertAction actionWithTitle:[self localized:@"Cancel"] style:UIAlertActionStyleCancel handler:nil]];
        [found addAction:[UIAlertAction actionWithTitle:[self localized:@"Open date"] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
            if (self.openDate) self.openDate(date);
            [self.navigationController popToRootViewControllerAnimated:YES];
        }]];
        [self presentViewController:found animated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)showAnnualEvents {
    if (!self.eventStore) {
        [self showMessage:[self localized:@"Calendar read access is unavailable"] title:[self localized:@"Annual event forecast"]];
        return;
    }
    SHMAnnualEventsController *controller = [[SHMAnnualEventsController alloc] initWithSettings:self.settings
        calendar:self.calendar store:self.eventStore];
    [self.navigationController pushViewController:controller animated:YES];
}
- (void)showMessage:(NSString *)message title:(NSString *)title {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:[self localized:@"OK"] style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end

@implementation SHMBatchDateViewController
- (instancetype)initWithSettings:(NSDictionary *)settings timeZone:(NSTimeZone *)timeZone {
    if ((self = [super initWithNibName:nil bundle:nil])) { _settings = settings; _timeZone = timeZone; }
    return self;
}
- (NSString *)localized:(NSString *)key { return SHMLocal(key, self.settings[@"language"]); }
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [self localized:@"Batch date conversion"];
    self.view.backgroundColor = UIColor.groupTableViewBackgroundColor;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
        target:self action:@selector(close)];
    self.input = [UITextView new];
    self.input.backgroundColor = UIColor.whiteColor;
    self.input.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.input.layer.cornerRadius = 8;
    self.output = [UITextView new];
    self.output.editable = NO;
    self.output.backgroundColor = UIColor.whiteColor;
    self.output.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.output.layer.cornerRadius = 8;
    UIButton *(^button)(NSString *, SEL) = ^UIButton *(NSString *title, SEL action) {
        UIButton *value = [UIButton buttonWithType:UIButtonTypeSystem];
        [value setTitle:[self localized:title] forState:UIControlStateNormal];
        [value addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
        [value.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
        return value;
    };
    UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[
        button(@"Paste dates", @selector(paste)), button(@"Convert", @selector(convert)), button(@"Copy result", @selector(copyResult))]];
    actions.distribution = UIStackViewDistributionFillEqually;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.input, actions, self.output]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:safe.topAnchor constant:10],
        [stack.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-10],
        [stack.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:12],
        [stack.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-12],
        [self.input.heightAnchor constraintEqualToAnchor:self.output.heightAnchor]
    ]];
    self.input.text = @"";
    self.output.text = [self localized:@"One date per line"];
}
- (void)paste { self.input.text = UIPasteboard.generalPasteboard.string ?: @""; }
- (void)convert {
    NSMutableArray *results = [NSMutableArray array];
    NSArray *lines = [self.input.text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet];
    for (NSString *line in lines) {
        NSString *trimmed = [line stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (!trimmed.length) continue;
        NSDate *date = SHMDateFromText(trimmed, NSDate.date, self.timeZone);
        if (!date) { [results addObject:[NSString stringWithFormat:@"%@ → %@", trimmed, [self localized:@"Date not recognized"]]]; continue; }
        NSMutableDictionary *persian = [self.settings mutableCopy]; persian[@"mode"] = @(SHMCalendarPersian);
        NSMutableDictionary *gregorian = [self.settings mutableCopy]; gregorian[@"mode"] = @(SHMCalendarGregorian);
        [results addObject:[NSString stringWithFormat:@"%@\n%@ · %@", trimmed,
            SHMFormattedDate(date, date, persian, NO), SHMFormattedDate(date, date, gregorian, NO)]];
    }
    self.output.text = results.count ? [results componentsJoinedByString:@"\n\n"] : [self localized:@"No dates found"];
}
- (void)copyResult { UIPasteboard.generalPasteboard.string = self.output.text; }
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
@end

@implementation SHMAnnualEventsController
- (instancetype)initWithSettings:(NSDictionary *)settings calendar:(SHMCalendar *)calendar store:(EKEventStore *)store {
    if ((self = [super initWithStyle:UITableViewStyleGrouped])) { _settings = settings; _calendar = calendar; _store = store; self.title = SHMLocal(@"Annual event forecast", settings[@"language"]); }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    NSDate *start = NSDate.date;
    NSDate *end = [self.calendar.gregorian dateByAddingUnit:NSCalendarUnitYear value:2 toDate:start options:0];
    NSArray<EKEvent *> *events = [self.store eventsMatchingPredicate:[self.store predicateForEventsWithStartDate:start endDate:end calendars:nil]];
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for (EKEvent *event in events) {
        BOOL yearly = NO;
        for (EKRecurrenceRule *rule in event.recurrenceRules) if (rule.frequency == EKRecurrenceFrequencyYearly) { yearly = YES; break; }
        if (!yearly) continue;
        NSString *identifier = event.calendarItemIdentifier ?: [NSString stringWithFormat:@"%@-%@", event.title ?: @"", event.startDate];
        if ([seen containsObject:identifier]) continue;
        [seen addObject:identifier];
        NSTimeZone *eventZone = event.timeZone ?: NSTimeZone.localTimeZone;
        NSCalendar *gregorian = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        gregorian.timeZone = eventZone;
        NSDate *next = [gregorian dateByAddingUnit:NSCalendarUnitYear value:1 toDate:event.startDate options:0];
        NSDateComponents *firstPersian = [self.calendar persianComponents:event.startDate];
        NSDateComponents *nextPersian = next ? [self.calendar persianComponents:next] : nil;
        BOOL shifted = nextPersian && (firstPersian.month != nextPersian.month || firstPersian.day != nextPersian.day);
        NSString *firstText = SHMFormattedDate(event.startDate, NSDate.date, self.settings, NO);
        NSString *nextText = next ? SHMFormattedDate(next, NSDate.date, self.settings, NO) : @"";
        [rows addObject:@{@"title": event.title ?: SHMLocal(@"Untitled event", self.settings[@"language"]),
            @"detail": [NSString stringWithFormat:@"%@\n%@ %@", firstText ?: @"", SHMLocal(@"Next year", self.settings[@"language"]), nextText ?: @""],
            @"shifted": @(shifted), @"date": event.startDate}];
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"date"] compare:b[@"date"]];
    }];
    self.rows = [rows copy];
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return MAX(1, self.rows.count); }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)index {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.numberOfLines = 0;
    if (!self.rows.count) { cell.textLabel.text = SHMLocal(@"No annual events found", self.settings[@"language"]); cell.selectionStyle = UITableViewCellSelectionStyleNone; return cell; }
    NSDictionary *row = self.rows[index.row];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = [row[@"shifted"] boolValue] ?
        [NSString stringWithFormat:@"%@\n%@", row[@"detail"], SHMLocal(@"Solar date shifts next year", self.settings[@"language"])] : row[@"detail"];
    return cell;
}
@end

@implementation SHMDayTimelineController
- (instancetype)initWithDate:(NSDate *)date settings:(NSDictionary *)settings calendar:(SHMCalendar *)calendar
                      events:(NSArray<EKEvent *> *)events occasions:(NSArray<NSDictionary *> *)occasions {
    if ((self = [super initWithStyle:UITableViewStyleGrouped])) {
        _date = date; _settings = settings; _calendar = calendar;
        self.title = SHMLocal(@"Day timeline", settings[@"language"]);
        NSMutableArray *rows = [NSMutableArray array];
        for (NSDictionary *occasion in occasions) [rows addObject:@{@"kind": @"occasion", @"value": occasion, @"date": date}];
        for (EKEvent *event in events) [rows addObject:@{@"kind": @"event", @"value": event, @"date": event.startDate ?: date}];
        [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            if ([a[@"kind"] isEqual:@"occasion"] && [b[@"kind"] isEqual:@"event"]) return NSOrderedAscending;
            if ([a[@"kind"] isEqual:@"event"] && [b[@"kind"] isEqual:@"occasion"]) return NSOrderedDescending;
            return [a[@"date"] compare:b[@"date"]];
        }];
        _rows = [rows copy];
    }
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:SHMLocal(@"Photos", self.settings[@"language"])
        style:UIBarButtonItemStylePlain target:self action:@selector(openPhotos)];
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return MAX(1, self.rows.count); }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)index {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.textLabel.numberOfLines = 0; cell.detailTextLabel.numberOfLines = 0;
    if (!self.rows.count) { cell.textLabel.text = SHMLocal(@"No events or occasions", self.settings[@"language"]); return cell; }
    NSDictionary *row = self.rows[index.row];
    if ([row[@"kind"] isEqual:@"occasion"]) {
        NSDictionary *occasion = row[@"value"];
        cell.textLabel.text = occasion[self.settings[@"language"]] ?: occasion[@"en"];
        cell.detailTextLabel.text = SHMLocal([occasion[@"category"] capitalizedString], self.settings[@"language"]);
    } else {
        EKEvent *event = row[@"value"];
        cell.textLabel.text = event.title;
        cell.detailTextLabel.text = event.isAllDay ? SHMLocal(@"All-day", self.settings[@"language"]) :
            [NSString stringWithFormat:@"%@ · %@", SHMFormattedTime(event.startDate, self.settings), SHMFormattedDate(event.startDate, NSDate.date, self.settings, YES)];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)index {
    [tableView deselectRowAtIndexPath:index animated:YES];
    if (index.row >= (NSInteger)self.rows.count || ![self.rows[index.row][@"kind"] isEqual:@"event"]) return;
    EKEventViewController *viewer = [EKEventViewController new];
    viewer.event = self.rows[index.row][@"value"];
    [self.navigationController pushViewController:viewer animated:YES];
}
- (void)openPhotos {
    NSURLComponents *url = [NSURLComponents componentsWithString:@"photos-redirect://shamsara-day"];
    url.queryItems = @[[NSURLQueryItem queryItemWithName:@"date" value:[NSString stringWithFormat:@"%.0f", self.date.timeIntervalSinceReferenceDate]]];
    if (url.URL) [UIApplication.sharedApplication openURL:url.URL options:@{} completionHandler:nil];
}
@end
