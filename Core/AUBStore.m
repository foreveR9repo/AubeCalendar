#import "AUBStore.h"
@implementation AUBStore
- (instancetype)init { if((self=[super init])) _ek=[EKEventStore new]; return self; }
- (NSSet*)selected {
  NSArray *ids=[NSUserDefaults.standardUserDefaults arrayForKey:@"cals"];
  NSArray *all=[_ek calendarsForEntityType:EKEntityTypeEvent];
  if(!ids) return [NSSet setWithArray:all];
  return [NSSet setWithArray:[all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"calendarIdentifier IN %@",ids]]];
}
- (void)setSelected:(NSSet*)s { [NSUserDefaults.standardUserDefaults setObject:[[s valueForKey:@"calendarIdentifier"] allObjects] forKey:@"cals"]; }
- (NSArray*)eventsForDay:(NSDate*)day {
  NSArray *c=self.selected.allObjects; if(!c.count) return @[];
  NSCalendar *g=NSCalendar.currentCalendar; NSDate *a=[g startOfDayForDate:day];
  NSDate *b=[g dateByAddingUnit:NSCalendarUnitDay value:1 toDate:a options:0];
  NSArray *r=[_ek eventsMatchingPredicate:[_ek predicateForEventsWithStartDate:a endDate:b calendars:c]];
  return [r sortedArrayUsingSelector:@selector(compareStartDateWithEvent:)];
}
@end
