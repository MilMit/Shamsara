#import <UIKit/UIKit.h>
#import <EventKit/EventKit.h>
#import "../../Core/Calendar/SHMCalendar.h"

NS_ASSUME_NONNULL_BEGIN
@interface SHMCalendarToolsViewController : UITableViewController
- (instancetype)initWithSettings:(NSDictionary *)settings calendar:(SHMCalendar *)calendar
                      eventStore:(nullable EKEventStore *)eventStore selectedDate:(NSDate *)date
                          events:(NSArray<EKEvent *> *)events occasions:(NSArray<NSDictionary *> *)occasions
                       openDate:(void (^)(NSDate *date))openDate;
@end
NS_ASSUME_NONNULL_END
