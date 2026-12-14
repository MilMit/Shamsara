#import "../Core/Calendar/SHMCalendar.h"

@interface SHMHolidays : NSObject
+ (NSDictionary *)validatedDataset:(NSData *)data error:(NSError **)error;
+ (BOOL)importDataset:(NSData *)data error:(NSError **)error;
+ (NSArray<NSDictionary *> *)occasionsOn:(NSDate *)date calendar:(SHMCalendar *)calendar settings:(NSDictionary *)settings;
+ (NSString *)datasetVersion;
@end
