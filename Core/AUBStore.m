#import "AUBStore.h"
@implementation AUBStore
- (instancetype)init { if((self=[super init])){ _ek=[EKEventStore new]; _contacts=[CNContactStore new]; } return self; }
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
- (NSArray<NSString*>*)pickedFor:(EKEvent*)e {
  NSString *k=e.calendarItemExternalIdentifier; if(!k) return @[];
  return [NSUserDefaults.standardUserDefaults dictionaryForKey:@"people"][k]?:@[];
}
- (void)setPicked:(NSArray<NSString*>*)ids for:(EKEvent*)e {
  NSString *k=e.calendarItemExternalIdentifier; if(!k) return;
  NSMutableDictionary *d=[([NSUserDefaults.standardUserDefaults dictionaryForKey:@"people"]?:@{}) mutableCopy];
  d[k]=ids; [NSUserDefaults.standardUserDefaults setObject:d forKey:@"people"];
}
// contacts choisis dans Aube, contact d'anniversaire, puis invités du calendrier
- (NSArray<CNContact*>*)peopleFor:(EKEvent*)e {
  if([CNContactStore authorizationStatusForEntityType:CNEntityTypeContacts]!=CNAuthorizationStatusAuthorized) return @[];
  NSArray *keys=@[CNContactIdentifierKey,CNContactGivenNameKey,CNContactFamilyNameKey,CNContactThumbnailImageDataKey];
  NSMutableArray *ids=[[self pickedFor:e] mutableCopy]; if(e.birthdayContactIdentifier) [ids addObject:e.birthdayContactIdentifier];
  NSMutableArray *r=[NSMutableArray new];
  for(NSString *i in ids){ CNContact *c=[_contacts unifiedContactWithIdentifier:i keysToFetch:keys error:NULL]; if(c) [r addObject:c]; }
  for(EKParticipant *p in e.attendees){
    if(!p.name.length || p.isCurrentUser) continue;
    CNContact *c=[_contacts unifiedContactsMatchingPredicate:[CNContact predicateForContactsMatchingName:p.name] keysToFetch:keys error:NULL].firstObject;
    if(!c){ CNMutableContact *m=[CNMutableContact new]; m.givenName=p.name; c=m; }
    [r addObject:c];
  }
  return r;
}
@end
