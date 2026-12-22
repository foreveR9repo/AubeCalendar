#import <UIKit/UIKit.h>
// Densité : 1.0 à 320 pt, 0.90 dès 430 pt ; réglage fin "fine" (0.85–1.15)
static inline CGFloat AUBK(void){
  CGFloat w=UIScreen.mainScreen.bounds.size.width, f=[NSUserDefaults.standardUserDefaults doubleForKey:@"fine"];
  return (1-0.10*MAX(0,MIN(1,(w-320)/110)))*(f>0?f:1);
}
#define U(x) round((x)*AUBK())
#define FONT(s,w) [UIFont systemFontOfSize:U(s) weight:w]
#define AUB_MAIN [UIColor colorWithRed:29/255.0 green:122/255.0 blue:164/255.0 alpha:1]
#define AUB_LINE [AUB_MAIN colorWithAlphaComponent:.14]
static inline UILabel *AUBLabel(UIView *v,CGRect r,NSString *t,UIFont *f,UIColor *c){
  UILabel *l=[[UILabel alloc]initWithFrame:r]; l.text=t; l.font=f; l.textColor=c; [v addSubview:l]; return l;
}
