#import <EventKit/EventKit.h>
#import <Contacts/Contacts.h>
@interface AUBStore : NSObject
@property(readonly) EKEventStore *ek;
@property(copy) NSSet<EKCalendar*> *selected;
- (NSArray<EKEvent*>*)eventsForDay:(NSDate*)day;
@property(readonly) CNContactStore *contacts;
- (NSArray<CNContact*>*)peopleFor:(EKEvent*)e;
- (NSArray<NSString*>*)pickedFor:(EKEvent*)e;
- (void)setPicked:(NSArray<NSString*>*)ids for:(EKEvent*)e;
@end
