#import "../Calendar/SHMCalendar.h"

FOUNDATION_EXPORT NSString *SHMLocal(NSString *key, NSString *language);
FOUNDATION_EXPORT NSString *SHMMonth(NSInteger month, NSString *language);
FOUNDATION_EXPORT NSString *SHMWeekday(NSInteger weekday, NSString *language);
FOUNDATION_EXPORT NSString *SHMNumber(NSString *string, SHMDigits digits);
FOUNDATION_EXPORT BOOL SHMValidPattern(NSString *pattern);
FOUNDATION_EXPORT NSString *SHMFormattedDate(NSDate *date, NSDate *reference, NSDictionary *settings, BOOL compact);
FOUNDATION_EXPORT NSString *SHMFormattedTime(NSDate *date, NSDictionary *settings);
FOUNDATION_EXPORT NSString *SHMRelativeDate(NSDate *date, NSDate *reference, NSDictionary *settings);
FOUNDATION_EXPORT NSTimeZone *SHMDisplayZone(NSDictionary *settings);
