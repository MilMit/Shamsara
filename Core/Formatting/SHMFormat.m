#import "SHMFormat.h"

NSString *SHMLocal(NSString *key, NSString *language) {
    NSString *root = @"/Library/PreferenceBundles/ShamsaraPrefs.bundle";
    NSBundle *resource = [NSBundle bundleWithPath:root];
    NSString *path = [resource pathForResource:language ofType:@"lproj"];
    NSBundle *languageBundle = path ? [NSBundle bundleWithPath:path] : nil;
    return [languageBundle localizedStringForKey:key value:key table:nil] ?: key;
}
NSString *SHMMonth(NSInteger month, NSString *language) {
    NSArray *names = [language isEqual:@"fa"] ?
        @[@"فروردین",@"اردیبهشت",@"خرداد",@"تیر",@"مرداد",@"شهریور",@"مهر",@"آبان",@"آذر",@"دی",@"بهمن",@"اسفند"] :
        @[@"Farvardin",@"Ordibehesht",@"Khordad",@"Tir",@"Mordad",@"Shahrivar",@"Mehr",@"Aban",@"Azar",@"Dey",@"Bahman",@"Esfand"];
    return month >= 1 && month <= 12 ? names[month - 1] : @"";
}
NSString *SHMWeekday(NSInteger weekday, NSString *language) {
    NSArray *names = [language isEqual:@"fa"] ?
        @[@"یکشنبه",@"دوشنبه",@"سه‌شنبه",@"چهارشنبه",@"پنجشنبه",@"جمعه",@"شنبه"] :
        @[@"Sunday",@"Monday",@"Tuesday",@"Wednesday",@"Thursday",@"Friday",@"Saturday"];
    return weekday >= 1 && weekday <= 7 ? names[weekday - 1] : @"";
}
NSString *SHMNumber(NSString *string, SHMDigits digits) {
    unichar zero = digits == SHMDigitsPersian ? 0x06F0 : digits == SHMDigitsArabicIndic ? 0x0660 : '0';
    NSMutableString *result = [NSMutableString stringWithCapacity:string.length];
    for (NSUInteger index = 0; index < string.length; index++) {
        unichar c = [string characterAtIndex:index];
        if (c >= '0' && c <= '9') c = zero + c - '0';
        else if (c >= 0x0660 && c <= 0x0669) c = zero + c - 0x0660;
        else if (c >= 0x06F0 && c <= 0x06F9) c = zero + c - 0x06F0;
        [result appendString:[NSString stringWithCharacters:&c length:1]];
    }
    return result;
}
NSTimeZone *SHMDisplayZone(NSDictionary *settings) {
    NSString *namedZone = [settings[@"timeZone"] isKindOfClass:NSString.class] ? settings[@"timeZone"] : nil;
    NSTimeZone *custom = namedZone.length ? [NSTimeZone timeZoneWithName:namedZone] : nil;
    if (custom) return custom;
    return [settings[@"tehran"] boolValue] ? ([NSTimeZone timeZoneWithName:@"Asia/Tehran"] ?: NSTimeZone.localTimeZone) :
        NSTimeZone.localTimeZone;
}
static NSDateFormatter *SHMNativeFormatter(NSString *identifier, NSString *locale, NSString *pattern, NSTimeZone *zone) {
    NSMutableDictionary *thread = NSThread.currentThread.threadDictionary;
    NSCache *cache = thread[@"org.shamsara.formatters"];
    if (!cache) {
        cache = [NSCache new];
        cache.countLimit = 12;
        thread[@"org.shamsara.formatters"] = cache;
    }
    NSArray *key = @[identifier, locale, pattern, zone];
    NSDateFormatter *formatter = [cache objectForKey:key];
    if (!formatter) {
        formatter = [NSDateFormatter new];
        formatter.locale = [NSLocale localeWithLocaleIdentifier:locale];
        formatter.calendar = [[NSCalendar alloc] initWithCalendarIdentifier:identifier];
        formatter.timeZone = zone;
        formatter.dateFormat = pattern;
        [cache setObject:formatter forKey:key];
    }
    return formatter;
}
static NSArray<NSString *> *SHMTokens(void) {
    return @[@"{weekday}", @"{month}", @"{yyyy}", @"{MM}", @"{dd}", @"{d}",
             @"{gyyyy}", @"{gMM}", @"{gdd}"];
}
BOOL SHMValidPattern(NSString *pattern) {
    if (![pattern isKindOfClass:NSString.class] || !pattern.length || pattern.length > 80) return NO;
    NSMutableString *remaining = [pattern mutableCopy];
    for (NSString *token in SHMTokens()) {
        [remaining replaceOccurrencesOfString:token withString:@"" options:0 range:NSMakeRange(0, remaining.length)];
    }
    return remaining.length < pattern.length &&
        [remaining rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"{}\n\r"]].location == NSNotFound;
}
NSString *SHMFormattedDate(NSDate *date, NSDate *reference, NSDictionary *settings, BOOL compact) {
    SHMCalendarMode mode = [settings[@"mode"] integerValue];
    if (mode == SHMCalendarOriginal || mode == SHMCalendarPerApplication) return nil;
    NSString *language = settings[@"language"] ?: @"fa";
    NSString *separator = settings[@"separator"] ?: @"/";
    SHMDigits digits = [settings[@"digits"] integerValue];
    NSTimeZone *zone = SHMDisplayZone(settings);
    SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:zone firstWeekday:[settings[@"firstWeekday"] integerValue]];
    NSDateComponents *p = [calendar persianComponents:date];
    NSDateComponents *g = [calendar.gregorian components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:date];
    NSString *gregorian = [NSString stringWithFormat:@"%04ld%@%02ld%@%02ld", (long)g.year, separator, (long)g.month, separator, (long)g.day];
    if (mode == SHMCalendarGregorian) {
        if (!compact) {
            gregorian = [SHMNativeFormatter(NSCalendarIdentifierGregorian, [language isEqual:@"fa"] ? @"fa_IR" : @"en_US",
                                            @"EEEE, d MMMM yyyy", zone) stringFromDate:date];
        }
        return SHMNumber(gregorian, digits);
    }
    NSString *persian;
    if (mode == SHMCalendarCustom && SHMValidPattern(settings[@"dateFormat"])) {
        NSArray *values = @[SHMWeekday(p.weekday, language), SHMMonth(p.month, language),
            [NSString stringWithFormat:@"%04ld", (long)p.year], [NSString stringWithFormat:@"%02ld", (long)p.month],
            [NSString stringWithFormat:@"%02ld", (long)p.day], [NSString stringWithFormat:@"%ld", (long)p.day],
            [NSString stringWithFormat:@"%04ld", (long)g.year], [NSString stringWithFormat:@"%02ld", (long)g.month],
            [NSString stringWithFormat:@"%02ld", (long)g.day]];
        NSMutableString *custom = [settings[@"dateFormat"] mutableCopy];
        [SHMTokens() enumerateObjectsUsingBlock:^(NSString *token, NSUInteger index, BOOL *stop) {
            [custom replaceOccurrencesOfString:token withString:values[index] options:0 range:NSMakeRange(0, custom.length)];
        }];
        persian = custom;
    } else if (compact || mode == SHMCalendarPersianFirst || mode == SHMCalendarGregorianFirst) {
        persian = compact && mode == SHMCalendarPersian ?
            [NSString stringWithFormat:@"%ld%@%ld", (long)p.month, separator, (long)p.day] :
            [NSString stringWithFormat:@"%04ld%@%02ld%@%02ld", (long)p.year, separator, (long)p.month, separator, (long)p.day];
        if (compact && [settings[@"showWeekday"] boolValue] && mode == SHMCalendarPersian) {
            persian = [NSString stringWithFormat:@"%@ %@", SHMWeekday(p.weekday, language), persian];
        }
    } else {
        persian = [NSString stringWithFormat:@"%@%@ %ld %@ %ld", SHMWeekday(p.weekday, language),
            [language isEqual:@"fa"] ? @"،" : @",", (long)p.day, SHMMonth(p.month, language), (long)p.year];
    }
    NSString *dualSeparator = [settings[@"dualStacked"] boolValue] && !compact ? @"\n" : @" | ";
    if (mode == SHMCalendarPersianFirst) {
        return [NSString stringWithFormat:@"\u2066%@\u2069%@\u2066%@\u2069",
                SHMNumber(persian, digits), dualSeparator, gregorian];
    }
    if (mode == SHMCalendarGregorianFirst) {
        return [NSString stringWithFormat:@"\u2066%@\u2069%@\u2066%@\u2069",
                gregorian, dualSeparator, SHMNumber(persian, digits)];
    }
    return SHMNumber(persian, digits);
}
NSString *SHMFormattedTime(NSDate *date, NSDictionary *settings) {
    NSString *pattern = [settings[@"time24"] boolValue] ? @"HH:mm" : @"h:mm a";
    NSString *locale = [settings[@"language"] isEqual:@"fa"] ? @"fa_IR" : @"en_US";
    return SHMNumber([SHMNativeFormatter(NSCalendarIdentifierGregorian, locale, pattern, SHMDisplayZone(settings))
        stringFromDate:date], [settings[@"digits"] integerValue]);
}
NSString *SHMRelativeDate(NSDate *date, NSDate *reference, NSDictionary *settings) {
    SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:SHMDisplayZone(settings) firstWeekday:7];
    NSDate *start = [calendar.gregorian startOfDayForDate:reference];
    NSDate *yesterday = [calendar.gregorian dateByAddingUnit:NSCalendarUnitDay value:-1 toDate:start options:0];
    BOOL persian = [settings[@"language"] isEqual:@"fa"];
    if ([calendar.gregorian isDate:date inSameDayAsDate:reference]) return persian ? @"امروز" : @"Today";
    if ([calendar.gregorian isDate:date inSameDayAsDate:yesterday]) return persian ? @"دیروز" : @"Yesterday";
    return SHMFormattedDate(date, reference, settings, NO);
}
