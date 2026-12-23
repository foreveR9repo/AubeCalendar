#import "AUBTheme.h"
#import "Core/AUBStore.h"
@interface AUBTable : UITableViewController
@end
@interface AUBSettings : AUBTable
- (instancetype)initWithStore:(AUBStore*)s;
@end
@interface AUBEditor : AUBTable
- (instancetype)initWithStore:(AUBStore*)s event:(EKEvent*)e;
@end
@interface AUBTutorial : UIViewController
@property(copy) void (^done)(void);
@end
UIViewController *AUBWrap(UIViewController *v);
UIViewController *AUBCalendars(AUBStore *s);
