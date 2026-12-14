#import "SHMHolidays.h"

static NSString *const SHMHolidayPath = @"/var/mobile/Library/Preferences/org.shamsara.calendar.holidays.json";
static NSString *const SHMStockHolidayPath = @"/Library/PreferenceBundles/ShamsaraPrefs.bundle/occasions.json";
static NSDictionary *SHMImported;

static BOOL SHMIsText(id value, NSUInteger maximum) {
    if (![value isKindOfClass:NSString.class] || ![value length] || [value length] > maximum) return NO;
    for (NSUInteger index = 0; index < [value length]; index++) {
        unichar character = [value characterAtIndex:index];
        if (character < 0x20 || character == 0x7F) return NO;
    }
    return YES;
}
static BOOL SHMIsInteger(id value, NSInteger low, NSInteger high) {
    return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID() &&
        [value doubleValue] == [value integerValue] && [value integerValue] >= low && [value integerValue] <= high;
}
@implementation SHMHolidays
+ (NSDictionary *)validatedDataset:(NSData *)data error:(NSError **)error {
    if (data.length && data.length <= 256 * 1024) {
        id input = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        if ([input isKindOfClass:NSDictionary.class] && SHMIsInteger(input[@"schema"], 1, 1) &&
            SHMIsText(input[@"version"], 60) && SHMIsText(input[@"source"], 300) &&
            [input[@"occasions"] isKindOfClass:NSArray.class] && [input[@"occasions"] count] <= 900) {
            NSMutableSet *identifiers = [NSMutableSet set];
            SHMCalendar *calendar = [[SHMCalendar alloc] initWithTimeZone:[NSTimeZone timeZoneForSecondsFromGMT:0] firstWeekday:7];
            NSArray *categories = @[@"official", @"national", @"cultural", @"religious", @"personal"];
            BOOL valid = YES;
            for (id row in input[@"occasions"]) {
                if (![row isKindOfClass:NSDictionary.class] ||
                    !SHMIsText(row[@"id"], 80) || [identifiers containsObject:row[@"id"]] ||
                    !SHMIsText(row[@"en"], 140) || !SHMIsText(row[@"fa"], 140) ||
                    ![categories containsObject:row[@"category"] ?: @""] ||
                    (row[@"year"] && !SHMIsInteger(row[@"year"], 1200, 1700)) ||
                    (row[@"status"] && ![@[@"confirmed", @"estimated", @"traditional"] containsObject:row[@"status"]]) ||
                    !SHMIsInteger(row[@"month"], 1, 12) ||
                    !SHMIsInteger(row[@"day"], 1, 31)) {
                    valid = NO;
                    break;
                }
                NSInteger year = [row[@"year"] integerValue];
                NSInteger month = [row[@"month"] integerValue];
                NSUInteger days = year ? [calendar daysInPersianYear:year month:month] : (month < 7 ? 31 : 30);
                BOOL regulated = [@[@"official", @"religious"] containsObject:row[@"category"]];
                if ([row[@"day"] unsignedIntegerValue] > days ||
                    (regulated && (!year || !row[@"status"] || [row[@"status"] isEqual:@"traditional"])) ||
                    ([row[@"category"] isEqual:@"official"] && ![row[@"status"] isEqual:@"confirmed"])) {
                    valid = NO;
                    break;
                }
                [identifiers addObject:row[@"id"]];
            }
            if (valid) return input;
        }
    }
    if (error) *error = [NSError errorWithDomain:@"org.shamsara.holidays" code:1 userInfo:
        @{NSLocalizedDescriptionKey: @"Invalid or oversized Shamsara holiday dataset."}];
    return nil;
}
+ (NSDictionary *)stock {
    static NSDictionary *stock;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ stock = [self validatedDataset:[NSData dataWithContentsOfFile:SHMStockHolidayPath] error:NULL]; });
    return stock;
}
+ (NSDictionary *)imported {
    @synchronized(self) {
        if (!SHMImported) SHMImported = [self validatedDataset:[NSData dataWithContentsOfFile:SHMHolidayPath] error:NULL] ?: @{};
        return SHMImported;
    }
}
+ (BOOL)importDataset:(NSData *)data error:(NSError **)error {
    NSDictionary *dataset = [self validatedDataset:data error:error];
    if (!dataset) return NO;
    @synchronized(self) {
        if (![data writeToFile:SHMHolidayPath options:NSDataWritingAtomic error:error]) return NO;
        SHMImported = dataset;
    }
    return YES;
}
+ (NSString *)datasetVersion {
    return [NSString stringWithFormat:@"%@%@", self.stock[@"version"] ?: @"unavailable",
        self.imported[@"version"] ? [@" + " stringByAppendingString:self.imported[@"version"]] : @""];
}
+ (NSArray<NSDictionary *> *)occasionsOn:(NSDate *)date calendar:(SHMCalendar *)calendar settings:(NSDictionary *)settings {
    if (![settings[@"holidays"] boolValue]) return @[];
    NSDateComponents *p = [calendar persianComponents:date];
    NSMutableDictionary *matches = [NSMutableDictionary dictionary];
    for (NSDictionary *dataset in @[self.stock ?: @{}, self.imported]) {
        for (NSDictionary *row in dataset[@"occasions"]) {
            if ((!row[@"year"] || p.year == [row[@"year"] integerValue]) &&
                p.month == [row[@"month"] integerValue] && p.day == [row[@"day"] integerValue] &&
                [settings[@"categories"][row[@"category"]] boolValue]) matches[row[@"id"]] = row;
        }
    }
    if (p.month == 12 && p.weekday == 3 && [settings[@"categories"][@"cultural"] boolValue]) {
        NSInteger end = (NSInteger)[calendar daysInPersianYear:p.year month:12];
        if (p.day + 7 > end) {
            matches[@"chaharshanbe-suri"] = @{@"id": @"chaharshanbe-suri", @"category": @"cultural",
                @"en": @"Chaharshanbe Suri", @"fa": @"چهارشنبه‌سوری", @"status": @"traditional"};
        }
    }
    return [matches.allValues sortedArrayUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"id" ascending:YES]]];
}
@end
