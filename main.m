#import "UI/AUBScreens.h"
#import "UI/AUBDraw.h"
@interface AUBWelcome : UIViewController
@property(copy) void (^skip)(void);
@property(copy) void (^help)(void);
@end
@implementation AUBWelcome
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews]; UIView *v=self.view;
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
  UINavigationBar.appearance.barTintColor=UIColor.whiteColor; UINavigationBar.appearance.translucent=NO;
  UINavigationBar.appearance.titleTextAttributes=@{NSFontAttributeName:FONT(17,UIFontWeightLight)};
  if([NSUserDefaults.standardUserDefaults boolForKey:@"seen"]) [self start];
  else {
    AUBWelcome *v=[AUBWelcome new]; v.skip=^{ [self start]; }; v.help=^{ [self help]; };
    self.window.rootViewController=v;
  }
  [self.window makeKeyAndVisible]; return YES;
}
- (void)start { [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"seen"]; self.window.rootViewController=[[UINavigationController alloc]initWithRootViewController:[NSClassFromString(@"AUBRoot") new]]; }
- (void)help { AUBTutorial *t=[AUBTutorial new]; t.done=^{ [self start]; }; self.window.rootViewController=t; }
@end
int main(int c,char *v[]){ @autoreleasepool { return UIApplicationMain(c,v,nil,@"AUBApp"); } }
