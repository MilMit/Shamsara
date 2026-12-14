#import "SHMCalendar.h"

@implementation SHMCalendar
- (instancetype)initWithTimeZone:(NSTimeZone *)timeZone firstWeekday:(NSInteger)weekday {
    if ((self = [super init])) {
        _timeZone = timeZone;
        _persian = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierPersian];
        _gregorian = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        _persian.timeZone = _gregorian.timeZone = timeZone;
        _persian.firstWeekday = _gregorian.firstWeekday = weekday >= 1 && weekday <= 7 ? weekday : 7;
    }
    return self;
}
- (NSDateComponents *)persianComponents:(NSDate *)date {
    return [self.persian components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay |
            NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitWeekday fromDate:date];
}
- (NSDate *)dateInCalendar:(NSCalendar *)calendar year:(NSInteger)year month:(NSInteger)month
                       day:(NSInteger)day hour:(NSInteger)hour minute:(NSInteger)minute {
    if (year < 1 || year > 9999 || month < 1 || month > 12 || day < 1 || day > 31 ||
        hour < 0 || hour > 23 || minute < 0 || minute > 59) return nil;
    NSDateComponents *components = [NSDateComponents new];
    components.year = year;
    components.month = month;
    components.day = day;
    components.hour = hour;
    components.minute = minute;
    components.second = 0;
    NSDate *date = [calendar dateFromComponents:components];
    if (!date) return nil;
    NSDateComponents *check = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth |
        NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute fromDate:date];
    if (check.year != year || check.month != month || check.day != day ||
        check.hour != hour || check.minute != minute) return nil;
    return date;
}
- (NSDate *)dateFromPersianYear:(NSInteger)year month:(NSInteger)month day:(NSInteger)day
                           hour:(NSInteger)hour minute:(NSInteger)minute {
    return [self dateInCalendar:self.persian year:year month:month day:day hour:hour minute:minute];
}
- (NSUInteger)daysInPersianYear:(NSInteger)year month:(NSInteger)month {
    NSDate *date = [self dateFromPersianYear:year month:month day:1 hour:12 minute:0];
    return date ? [self.persian rangeOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitMonth forDate:date].length : 0;
}
- (NSDate *)startOfPersianMonth:(NSDate *)date {
    NSDateComponents *components = [self persianComponents:date];
    NSDate *noon = [self dateFromPersianYear:components.year month:components.month day:1 hour:12 minute:0];
    return noon ? [self.persian startOfDayForDate:noon] : nil;
}
- (NSDate *)moveDate:(NSDate *)date byMonths:(NSInteger)months {
    NSDateComponents *components = [self persianComponents:date];
    NSInteger monthIndex = (components.year - 1) * 12 + components.month - 1 + months;
    if (monthIndex < 0 || monthIndex >= 9999 * 12) return nil;
    NSInteger year = monthIndex / 12 + 1;
    NSInteger month = monthIndex % 12 + 1;
    NSInteger day = MIN(components.day, (NSInteger)[self daysInPersianYear:year month:month]);
    return [self dateFromPersianYear:year month:month day:day hour:components.hour minute:components.minute];
}
@end
