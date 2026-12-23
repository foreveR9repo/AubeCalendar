#import "AUBMenu.h"
#import "AUBDraw.h"
@interface AUBMenu : UIView
@end
@implementation AUBMenu { UIView *_dim,*_panel; NSArray *_items; }
- (instancetype)initWithFrame:(CGRect)f items:(NSArray*)items current:(NSString*)current {
  if(!(self=[super initWithFrame:f])) return nil;
  _items=items; self.accessibilityViewIsModal=YES;
  self.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
  _dim=[[UIView alloc]initWithFrame:self.bounds]; _dim.backgroundColor=[UIColor colorWithWhite:0 alpha:.35]; _dim.alpha=0; [self addSubview:_dim];
  [_dim addGestureRecognizer:[[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(hide)]];
  CGFloat pw=MIN(U(290),f.size.width*.8), top=UIApplication.sharedApplication.keyWindow.safeAreaInsets.top;
  top=MAX(20,top);
  _panel=[[UIView alloc]initWithFrame:CGRectMake(f.size.width,0,pw,f.size.height)]; _panel.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin|UIViewAutoresizingFlexibleHeight; _panel.backgroundColor=UIColor.whiteColor; [self addSubview:_panel];
  UIImageView *logo=[[UIImageView alloc]initWithImage:AUBLogo(U(40))]; logo.frame=CGRectMake(U(20),top+U(14),U(40),U(50)); [_panel addSubview:logo];
  AUBLabel(_panel,CGRectMake(U(72),top+U(12),pw-U(80),U(40)),@"Aube",FONT(26,UIFontWeightLight),UIColor.darkGrayColor);
  UIScrollView *list=[[UIScrollView alloc]initWithFrame:CGRectMake(0,top+U(70),pw,f.size.height-top-U(70))]; [_panel addSubview:list];
  for(NSUInteger i=0;i<items.count;i++){
    BOOL on=[items[i][0] isEqual:current];
    UIButton *b=[[UIButton alloc]initWithFrame:CGRectMake(0,i*U(50),pw,U(50))]; b.tag=i;
    b.backgroundColor=on?[AUB_MAIN colorWithAlphaComponent:.1]:UIColor.clearColor;
    [b setImage:AUBIcon(items[i][1],U(22),on?AUB_MAIN:AUB_GREY) forState:UIControlStateNormal];
    [b setTitle:items[i][0] forState:UIControlStateNormal]; [b setTitleColor:on?AUB_MAIN:UIColor.darkTextColor forState:UIControlStateNormal];
    b.titleLabel.font=FONT(17,UIFontWeightRegular); b.contentHorizontalAlignment=UIControlContentHorizontalAlignmentLeft;
    b.imageEdgeInsets=UIEdgeInsetsMake(0,U(22),0,0); b.titleEdgeInsets=UIEdgeInsetsMake(0,U(40),0,0);
    [b addTarget:self action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside]; [list addSubview:b];
  }
  list.contentSize=CGSizeMake(pw,items.count*U(50)+U(40));
  NSUInteger n=0;
  for(UIView *b in list.subviews){ if(![b isKindOfClass:UIButton.class]) continue;
    b.alpha=0; b.transform=CGAffineTransformMakeTranslation(U(60),0);
    [UIView animateWithDuration:.45 delay:.08+.035*n++ usingSpringWithDamping:.8 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{ b.alpha=1; b.transform=CGAffineTransformIdentity; } completion:nil];
  }
  [self addGestureRecognizer:[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(pan:)]];
  return self;
}
- (void)show {
  [UIView animateWithDuration:.35 delay:0 usingSpringWithDamping:.9 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{
    CGRect r=self->_panel.frame; r.origin.x=self.bounds.size.width-r.size.width; self->_panel.frame=r; self->_dim.alpha=1; } completion:nil];
}
- (void)close:(void(^)(void))then {
  [UIView animateWithDuration:.22 animations:^{ CGRect r=self->_panel.frame; r.origin.x=self.bounds.size.width; self->_panel.frame=r; self->_dim.alpha=0; }
    completion:^(BOOL x){ [self removeFromSuperview]; if(then) then(); }];
}
- (void)hide { [self close:nil]; }
- (BOOL)accessibilityPerformEscape { [self hide]; return YES; }
- (void)pick:(UIButton*)b { [self close:_items[b.tag][2]]; }
- (void)pan:(UIPanGestureRecognizer*)g {
  CGFloat x=MAX(0,[g translationInView:self].x), pw=_panel.bounds.size.width;
  CGRect r=_panel.frame; r.origin.x=self.bounds.size.width-pw+x; _panel.frame=r; _dim.alpha=1-x/pw;
  if(g.state==UIGestureRecognizerStateEnded || g.state==UIGestureRecognizerStateCancelled){ if(x>pw/3) [self hide]; else [self show]; }
}
@end
void AUBShowMenu(UIView *host,NSArray *items,NSString *current){
  AUBMenu *m=[[AUBMenu alloc]initWithFrame:host.bounds items:items current:current]; [host addSubview:m]; [m show];
}
