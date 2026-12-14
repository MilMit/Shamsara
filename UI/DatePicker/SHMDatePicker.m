#import "SHMDatePicker.h"
#import "../../Core/Formatting/SHMFormat.h"

@interface SHMDatePicker () <UIPickerViewDelegate, UIPickerViewDataSource>
@property(nonatomic) UIPickerView *picker;
@property(nonatomic) UILabel *preview;
@property(nonatomic) UIDatePicker *time;
@property(nonatomic) SHMCalendar *calendar;
@property(nonatomic) NSDate *initial;
@property(nonatomic) NSDate *minimum;
@property(nonatomic) NSDate *maximum;
@property(nonatomic) NSDictionary *settings;
@property(nonatomic, copy) void (^completion)(NSDate *);
@property(nonatomic) NSInteger firstYear;
@property(nonatomic) NSInteger lastYear;
@end

@implementation SHMDatePicker
- (instancetype)initWithDate:(NSDate *)date minimum:(NSDate *)minimum maximum:(NSDate *)maximum
                    timeZone:(NSTimeZone *)timeZone settings:(NSDictionary *)settings
                  completion:(void (^)(NSDate *))completion {
    if ((self = [super initWithNibName:nil bundle:nil])) {
        _calendar = [[SHMCalendar alloc] initWithTimeZone:timeZone firstWeekday:7];
        _initial = date;
        _minimum = minimum;
        _maximum = maximum;
        _settings = settings;
        _completion = [completion copy];
        _firstYear = minimum ? [_calendar persianComponents:minimum].year : 1200;
        _lastYear = maximum ? [_calendar persianComponents:maximum].year : 1700;
        _lastYear = MAX(_firstYear, _lastYear);
    }
    return self;
}
- (NSString *)localized:(NSString *)key { return SHMLocal(key, self.settings[@"language"]); }
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [self localized:@"Persian date"];
    self.view.backgroundColor = UIColor.groupTableViewBackgroundColor;
    self.view.semanticContentAttribute = [self.settings[@"language"] isEqual:@"fa"] ?
        UISemanticContentAttributeForceRightToLeft : UISemanticContentAttributeForceLeftToRight;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
        target:self action:@selector(cancel)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
        target:self action:@selector(confirm)];
    self.picker = [UIPickerView new];
    self.picker.dataSource = self;
    self.picker.delegate = self;
    self.picker.accessibilityLabel = [self localized:@"Persian date"];
    self.time = [UIDatePicker new];
    self.time.datePickerMode = UIDatePickerModeTime;
    self.time.timeZone = self.calendar.timeZone;
    self.time.locale = [NSLocale localeWithLocaleIdentifier:[self.settings[@"language"] isEqual:@"fa"] ?
        ([self.settings[@"time24"] boolValue] ? @"fa_IR" : @"fa_IR@hours=h12") :
        ([self.settings[@"time24"] boolValue] ? @"en_GB" : @"en_US")];
    self.time.accessibilityLabel = [self localized:@"Time"];
    [self.time addTarget:self action:@selector(updatePreview) forControlEvents:UIControlEventValueChanged];
    self.preview = [UILabel new];
    self.preview.textAlignment = NSTextAlignmentCenter;
    self.preview.numberOfLines = 0;
    self.preview.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.preview.adjustsFontForContentSizeCategory = YES;
    UIButton *today = [UIButton buttonWithType:UIButtonTypeSystem];
    [today setTitle:[self localized:@"Today"] forState:UIControlStateNormal];
    [today addTarget:self action:@selector(today) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.picker, self.time, self.preview, today]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    UIScrollView *scroll = [UIScrollView new];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    [scroll addSubview:stack];
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:8],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-12],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:8],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-8],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-16],
        [self.picker.heightAnchor constraintEqualToConstant:160],
        [self.time.heightAnchor constraintEqualToConstant:150],
        [today.heightAnchor constraintGreaterThanOrEqualToConstant:44]
    ]];
    [self selectDate:self.initial ?: NSDate.date];
}
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView *)picker { return 3; }
- (NSInteger)selectedYear { return self.firstYear + MAX(0, [self.picker selectedRowInComponent:0]); }
- (NSInteger)selectedMonth { return 1 + MAX(0, [self.picker selectedRowInComponent:1]); }
- (NSInteger)pickerView:(UIPickerView *)picker numberOfRowsInComponent:(NSInteger)component {
    if (component == 0) return self.lastYear - self.firstYear + 1;
    if (component == 1) return 12;
    return [self.calendar daysInPersianYear:self.selectedYear month:self.selectedMonth];
}
- (CGFloat)pickerView:(UIPickerView *)picker widthForComponent:(NSInteger)component {
    return component == 1 ? 108 : 73;
}
- (NSString *)pickerView:(UIPickerView *)picker titleForRow:(NSInteger)row forComponent:(NSInteger)component {
    if (component == 1) return SHMMonth(row + 1, self.settings[@"language"]);
    NSInteger number = component == 0 ? self.firstYear + row : row + 1;
    return SHMNumber([NSString stringWithFormat:@"%ld", (long)number], [self.settings[@"digits"] integerValue]);
}
- (void)pickerView:(UIPickerView *)picker didSelectRow:(NSInteger)row inComponent:(NSInteger)component {
    if (component < 2) {
        NSInteger previous = MAX(0, [picker selectedRowInComponent:2]);
        [picker reloadComponent:2];
        [picker selectRow:MIN(previous, [self pickerView:picker numberOfRowsInComponent:2] - 1) inComponent:2 animated:NO];
    }
    [self updatePreview];
}
- (void)selectDate:(NSDate *)date {
    if (self.minimum && [date compare:self.minimum] == NSOrderedAscending) date = self.minimum;
    if (self.maximum && [date compare:self.maximum] == NSOrderedDescending) date = self.maximum;
    NSDateComponents *parts = [self.calendar persianComponents:date];
    NSInteger year = MIN(MAX(parts.year, self.firstYear), self.lastYear);
    [self.picker selectRow:year - self.firstYear inComponent:0 animated:NO];
    [self.picker selectRow:parts.month - 1 inComponent:1 animated:NO];
    [self.picker reloadComponent:2];
    [self.picker selectRow:MIN(parts.day, (NSInteger)[self.calendar daysInPersianYear:year month:parts.month]) - 1
              inComponent:2 animated:NO];
    self.time.date = date;
    [self updatePreview];
}
- (NSDate *)selection {
    NSDateComponents *time = [self.calendar persianComponents:self.time.date];
    NSDate *date = [self.calendar dateFromPersianYear:self.selectedYear month:self.selectedMonth
        day:[self.picker selectedRowInComponent:2] + 1 hour:time.hour minute:time.minute];
    if (!date || (self.minimum && [date compare:self.minimum] == NSOrderedAscending) ||
        (self.maximum && [date compare:self.maximum] == NSOrderedDescending)) return nil;
    return date;
}
- (void)updatePreview {
    NSDate *date = self.selection;
    self.navigationItem.rightBarButtonItem.enabled = date != nil;
    if (!date) {
        self.preview.text = [self localized:@"Choose a valid date and time"];
        return;
    }
    NSMutableDictionary *settings = [self.settings mutableCopy];
    settings[@"mode"] = @(SHMCalendarPersianFirst);
    settings[@"tehran"] = @NO;
    NSDateComponents *p = [self.calendar persianComponents:date];
    NSDateComponents *g = [self.calendar.gregorian components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:date];
    NSString *persian = [NSString stringWithFormat:@"%ld %@ %ld", (long)p.day, SHMMonth(p.month, settings[@"language"]), (long)p.year];
    NSString *gregorian = [NSString stringWithFormat:@"%04ld/%02ld/%02ld", (long)g.year, (long)g.month, (long)g.day];
    NSDateFormatter *clock = [NSDateFormatter new];
    clock.locale = [NSLocale localeWithLocaleIdentifier:[settings[@"language"] isEqual:@"fa"] ?
        ([settings[@"time24"] boolValue] ? @"fa_IR" : @"fa_IR@hours=h12") :
        ([settings[@"time24"] boolValue] ? @"en_GB" : @"en_US")];
    clock.dateStyle = NSDateFormatterNoStyle;
    clock.timeStyle = [settings[@"time24"] boolValue] ? NSDateFormatterShortStyle : NSDateFormatterShortStyle;
    NSMutableArray<NSString *> *lines = [NSMutableArray arrayWithObject:[NSString stringWithFormat:@"\u2068%@\u2069\n\u2066%@\u2069",
        SHMNumber(persian, [settings[@"digits"] integerValue]), gregorian]];
    NSMutableArray<NSDictionary *> *zones = [NSMutableArray arrayWithArray:@[
        @{ @"title": [self localized:@"Event time zone"], @"zone": self.calendar.timeZone ?: NSTimeZone.localTimeZone },
        @{ @"title": [self localized:@"Device local time"], @"zone": NSTimeZone.localTimeZone },
        @{ @"title": [self localized:@"Tehran time"], @"zone": [NSTimeZone timeZoneWithName:@"Asia/Tehran"] ?: NSTimeZone.localTimeZone }
    ]];
    NSString *destinationName = [settings[@"timeZone"] isKindOfClass:NSString.class] ? settings[@"timeZone"] : nil;
    NSTimeZone *destination = destinationName.length ? [NSTimeZone timeZoneWithName:destinationName] : nil;
    if (destination && ![destination.name isEqual:self.calendar.timeZone.name]) {
        [zones addObject:@{ @"title": [self localized:@"Destination time zone"], @"zone": destination }];
    }
    for (NSDictionary *entry in zones) {
        NSTimeZone *zone = entry[@"zone"];
        clock.timeZone = zone;
        NSDateFormatter *dateFormatter = [NSDateFormatter new];
        dateFormatter.locale = clock.locale;
        dateFormatter.timeZone = zone;
        dateFormatter.dateStyle = NSDateFormatterMediumStyle;
        dateFormatter.timeStyle = NSDateFormatterNoStyle;
        NSString *zoneDate = [dateFormatter stringFromDate:date];
        NSString *timeText = [clock stringFromDate:date];
        [lines addObject:[NSString stringWithFormat:@"%@ (%@): %@ · %@", entry[@"title"], zone.name,
            zoneDate, timeText]];
    }
    self.preview.text = [lines componentsJoinedByString:@"\n"];
}
- (void)today { [self selectDate:NSDate.date]; }
- (void)cancel { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)confirm {
    NSDate *date = self.selection;
    if (!date) return;
    void (^completion)(NSDate *) = self.completion;
    [self dismissViewControllerAnimated:YES completion:^{ if (completion) completion(date); }];
}
@end
