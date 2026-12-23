#import <UIKit/UIKit.h>
// Maquette SE 2016 : 380 px de large pour 320 pt. Même taille en points sur tous les iPhone
// (un grand écran montre plus de contenu, sans grossir). Réglage fin "fine" (0.85–1.15)
static inline CGFloat AUBK(void){
  CGFloat f=[NSUserDefaults.standardUserDefaults doubleForKey:@"fine"];
  return (320.0/380.0)*(f>0?f:1);
}
#define U(x) round((x)*AUBK())
#define FONT(s,w) [UIFont systemFontOfSize:MAX(10,U(s)) weight:w] // jamais sous 10 pt
#define RGB(r,g,b) [UIColor colorWithRed:(r)/255.0 green:(g)/255.0 blue:(b)/255.0 alpha:1]
// couleurs relevées sur la maquette
#define AUB_MAIN RGB(30,136,229)
#define AUB_MINT RGB(84,235,170)
#define AUB_INK RGB(30,136,229)
#define AUB_LINE RGB(232,232,232)
#define AUB_GREY RGB(154,160,166)
static inline UILabel *AUBLabel(UIView *v,CGRect r,NSString *t,UIFont *f,UIColor *c){
  UILabel *l=[[UILabel alloc]initWithFrame:r]; l.text=t; l.font=f; l.textColor=c; [v addSubview:l]; return l;
}
