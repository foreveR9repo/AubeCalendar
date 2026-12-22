#import "UI/AUBTheme.h"
@interface AUBApp : UIResponder <UIApplicationDelegate>
@property(nonatomic) UIWindow *window;
@end
@implementation AUBApp
- (BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o {
  self.window=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds]; self.window.tintColor=AUB_MAIN;
  if([NSUserDefaults.standardUserDefaults boolForKey:@"seen"]) [self start];
  else {
    UIViewController *v=[UIViewController new]; v.view.backgroundColor=UIColor.whiteColor;
    CGFloat w=self.window.bounds.size.width, h=self.window.bounds.size.height;
    UIImageView *logo=[[UIImageView alloc]initWithImage:[UIImage imageNamed:@"Logo"]]; logo.frame=CGRectMake((w-U(170))/2,h*.2,U(170),U(170)); [v.view addSubview:logo];
    AUBLabel(v.view,CGRectMake(0,h*.2+U(165),w,U(40)),@"Aube",FONT(32,UIFontWeightLight),UIColor.darkGrayColor).textAlignment=NSTextAlignmentCenter;
    UILabel *t=AUBLabel(v.view,CGRectMake(0,h*.72,w,U(40)),@"Votre nouveau calendrier.\nApprenez en plus.",FONT(13,UIFontWeightRegular),UIColor.grayColor); t.numberOfLines=2; t.textAlignment=NSTextAlignmentCenter;
    for(int i=0;i<2;i++){
      UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=CGRectMake(i*w/2,h-U(44)-34,w/2,U(44));
      [b setTitle:i?@"Nouveau sur Aube ?":@"Passer" forState:UIControlStateNormal]; b.titleLabel.font=FONT(14,UIFontWeightRegular);
      [b addTarget:self action:i?@selector(help):@selector(start) forControlEvents:UIControlEventTouchUpInside]; [v.view addSubview:b];
    }
    self.window.rootViewController=v;
  }
  [self.window makeKeyAndVisible]; return YES;
}
- (void)start { [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"seen"]; self.window.rootViewController=[[UINavigationController alloc]initWithRootViewController:[NSClassFromString(@"AUBRoot") new]]; }
- (void)help {
  UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Bienvenue" message:@"||| : agenda / 3 jours. Glisse la bande des dates vers le bas pour le mois. Appui long sur la grille pour créer." preferredStyle:UIAlertControllerStyleAlert];
  [a addAction:[UIAlertAction actionWithTitle:@"Commencer" style:0 handler:^(id x){ [self start]; }]];
  [self.window.rootViewController presentViewController:a animated:YES completion:nil];
}
@end
int main(int c,char *v[]){ @autoreleasepool { return UIApplicationMain(c,v,nil,@"AUBApp"); } }
