#import "AUBTheme.h"
// Semaines défilables de haut en bas, arrêt toujours sur une ligne entière
@interface AUBWeeks : UIView <UITableViewDataSource,UITableViewDelegate>
@property(copy) void (^pick)(NSDate*);
@property(copy) void (^scrolled)(void);
- (void)show:(NSDate*)day rows:(NSInteger)rows;   // redessine sans déplacer
- (void)reveal:(BOOL)month animated:(BOOL)animated; // amène le jour choisi à l'écran
- (NSDate*)middleDate;
- (BOOL)selectionVisible;
- (UIView*)selectedButton;
@end
