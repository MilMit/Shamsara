#import "SHMDateParser.h"
#import "SHMCalendar.h"

static NSString *SHMNormalizeDigits(NSString *text) {
    NSMutableString *result = [NSMutableString stringWithCapacity:text.length];
    for (NSUInteger index = 0; index < text.length; index++) {
        unichar c = [text characterAtIndex:index];
        if (c >= 0x0660 && c <= 0x0669) c = '0' + c - 0x0660;
        else if (c >= 0x06F0 && c <= 0x06F9) c = '0' + c - 0x06F0;
        if (c != 0x200c && c != 0x200f && c != 0x202a && c != 0x202b && c != 0x202c) {
            [result appendString:[NSString stringWithCharacters:&c length:1]];
        }
    }
    return result;
}

static NSArray<NSDictionary *> *SHMDateNumbers(NSString *text) {
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"(?<![0-9])[0-9]{1,4}(?![0-9])"
        options:0 error:nil];
    NSMutableArray *numbers = [NSMutableArray array];
    for (NSTextCheckingResult *match in [regex matchesInString:text options:0 range:NSMakeRange(0, text.length)]) {
        NSString *value = [text substringWithRange:match.range];
        [numbers addObject:@{@"value": @([value integerValue]), @"location": @(match.range.location)}];
    }
    return numbers;
}

static NSInteger SHMOrdinalDay(NSString *text) {
    NSDictionary *ordinals = @{@"اول": @1, @"یکم": @1, @"دوم": @2, @"سوم": @3, @"چهارم": @4,
        @"پنجم": @5, @"ششم": @6, @"هفتم": @7, @"هشتم": @8, @"نهم": @9, @"دهم": @10,
        @"first": @1, @"1st": @1, @"second": @2, @"2nd": @2, @"third": @3, @"3rd": @3};
    for (NSString *word in ordinals) if ([text containsString:word]) return [ordinals[word] integerValue];
    return 0;
}

static NSDate *SHMRelativeDate(NSString *text, SHMCalendar *calendar, NSDate *reference) {
    NSRegularExpression *relative = [NSRegularExpression regularExpressionWithPattern:
        @"(?<![0-9])([+-]?[0-9]{1,4})\\s*(روز|هفته|ماه|سال|days?|weeks?|months?|years?)\\s*(بعد|بعدتر|پیش|قبل|later|after|ago|before)?"
        options:NSRegularExpressionCaseInsensitive error:nil];
    NSTextCheckingResult *match = [relative firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match) return nil;
    NSInteger amount = [[text substringWithRange:[match rangeAtIndex:1]] integerValue];
    NSString *unit = [text substringWithRange:[match rangeAtIndex:2]];
    NSString *direction = [match rangeAtIndex:3].location == NSNotFound ? @"" : [text substringWithRange:[match rangeAtIndex:3]];
    BOOL backward = [direction containsString:@"پیش"] || [direction containsString:@"قبل"] ||
        [direction.lowercaseString isEqual:@"ago"] || [direction.lowercaseString isEqual:@"before"];
    if (backward) amount = -amount;
    NSCalendarUnit calendarUnit = NSCalendarUnitDay;
    if ([unit containsString:@"هفته"] || [unit.lowercaseString hasPrefix:@"week"]) calendarUnit = NSCalendarUnitWeekOfYear;
    else if ([unit containsString:@"ماه"] || [unit.lowercaseString hasPrefix:@"month"]) calendarUnit = NSCalendarUnitMonth;
    else if ([unit containsString:@"سال"] || [unit.lowercaseString hasPrefix:@"year"]) calendarUnit = NSCalendarUnitYear;
    return [calendar.persian dateByAddingUnit:calendarUnit value:amount toDate:reference options:0];
}

static NSDate *SHMNowruzDate(NSString *text, SHMCalendar *calendar, NSDate *reference) {
    if (![text containsString:@"نوروز"] && ![text containsString:@"nowruz"]) return nil;
    NSInteger year = [calendar persianComponents:reference].year;
    if ([text containsString:@"سال بعد"] || [text containsString:@"سال آینده"] || [text containsString:@"next year"]) year++;
    else if (![text containsString:@"امسال"] && ![text containsString:@"this year"]) {
        NSDate *thisYear = [calendar dateFromPersianYear:year month:1 day:1 hour:12 minute:0];
        if ([thisYear compare:reference] != NSOrderedDescending) year++;
    }
    return [calendar dateFromPersianYear:year month:1 day:1 hour:12 minute:0];
}

NSDate *SHMDateFromText(NSString *text, NSDate *referenceDate, NSTimeZone *timeZone) {
    if (![text isKindOfClass:NSString.class] || text.length == 0 || text.length > 512) return nil;
    NSTimeZone *zone = timeZone ?: NSTimeZone.localTimeZone;
    NSDate *reference = referenceDate ?: NSDate.date;
    SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:zone firstWeekday:7];
    NSString *normalized = [[SHMNormalizeDigits(text) lowercaseString] stringByReplacingOccurrencesOfString:@"ي" withString:@"ی"];
    normalized = [normalized stringByReplacingOccurrencesOfString:@"ك" withString:@"ک"];
    NSDate *relative = SHMRelativeDate(normalized, calendar, reference);
    if (relative) return relative;
    NSDate *nowruz = SHMNowruzDate(normalized, calendar, reference);
    if (nowruz) return nowruz;

    NSArray<NSString *> *persianMonths = @[@"فروردین", @"اردیبهشت", @"خرداد", @"تیر", @"مرداد", @"شهریور",
        @"مهر", @"آبان", @"آذر", @"دی", @"بهمن", @"اسفند"];
    NSArray<NSString *> *englishMonths = @[@"farvardin", @"ordibehesht", @"khordad", @"tir", @"mordad", @"shahrivar",
        @"mehr", @"aban", @"azar", @"dey", @"bahman", @"esfand"];
    NSInteger month = 0;
    NSRange monthRange = NSMakeRange(NSNotFound, 0);
    for (NSUInteger index = 0; index < persianMonths.count; index++) {
        for (NSString *candidate in @[persianMonths[index], englishMonths[index]]) {
            NSRange found = [normalized rangeOfString:candidate options:NSCaseInsensitiveSearch];
            if (found.location != NSNotFound) { month = (NSInteger)index + 1; monthRange = found; break; }
        }
        if (month) break;
    }

    NSArray<NSDictionary *> *numbers = SHMDateNumbers(normalized);
    if (month) {
        NSInteger day = SHMOrdinalDay(normalized), year = 0;
        if ([normalized containsString:@"سال بعد"] || [normalized containsString:@"سال آینده"] ||
            [normalized containsString:@"next year"]) year = [calendar persianComponents:reference].year + 1;
        else if ([normalized containsString:@"سال قبل"] || [normalized containsString:@"سال گذشته"] ||
                 [normalized containsString:@"last year"]) year = [calendar persianComponents:reference].year - 1;
        NSUInteger dayDistance = NSUIntegerMax;
        for (NSDictionary *entry in numbers) {
            NSInteger value = [entry[@"value"] integerValue];
            NSInteger location = [entry[@"location"] integerValue];
            if (value >= 1000 && value <= 9999) year = value;
            else if (value >= 1 && value <= 31) {
                NSUInteger distance = location >= (NSInteger)monthRange.location ?
                    (NSUInteger)(location - (NSInteger)monthRange.location) : (NSUInteger)((NSInteger)monthRange.location - location);
                if (!day || distance < dayDistance) { day = value; dayDistance = distance; }
            }
        }
        if (!day) return nil;
        if (!year) year = [calendar persianComponents:reference].year;
        return [calendar dateFromPersianYear:year month:month day:day hour:12 minute:0];
    }

    NSRegularExpression *numeric = [NSRegularExpression regularExpressionWithPattern:@"(?<![0-9])([0-9]{1,4})[./-]([0-9]{1,2})[./-]([0-9]{1,4})(?![0-9])"
        options:0 error:nil];
    NSTextCheckingResult *match = [numeric firstMatchInString:normalized options:0 range:NSMakeRange(0, normalized.length)];
    if (!match) return nil;
    NSInteger first = [[normalized substringWithRange:[match rangeAtIndex:1]] integerValue];
    NSInteger second = [[normalized substringWithRange:[match rangeAtIndex:2]] integerValue];
    NSInteger third = [[normalized substringWithRange:[match rangeAtIndex:3]] integerValue];
    if (first >= 1200 && first <= 1599) {
        return [calendar dateFromPersianYear:first month:second day:third hour:12 minute:0];
    }
    if (first >= 1800 && first <= 2500) {
        return [calendar dateInCalendar:calendar.gregorian year:first month:second day:third hour:12 minute:0];
    }
    if (third >= 1200 && third <= 1599) {
        return [calendar dateFromPersianYear:third month:second day:first hour:12 minute:0];
    }
    if (third >= 1800 && third <= 2500) {
        return [calendar dateInCalendar:calendar.gregorian year:third month:second day:first hour:12 minute:0];
    }
    return nil;
}
