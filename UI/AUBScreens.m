#import "AUBScreens.h"
#import "AUBDraw.h"
#import <ContactsUI/ContactsUI.h>
UIViewController *AUBWrap(UIViewController *v){
  UINavigationController *n=[[UINavigationController alloc]initWithRootViewController:v];
  n.modalPresentationStyle=UIModalPresentationFullScreen; n.view.backgroundColor=UIColor.whiteColor; return n;
}
static UITableViewCell *Cell(NSString *t,NSString *d){
  UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
  c.textLabel.text=t; c.textLabel.font=FONT(15,UIFontWeightLight); c.detailTextLabel.text=d;
  c.detailTextLabel.font=FONT(13,UIFontWeightRegular); c.detailTextLabel.textColor=AUB_INK; return c;
}
@implementation AUBTable
- (instancetype)init { return [super initWithStyle:UITableViewStyleGrouped]; }
- (void)viewDidLoad { [super viewDidLoad]; self.tableView.backgroundColor=[UIColor colorWithWhite:.96 alpha:1]; self.tableView.separatorColor=AUB_LINE; }
- (void)tableView:(UITableView*)t willDisplayHeaderView:(UIView*)v forSection:(NSInteger)s {
  UILabel *l=((UITableViewHeaderFooterView*)v).textLabel; l.textColor=AUB_INK; l.font=FONT(12,UIFontWeightSemibold);
}
@end

// Liste des calendriers : multi-sélection (pick == nil) ou choix unique
@interface AUBCals : AUBTable
@property AUBStore *store;
@property(copy) void (^pick)(EKCalendar*);
@end
@implementation AUBCals { NSArray<EKCalendar*> *_all; }
- (void)viewDidLoad {
  [super viewDidLoad]; self.title=@"Calendriers";
  _all=[_store.ek calendarsForEntityType:EKEntityTypeEvent];
  if(self.navigationController.viewControllers.firstObject==self) self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"OK" style:UIBarButtonItemStyleDone target:self action:@selector(close)];
  if(_pick) _all=[_all filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"allowsContentModifications == YES"]];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return _all.count; }
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i {
  EKCalendar *k=_all[i.row]; UITableViewCell *c=Cell([@"●  " stringByAppendingString:k.title],nil);
  NSMutableAttributedString *s=[[NSMutableAttributedString alloc]initWithString:c.textLabel.text];
  [s addAttribute:NSForegroundColorAttributeName value:[UIColor colorWithCGColor:k.CGColor] range:NSMakeRange(0,1)]; c.textLabel.attributedText=s;
  if(!_pick && [_store.selected containsObject:k]) c.accessoryType=UITableViewCellAccessoryCheckmark;
  return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i {
  EKCalendar *k=_all[i.row];
  if(_pick){ _pick(k); [self.navigationController popViewControllerAnimated:YES]; return; }
  NSMutableSet *s=[_store.selected mutableCopy];
  if([s containsObject:k]) [s removeObject:k]; else [s addObject:k];
  _store.selected=s; [t reloadData];
}
@end

UIViewController *AUBCalendars(AUBStore *s){ AUBCals *c=[AUBCals new]; c.store=s; return AUBWrap(c); }

@implementation AUBSettings { AUBStore *_s; }
- (instancetype)initWithStore:(AUBStore*)s { if((self=[super init])) _s=s; return self; }
- (void)viewDidLoad { [super viewDidLoad]; self.title=@"Réglages";
  self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"OK" style:UIBarButtonItemStyleDone target:self action:@selector(close)]; }
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView*)t { return 5; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return 1; }
- (NSString*)tableView:(UITableView*)t titleForHeaderInSection:(NSInteger)s { return @[@"Taille des éléments",@"Calendriers",@"Aide",@"Météo",@"Démarrage"][s]; }
- (void)intro:(UISwitch*)v { [NSUserDefaults.standardUserDefaults setInteger:v.on?1:2 forKey:@"intro"]; }
- (NSString*)tableView:(UITableView*)t titleForFooterInSection:(NSInteger)s { return s==3?@"Données météo : Open-Meteo.com (CC BY 4.0). Ta position arrondie leur est envoyée.":nil; }
- (void)weather:(UISwitch*)v { [NSUserDefaults.standardUserDefaults setBool:!v.on forKey:@"noWeather"]; }
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i {
  if(i.section==4){ UITableViewCell *c=Cell(@"Écran d’accueil au lancement",nil); c.selectionStyle=UITableViewCellSelectionStyleNone; UISwitch *v=[UISwitch new]; v.on=[NSUserDefaults.standardUserDefaults integerForKey:@"intro"]!=2; [v addTarget:self action:@selector(intro:) forControlEvents:UIControlEventValueChanged]; c.accessoryView=v; return c; }
  if(i.section==3){ UITableViewCell *c=Cell(@"Afficher la météo",nil); c.selectionStyle=UITableViewCellSelectionStyleNone; UISwitch *v=[UISwitch new]; v.on=![NSUserDefaults.standardUserDefaults boolForKey:@"noWeather"]; [v addTarget:self action:@selector(weather:) forControlEvents:UIControlEventValueChanged]; c.accessoryView=v; return c; }
  if(i.section){ UITableViewCell *c=Cell(i.section==1?@"Calendriers affichés":@"Revoir le tutoriel",nil); c.accessoryType=UITableViewCellAccessoryDisclosureIndicator; return c; }
  UITableViewCell *c=Cell(@"",nil); c.selectionStyle=UITableViewCellSelectionStyleNone;
  UISlider *v=[[UISlider alloc]initWithFrame:CGRectMake(16,6,t.bounds.size.width-32,32)];
  v.minimumValue=.85; v.maximumValue=1.15; double f=[NSUserDefaults.standardUserDefaults doubleForKey:@"fine"]; v.value=f>0?f:1;
  v.tintColor=AUB_MAIN; [v addTarget:self action:@selector(size:) forControlEvents:UIControlEventValueChanged]; [c.contentView addSubview:v]; return c;
}
- (void)size:(UISlider*)v { [NSUserDefaults.standardUserDefaults setDouble:v.value forKey:@"fine"]; }
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i {
  [t deselectRowAtIndexPath:i animated:YES];
  if(i.section==1){ AUBCals *c=[AUBCals new]; c.store=_s; [self.navigationController pushViewController:c animated:YES]; }
  if(i.section==2){ AUBTutorial *u=[AUBTutorial new]; __weak AUBTutorial *w=u; u.done=^{ [w dismissViewControllerAnimated:YES completion:nil]; }; u.modalPresentationStyle=UIModalPresentationFullScreen; [self presentViewController:u animated:YES completion:nil]; }
}
@end

@interface AUBEditor () <UIPickerViewDataSource,UIPickerViewDelegate,CNContactPickerDelegate>
@end
@implementation AUBEditor { AUBStore *_s; EKEvent *_e; UITextField *_name,*_place; UISwitch *_all; NSDate *_from,*_to,*_base; EKCalendar *_cal; UIPickerView *_wheel; NSInteger _which; NSArray<NSString*> *_who; }
- (instancetype)initWithStore:(AUBStore*)s event:(EKEvent*)e { if((self=[super init])){ _s=s; _e=e; } return self; }
- (UITextField*)field:(NSString*)hint text:(NSString*)t {
  UITextField *f=[[UITextField alloc]initWithFrame:CGRectMake(16,0,self.view.bounds.size.width-32,44)];
  f.autoresizingMask=UIViewAutoresizingFlexibleWidth; f.placeholder=hint; f.text=t; f.font=FONT(16,UIFontWeightLight); return f;
}
- (void)viewDidLoad {
  [super viewDidLoad]; self.title=_e.eventIdentifier?@"Événement":@"Nouveau";
  _name=[self field:@"Titre" text:_e.title]; _place=[self field:@"Lieu" text:_e.location];
  _all=[UISwitch new]; _all.on=_e.allDay; _all.onTintColor=AUB_MAIN; [_all addTarget:self action:@selector(refresh) forControlEvents:UIControlEventValueChanged];
  _who=[_s pickedFor:_e]; _from=_e.startDate; _to=_e.endDate; _cal=_e.calendar; _which=-1;
  _base=[NSCalendar.currentCalendar startOfDayForDate:[_from dateByAddingTimeInterval:-730*86400]];
  self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"Annuler" style:UIBarButtonItemStylePlain target:self action:@selector(close)];
  if(!_cal || _cal.allowsContentModifications) self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"Enregistrer" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
  self.tableView.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)refresh { [self.tableView reloadData]; if(_which>=0) [self wheel:_which]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView*)t { return _e.eventIdentifier && _cal.allowsContentModifications?4:3; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return s==0||s==2?2:s==1?3:1; }
- (NSString*)show:(NSDate*)d { return [NSDateFormatter localizedStringFromDate:d dateStyle:NSDateFormatterMediumStyle timeStyle:_all.on?NSDateFormatterNoStyle:NSDateFormatterShortStyle]; }
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i {
  if(i.section==0){ UITableViewCell *c=Cell(@"",nil); [c.contentView addSubview:i.row?_place:_name]; return c; }
  if(i.section==1){
    if(i.row==0){ UITableViewCell *c=Cell(@"Toute la journée",nil); c.accessoryView=_all; return c; }
    return Cell(i.row==1?@"Début":@"Fin",[self show:i.row==1?_from:_to]);
  }
  if(i.section==2) return i.row?Cell(@"Avec",_who.count?[NSString stringWithFormat:@"%lu contact(s)",(unsigned long)_who.count]:@"Ajouter"):Cell(@"Calendrier",_cal.title);
  UITableViewCell *c=Cell(@"Supprimer l’événement",nil); c.textLabel.textColor=UIColor.redColor; return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i {
  [t deselectRowAtIndexPath:i animated:YES]; [self.view endEditing:YES];
  if(i.section==1 && i.row) [self wheel:i.row-1];
  if(i.section==2 && i.row){ CNContactPickerViewController *p=[CNContactPickerViewController new]; p.delegate=self; [self presentViewController:p animated:YES completion:nil]; }
  if(i.section==2 && !i.row){ AUBCals *c=[AUBCals new]; c.store=_s; c.pick=^(EKCalendar *k){ self->_cal=k; [self.tableView reloadData]; }; [self.navigationController pushViewController:c animated:YES]; }
  if(i.section==3 && [_s.ek removeEvent:_e span:EKSpanThisEvent error:NULL]) [self close];
}
- (void)contactPicker:(CNContactPickerViewController*)p didSelectContacts:(NSArray<CNContact*>*)c { _who=[c valueForKey:@"identifier"]; [self.tableView reloadData]; }
- (void)wheel:(NSInteger)w {
  _which=w; _wheel=[[UIPickerView alloc]initWithFrame:CGRectMake(0,0,self.view.bounds.size.width,180)];
  _wheel.dataSource=self; _wheel.delegate=self; self.tableView.tableFooterView=_wheel;
  NSDate *d=w?_to:_from; NSCalendar *g=NSCalendar.currentCalendar;
  NSInteger day=[g components:NSCalendarUnitDay fromDate:_base toDate:d options:0].day;
  [_wheel selectRow:MAX(0,MIN(1460,day)) inComponent:0 animated:NO];
  if(!_all.on){ [_wheel selectRow:[g component:NSCalendarUnitHour fromDate:d] inComponent:1 animated:NO];
    [_wheel selectRow:[g component:NSCalendarUnitMinute fromDate:d]/5 inComponent:2 animated:NO]; }
}
- (NSInteger)numberOfComponentsInPickerView:(UIPickerView*)p { return _all.on?1:3; }
- (NSInteger)pickerView:(UIPickerView*)p numberOfRowsInComponent:(NSInteger)c { return c==0?1461:c==1?24:12; }
- (CGFloat)pickerView:(UIPickerView*)p widthForComponent:(NSInteger)c { return c?60:180; }
- (NSDate*)day:(NSInteger)r { return [NSCalendar.currentCalendar dateByAddingUnit:NSCalendarUnitDay value:r toDate:_base options:0]; }
- (NSString*)pickerView:(UIPickerView*)p titleForRow:(NSInteger)r forComponent:(NSInteger)c {
  if(c) return [NSString stringWithFormat:@"%02ld",(long)(c==1?r:r*5)];
  return [NSDateFormatter localizedStringFromDate:[self day:r] dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterNoStyle];
}
- (void)pickerView:(UIPickerView*)p didSelectRow:(NSInteger)r inComponent:(NSInteger)c {
  NSDate *d=[self day:[p selectedRowInComponent:0]];
  if(!_all.on) d=[NSCalendar.currentCalendar dateBySettingHour:[p selectedRowInComponent:1] minute:[p selectedRowInComponent:2]*5 second:0 ofDate:d options:0];
  if(_which) _to=d; else { NSTimeInterval len=[_to timeIntervalSinceDate:_from]; _from=d; _to=[d dateByAddingTimeInterval:len]; }
  [self.tableView reloadData];
}
- (void)save {
  _e.title=_name.text.length?_name.text:@"Sans titre"; _e.location=_place.text; _e.allDay=_all.on; _e.calendar=_cal;
  _e.startDate=_from; _e.endDate=[_to compare:_from]==NSOrderedAscending?[_from dateByAddingTimeInterval:_all.on?0:3600]:_to;
  NSError *err=nil;
  if([_s.ek saveEvent:_e span:EKSpanThisEvent error:&err]){ [_s setPicked:_who for:_e]; [self close]; return; }
  self.title=@"Échec"; self.navigationItem.prompt=err.localizedDescription;
}
@end

@interface AUBTutorial () <UIScrollViewDelegate>
@end
@implementation AUBTutorial { UIScrollView *_pages; UIPageControl *_dots; UIButton *_next; }
- (void)viewDidLoad {
  [super viewDidLoad]; self.view.backgroundColor=[UIColor colorWithWhite:.96 alpha:1];
  CGFloat w=UIScreen.mainScreen.bounds.size.width, h=UIScreen.mainScreen.bounds.size.height;
  NSArray *p=@[@[@"Bienvenue",@"Tes journées, du matin au soir."],@[@"Le menu",@"Les trois barres ouvrent le menu : journée, 3 jours, mois."],
    @[@"Le mois",@"Fais défiler les semaines. La vue Mois est dans le menu."],@[@"Créer",@"Touche + ou fais un appui long sur la grille."]];
  _pages=[[UIScrollView alloc]initWithFrame:CGRectMake(0,0,w,h)]; _pages.pagingEnabled=YES; _pages.showsHorizontalScrollIndicator=NO;
  _pages.delegate=self; _pages.contentSize=CGSizeMake(w*4,0); [self.view addSubview:_pages];
  for(int i=0;i<4;i++){
    UIImageView *logo=[[UIImageView alloc]initWithImage:AUBLogo(U(150))]; logo.center=CGPointMake(i*w+w/2,h*.32); [_pages addSubview:logo];
    AUBLabel(_pages,CGRectMake(i*w,h*.52,w,U(36)),p[i][0],FONT(26,UIFontWeightLight),UIColor.darkGrayColor).textAlignment=NSTextAlignmentCenter;
    UILabel *t=AUBLabel(_pages,CGRectMake(i*w+32,h*.6,w-64,U(60)),p[i][1],FONT(14,UIFontWeightRegular),UIColor.grayColor); t.numberOfLines=3; t.textAlignment=NSTextAlignmentCenter;
  }
  _dots=[[UIPageControl alloc]initWithFrame:CGRectMake(0,h-U(120),w,20)]; _dots.numberOfPages=4;
  _dots.currentPageIndicatorTintColor=AUB_INK; _dots.pageIndicatorTintColor=AUB_LINE; [self.view addSubview:_dots];
  _next=[UIButton buttonWithType:UIButtonTypeCustom]; _next.frame=CGRectMake(32,h-U(44)-40,w-64,U(44));
  _next.backgroundColor=AUB_MAIN; _next.layer.cornerRadius=U(22); _next.titleLabel.font=FONT(15,UIFontWeightSemibold);
  [_next setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; [_next setTitle:@"Suivant" forState:UIControlStateNormal]; [_next addTarget:self action:@selector(next) forControlEvents:UIControlEventTouchUpInside]; [self.view addSubview:_next];
}
- (void)scrollViewDidScroll:(UIScrollView*)s {
  _dots.currentPage=lround(s.contentOffset.x/s.bounds.size.width);
  [_next setTitle:_dots.currentPage==3?@"Commencer":@"Suivant" forState:UIControlStateNormal];
}
- (void)next {
  if(_dots.currentPage==3){ self.done(); return; }
  [_pages setContentOffset:CGPointMake((_dots.currentPage+1)*_pages.bounds.size.width,0) animated:YES];
}
@end
