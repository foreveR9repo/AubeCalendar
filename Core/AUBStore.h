#import <EventKit/EventKit.h>
@interface AUBStore : NSObject
@property(readonly) EKEventStore *ek;
@property(copy) NSSet<EKCalendar*> *selected;
- (NSArray<EKEvent*>*)eventsForDay:(NSDate*)day;
@end
