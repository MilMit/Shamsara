#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SHMCalendarMode) {
    SHMCalendarOriginal, SHMCalendarPersian, SHMCalendarGregorian,
    SHMCalendarPersianFirst, SHMCalendarGregorianFirst, SHMCalendarPerApplication,
    SHMCalendarCustom
};
typedef NS_ENUM(NSInteger, SHMDigits) {
    SHMDigitsLatin, SHMDigitsPersian, SHMDigitsArabicIndic
};

@interface SHMCalendar : NSObject
@property(nonatomic, readonly) NSTimeZone *timeZone;
@property(nonatomic, readonly) NSCalendar *persian;
@property(nonatomic, readonly) NSCalendar *gregorian;
- (instancetype)initWithTimeZone:(NSTimeZone *)timeZone firstWeekday:(NSInteger)weekday;
- (NSDateComponents *)persianComponents:(NSDate *)date;
- (nullable NSDate *)dateInCalendar:(NSCalendar *)calendar year:(NSInteger)year month:(NSInteger)month
                               day:(NSInteger)day hour:(NSInteger)hour minute:(NSInteger)minute;
- (nullable NSDate *)dateFromPersianYear:(NSInteger)year month:(NSInteger)month day:(NSInteger)day
                                   hour:(NSInteger)hour minute:(NSInteger)minute;
- (NSUInteger)daysInPersianYear:(NSInteger)year month:(NSInteger)month;
- (nullable NSDate *)startOfPersianMonth:(NSDate *)date;
- (nullable NSDate *)moveDate:(NSDate *)date byMonths:(NSInteger)months;
@end

NS_ASSUME_NONNULL_END
