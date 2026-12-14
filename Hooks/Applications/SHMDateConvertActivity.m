#import "SHMDateConvertActivity.h"
#import "../../Core/Calendar/SHMDateParser.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Core/Preferences/SHMPreferences.h"

static NSString *SHMDateActivityModule(void) {
    NSString *bundle = NSBundle.mainBundle.bundleIdentifier;
    if ([bundle isEqual:@"com.apple.mobilecal"]) return @"calendar";
    if ([bundle isEqual:@"com.apple.mobilesafari"]) return @"safari";
    if ([bundle isEqual:@"com.apple.reminders"]) return @"reminders";
    if ([bundle isEqual:@"com.apple.MobileSMS"]) return @"messages";
    if ([bundle isEqual:@"com.apple.mobilephone"]) return @"phone";
    if ([bundle isEqual:@"com.apple.mobileslideshow"]) return @"photos";
    if ([bundle isEqual:@"com.apple.DocumentsApp"]) return @"files";
    return nil;
}

static NSDate *SHMDateInActivityItems(NSArray *items) {
    NSString *module = SHMDateActivityModule();
    if (!module || ![SHMPreferences isEnabledForModule:module]) return nil;
    NSDictionary *settings = [SHMPreferences settingsForModule:module];
    for (id item in items) {
        NSString *text = nil;
        if ([item isKindOfClass:NSString.class]) text = item;
        else if ([item isKindOfClass:NSAttributedString.class]) text = [item string];
        NSDate *date = SHMDateFromText(text, NSDate.date, SHMDisplayZone(settings));
        if (date) return date;
    }
    return nil;
}

@interface SHMDateConvertResultController : UIViewController
@property(nonatomic) NSDate *date;
@property(nonatomic) NSDictionary *settings;
@property(nonatomic, copy) void (^completion)(BOOL completed);
- (instancetype)initWithDate:(NSDate *)date settings:(NSDictionary *)settings completion:(void (^)(BOOL))completion;
@end

@implementation SHMDateConvertResultController
- (instancetype)initWithDate:(NSDate *)date settings:(NSDictionary *)settings completion:(void (^)(BOOL))completion {
    if ((self = [super init])) {
        _date = date;
        _settings = settings;
        _completion = [completion copy];
        self.title = SHMLocal(@"Converted date", settings[@"language"]);
    }
    return self;
}
- (NSString *)dateForMode:(SHMCalendarMode)mode {
    NSMutableDictionary *settings = [self.settings mutableCopy];
    settings[@"mode"] = @(mode);
    return SHMFormattedDate(self.date, self.date, settings, NO) ?: @"";
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.whiteColor;
    UILabel *persian = [UILabel new];
    persian.text = [self dateForMode:SHMCalendarPersian];
    persian.numberOfLines = 0;
    persian.textAlignment = NSTextAlignmentCenter;
    persian.font = [UIFont preferredFontForTextStyle:UIFontTextStyleTitle3];
    UILabel *gregorian = [UILabel new];
    gregorian.text = [self dateForMode:SHMCalendarGregorian];
    gregorian.numberOfLines = 0;
    gregorian.textAlignment = NSTextAlignmentCenter;
    gregorian.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    UIButton *(^makeButton)(NSString *, SEL) = ^UIButton *(NSString *title, SEL action) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:SHMLocal(title, self.settings[@"language"]) forState:UIControlStateNormal];
        button.titleLabel.adjustsFontSizeToFitWidth = YES;
        [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
        [button.heightAnchor constraintGreaterThanOrEqualToConstant:44].active = YES;
        return button;
    };
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        persian, gregorian,
        makeButton(@"Copy converted dates", @selector(copyDates)),
        makeButton(@"Open date in Calendar", @selector(openCalendar)),
        makeButton(@"Done", @selector(close))
    ]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12;
    stack.alignment = UIStackViewAlignmentFill;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],
        [stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor]
    ]];
}
- (NSString *)convertedText {
    return [NSString stringWithFormat:@"%@\n%@", [self dateForMode:SHMCalendarPersian], [self dateForMode:SHMCalendarGregorian]];
}
- (void)copyDates { UIPasteboard.generalPasteboard.string = [self convertedText]; [self close]; }
- (void)openCalendar {
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"calshow:%.0f", self.date.timeIntervalSinceReferenceDate]];
    if (url) [UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
    [self close];
}
- (void)close { if (self.completion) self.completion(YES); }
@end

@interface SHMDateConvertActivity : UIActivity
@property(nonatomic) NSDate *date;
@property(nonatomic) NSDictionary *settings;
@end

@implementation SHMDateConvertActivity
- (NSString *)activityType { return @"org.shamsara.convert-date"; }
- (NSString *)activityTitle { return SHMLocal(@"Convert with Shamsara", SHMPreferences.settings[@"language"]); }
- (UIImage *)activityImage {
    return [UIImage imageWithContentsOfFile:@"/Library/PreferenceBundles/ShamsaraPrefs.bundle/icon.png"];
}
- (UIActivityCategory)activityCategory { return UIActivityCategoryAction; }
- (BOOL)canPerformWithActivityItems:(NSArray *)activityItems { return SHMDateInActivityItems(activityItems) != nil; }
- (void)prepareWithActivityItems:(NSArray *)activityItems {
    self.date = SHMDateInActivityItems(activityItems);
    NSString *module = SHMDateActivityModule();
    self.settings = module ? [SHMPreferences settingsForModule:module] : SHMPreferences.settings;
}
- (UIViewController *)activityViewController {
    if (!self.date) return nil;
    __weak typeof(self) weakSelf = self;
    return [[SHMDateConvertResultController alloc] initWithDate:self.date settings:self.settings completion:^(BOOL completed) {
        [weakSelf activityDidFinish:completed];
    }];
}
@end

NSArray<UIActivity *> *SHMDateConvertActivities(NSArray<UIActivity *> *existing) {
    NSMutableArray *activities = [existing mutableCopy] ?: [NSMutableArray array];
    for (UIActivity *activity in activities) if ([activity.activityType isEqual:@"org.shamsara.convert-date"]) return activities;
    [activities addObject:[SHMDateConvertActivity new]];
    return activities;
}
