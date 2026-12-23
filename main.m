#import "UI/AUBScreens.h"
#import "UI/AUBDraw.h"
@interface AUBWelcome : UIViewController
@property(copy) void (^skip)(void);
@property(copy) void (^help)(void);
@end
@implementation AUBWelcome { BOOL _shown; CGSize _size; UIEdgeInsets _safe; }
- (void)viewDidAppear:(BOOL)x {
  [super viewDidAppear:x]; if(_shown) return; _shown=YES;
  NSArray *all=self.view.subviews;
  for(NSUInteger i=0;i<all.count;i++){
    UIView *v=all[i]; v.transform=CGAffineTransformMakeTranslation(0,i?16:70); v.alpha=0;
    [UIView animateWithDuration:.8 delay:i*.15 usingSpringWithDamping:.85 initialSpringVelocity:0 options:UIViewAnimationOptionAllowUserInteraction animations:^{ v.alpha=1; v.transform=CGAffineTransformIdentity; } completion:nil];
  }
}
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews]; UIView *v=self.view;
  if(CGSizeEqualToSize(_size,v.bounds.size) && UIEdgeInsetsEqualToEdgeInsets(_safe,v.safeAreaInsets)) return;
  _size=v.bounds.size; _safe=v.safeAreaInsets;
  [v.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)]; v.backgroundColor=RGB(243,243,243);
  CGFloat w=v.bounds.size.width, h=v.bounds.size.height, low=v.safeAreaInsets.bottom, bh=U(52);
  UIImageView *logo=[[UIImageView alloc]initWithImage:AUBLogo(MIN(w*.44,142))]; logo.center=CGPointMake(w/2,h*.325); [v addSubview:logo];
  AUBLabel(v,CGRectMake(0,h*.44,w,U(56)),@"Aube",FONT(44,UIFontWeightLight),RGB(95,95,95)).textAlignment=NSTextAlignmentCenter;
  UILabel *t=AUBLabel(v,CGRectMake(0,h*.745,w,U(46)),@"Votre nouveau calendrier.\nApprenez en plus.",FONT(16,UIFontWeightLight),RGB(150,150,150)); t.numberOfLines=2; t.textAlignment=NSTextAlignmentCenter;
  UIView *bar=[[UIView alloc]initWithFrame:CGRectMake(0,h-bh-low,w,bh+low)]; bar.backgroundColor=UIColor.whiteColor; [v addSubview:bar];
  for(int i=0;i<2;i++){
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=CGRectMake(i*w/2,0,w/2,bh);
    [b setTitle:i?@"Nouveau sur Aube ?":@"Passer" forState:UIControlStateNormal]; b.titleLabel.font=FONT(15,UIFontWeightRegular);
    [b setTitleColor:i?AUB_MAIN:UIColor.darkTextColor forState:UIControlStateNormal];
    [b addTarget:self action:i?@selector(onHelp):@selector(onSkip) forControlEvents:UIControlEventTouchUpInside]; [bar addSubview:b];
  }
  UIView *sep=[[UIView alloc]initWithFrame:CGRectMake(w/2,0,.5,bh)]; sep.backgroundColor=AUB_LINE; [bar addSubview:sep];
}
- (void)onSkip { self.skip(); }
- (void)onHelp { self.help(); }
@end
@interface AUBApp : UIResponder <UIApplicationDelegate>
@property(nonatomic) UIWindow *window;
@end
@implementation AUBApp
- (BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o {
  self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds]; self.window.tintColor=AUB_INK;
  self.window.backgroundColor=UIColor.whiteColor;
  NSDictionary *title=@{NSFontAttributeName:FONT(17,UIFontWeightLight)};
  UINavigationBar.appearance.barTintColor=UIColor.whiteColor; UINavigationBar.appearance.translucent=NO;
  UINavigationBar.appearance.titleTextAttributes=title;
  // intro : 0 pas encore demandé, 1 à chaque lancement, 2 jamais
  if([NSUserDefaults.standardUserDefaults integerForKey:@"intro"]==2) [self start];
  else {
    AUBWelcome *v=[AUBWelcome new]; v.skip=^{ [self ask]; }; v.help=^{ [self help]; };
    self.window.rootViewController=v;
  }
  [self.window makeKeyAndVisible]; return YES;
}
- (BOOL)application:(UIApplication*)a openURL:(NSURL*)u options:(NSDictionary*)o {
  [NSNotificationCenter.defaultCenter postNotificationName:@"AUBOAuth" object:u]; return YES;
}
- (void)show:(UIViewController*)v {
  [UIView transitionWithView:self.window duration:.4 options:UIViewAnimationOptionTransitionCrossDissolve animations:^{ self.window.rootViewController=v; } completion:nil];
}
- (void)start {
  UINavigationController *n=[[UINavigationController alloc]initWithRootViewController:[NSClassFromString(@"AUBRoot") new]];
  n.view.backgroundColor=UIColor.whiteColor; n.navigationBarHidden=YES;
  if(self.window.rootViewController) [self show:n]; else self.window.rootViewController=n;
}
// à la sortie de l'accueil, propose une seule fois de le garder ou non
- (void)ask {
  if([NSUserDefaults.standardUserDefaults integerForKey:@"intro"]){ [self start]; return; }
  UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Écran d’accueil" message:@"Le relancer à chaque démarrage ?" preferredStyle:UIAlertControllerStyleAlert];
  NSArray *t=@[@"Lancer à chaque démarrage",@"Ne plus jamais lancer"];
  for(NSInteger i=0;i<2;i++) [a addAction:[UIAlertAction actionWithTitle:t[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
    [NSUserDefaults.standardUserDefaults setInteger:i+1 forKey:@"intro"]; [self start]; }]];
  [self.window.rootViewController presentViewController:a animated:YES completion:nil];
}
- (void)help { AUBTutorial *t=[AUBTutorial new]; __weak typeof(self) me=self; t.done=^{ [me ask]; }; [self show:t]; }
@end
int main(int c,char *v[]){ @autoreleasepool { return UIApplicationMain(c,v,nil,@"AUBApp"); } }
