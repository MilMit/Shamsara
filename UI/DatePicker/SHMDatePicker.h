#import <UIKit/UIKit.h>

@interface SHMDatePicker : UIViewController
- (instancetype)initWithDate:(NSDate *)date minimum:(NSDate *)minimum maximum:(NSDate *)maximum
                    timeZone:(NSTimeZone *)timeZone settings:(NSDictionary *)settings
                  completion:(void (^)(NSDate *date))completion;
@end
