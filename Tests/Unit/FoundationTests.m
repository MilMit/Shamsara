#import <Foundation/Foundation.h>
#import "../../Core/Calendar/SHMCalendar.h"
#import "../../Core/Formatting/SHMFormat.h"
#import "../../Core/Preferences/SHMPreferences.h"
#import "../../Holidays/SHMHolidays.h"

static NSUInteger count;
static NSUInteger failures;
static void check(BOOL condition, NSString *message) {
    count++;
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL: %s\n", message.UTF8String);
    }
}
static NSDate *gregorian(SHMCalendar *calendar, NSInteger year, NSInteger month, NSInteger day, NSInteger hour, NSInteger minute) {
    return [calendar dateInCalendar:calendar.gregorian year:year month:month day:day hour:hour minute:minute];
}
static NSData *file(NSString *path) { return [NSData dataWithContentsOfFile:path]; }
int main(void) {
    @autoreleasepool {
        NSTimeZone *utc = [NSTimeZone timeZoneForSecondsFromGMT:0];
        SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:utc firstWeekday:7];
        NSArray *fixtures = [NSJSONSerialization JSONObjectWithData:file(@"Tests/Fixtures/reference-dates.json") options:0 error:NULL];
        check(fixtures.count >= 7, @"Reference fixture count");
        for (NSDictionary *row in fixtures) {
            NSArray *g = row[@"gregorian"], *p = row[@"persian"];
            NSDate *date = gregorian(calendar, [g[0] integerValue], [g[1] integerValue], [g[2] integerValue], 12, 0);
            NSDateComponents *parts = [calendar persianComponents:date];
            check(parts.year == [p[0] integerValue] && parts.month == [p[1] integerValue] && parts.day == [p[2] integerValue],
                [NSString stringWithFormat:@"Official reference %@ -> %@ (observed %ld/%ld/%ld)", g, p,
                    (long)parts.year, (long)parts.month, (long)parts.day]);
            check([date isEqual:[calendar dateFromPersianYear:[p[0] integerValue] month:[p[1] integerValue]
                 day:[p[2] integerValue] hour:12 minute:0]], @"Official inverse reference");
        }
        check([calendar daysInPersianYear:1403 month:12] == 30, @"Leap Esfand");
        check([calendar daysInPersianYear:1404 month:12] == 29, @"Common Esfand");
        check([calendar daysInPersianYear:1405 month:1] == 31, @"First half month");
        check([calendar daysInPersianYear:1405 month:7] == 30, @"Second half month");
        check(![calendar dateFromPersianYear:1404 month:12 day:30 hour:12 minute:0], @"Invalid Esfand 30");
        check(![calendar dateFromPersianYear:1405 month:13 day:1 hour:12 minute:0], @"Invalid month");
        check(![calendar dateFromPersianYear:1405 month:1 day:0 hour:12 minute:0], @"Invalid day");
        check(!gregorian(calendar, 2025, 2, 29, 12, 0), @"Invalid Gregorian date");
        NSDate *endOfMonth = [calendar dateFromPersianYear:1405 month:6 day:31 hour:12 minute:0];
        NSDateComponents *moved = [calendar persianComponents:[calendar moveDate:endOfMonth byMonths:1]];
        check(moved.month == 7 && moved.day == 30, @"Month navigation clamps day");
        NSDate *endOfYear = [calendar dateFromPersianYear:1403 month:12 day:30 hour:12 minute:0];
        moved = [calendar persianComponents:[calendar moveDate:endOfYear byMonths:1]];
        check(moved.year == 1404 && moved.month == 1 && moved.day == 30, @"Year boundary navigation");

        SHMCalendar *tehran = [[SHMCalendar alloc] initWithTimeZone:[NSTimeZone timeZoneWithName:@"Asia/Tehran"] firstWeekday:7];
        NSDate *before = gregorian(calendar, 2026, 12, 13, 20, 29);
        NSDate *after = [before dateByAddingTimeInterval:60];
        check([tehran persianComponents:before].day == 22 && [tehran persianComponents:after].day == 23, @"Tehran local midnight");
        check([calendar persianComponents:after].day == 22, @"Same instant remains previous day in UTC");
        SHMCalendar *ny = [[SHMCalendar alloc] initWithTimeZone:[NSTimeZone timeZoneWithName:@"America/New_York"] firstWeekday:2];
        check(!gregorian(ny, 2024, 3, 10, 2, 30), @"Nonexistent DST time rejected");
        NSDate *overlap = gregorian(ny, 2024, 11, 3, 1, 30);
        check(overlap && [ny.gregorian component:NSCalendarUnitHour fromDate:overlap] == 1, @"DST overlap");
        check(calendar.persian.firstWeekday == 7 && ny.persian.firstWeekday == 2, @"Configurable week starts");

        NSDate *example = gregorian(calendar, 2026, 12, 14, 12, 0);
        NSMutableDictionary *settings = [SHMPreferences.defaults mutableCopy];
        settings[@"tehran"] = @YES;
        settings[@"mode"] = @6;
        settings[@"dateFormat"] = @"{yyyy}.{MM}.{dd}";
        check([SHMFormattedDate(example, example, settings, NO) isEqual:@"۱۴۰۵.۰۹.۲۳"], @"Custom Persian format");
        settings[@"mode"] = @3;
        NSString *dual = SHMFormattedDate(example, example, settings, NO);
        check([dual containsString:@"۱۴۰۵/۰۹/۲۳"] && [dual containsString:@"2026/12/14"] &&
            [dual hasPrefix:@"\u2066"] && [dual hasSuffix:@"\u2069"], @"Dual calendar bidi isolates");
        settings[@"dualStacked"] = @YES;
        check([SHMFormattedDate(example, example, settings, NO) containsString:@"\n"], @"Stacked dual format");
        check([SHMRelativeDate(example, example, settings) isEqual:@"امروز"] &&
            [SHMRelativeDate([example dateByAddingTimeInterval:-86400], example, settings) isEqual:@"دیروز"], @"Relative dates");
        check([SHMNumber(@"۱۴۰۵ ١٢ 42", SHMDigitsLatin) isEqual:@"1405 12 42"], @"Latin digits");
        check([SHMNumber(@"123", SHMDigitsArabicIndic) isEqual:@"١٢٣"], @"Arabic-Indic digits");
        check([SHMMonth(9, @"en") isEqual:@"Azar"] && [SHMMonth(9, @"fa") isEqual:@"آذر"], @"Month names");
        check([SHMWeekday(2, @"fa") isEqual:@"دوشنبه"], @"Persian weekday name");
        check(SHMValidPattern(@"{yyyy}") && !SHMValidPattern(@"{year}") && !SHMValidPattern(@"literal"), @"Custom token validation");
        check(!SHMFormattedDate(example, example, @{@"mode": @0}, NO), @"Original presentation fallback");
        check([[calendar dateFromPersianYear:1405 month:9 day:23 hour:12 minute:0] isEqual:example], @"Event absolute time preservation");

        NSDictionary *normalized = [SHMPreferences validatedSettings:@{@"mode": @99, @"fontSize": @"large", @"lockScreen": @NO}];
        check([normalized[@"mode"] isEqual:@1] && [normalized[@"fontSize"] isEqual:@0] && [normalized[@"modules"][@"lock"] isEqual:@NO],
            @"Schema migration and malformed values");
        check([[SHMPreferences validatedSettings:@{@"schema": @5, @"enabled": @YES}][@"enabled"] isEqual:@NO], @"Unknown schema falls back safely");
        check([[SHMPreferences validatedSettings:@"corrupt"] isEqual:SHMPreferences.defaults], @"Corrupted preferences recover");
        check(![SHMPreferences.defaults[@"enabled"] boolValue] && ![SHMPreferences.defaults[@"modules"][@"calendar"] boolValue], @"Safe defaults");
        check(![SHMPreferences.defaults[@"nativeCalendarOption"] boolValue] &&
            [[[SHMPreferences validatedSettings:@{@"nativeCalendarOption": @YES}] objectForKey:@"nativeCalendarOption"] boolValue],
            @"Native calendar picker is explicitly enabled");
        check([SHMHolidays validatedDataset:file(@"Holidays/datasets/occasions.json") error:NULL] != nil, @"Shipped dataset validation");
        check([SHMHolidays validatedDataset:[@"{}" dataUsingEncoding:NSUTF8StringEncoding] error:NULL] == nil, @"Invalid dataset rejected");

        NSUInteger roundTrips = 0;
        NSDate *start = gregorian(calendar, 1970, 1, 1, 12, 0);
        NSDate *last = gregorian(calendar, 2050, 1, 1, 12, 0);
        CFAbsoluteTime tick = CFAbsoluteTimeGetCurrent();
        NSUInteger mismatches = 0;
        for (NSDate *date = start; [date compare:last] == NSOrderedAscending; date = [date dateByAddingTimeInterval:86400]) {
            NSDateComponents *p = [calendar persianComponents:date];
            if (![date isEqual:[calendar dateFromPersianYear:p.year month:p.month day:p.day hour:12 minute:0]]) mismatches++;
            roundTrips++;
        }
        printf("macOS Foundation conversion: %lu date round-trips, %.3f seconds\n",
            (unsigned long)roundTrips, CFAbsoluteTimeGetCurrent() - tick);
        check(!mismatches, @"Daily round-trips from 1970 through 2049");
        printf("%lu checks, %lu failures\n", (unsigned long)count, (unsigned long)failures);
    }
    return failures ? 1 : 0;
}
