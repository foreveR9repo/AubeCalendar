#import "AUBTheme.h"
#import "Core/AUBStore.h"
@interface AUBGrid : UIScrollView
@property(copy) void (^openEvent)(EKEvent*);
@property(copy) void (^createAt)(NSDate*);
- (void)showFrom:(NSDate*)day store:(AUBStore*)store;
@end
