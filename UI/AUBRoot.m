#import <EventKitUI/EventKitUI.h>
#import "AUBViews.h"
@interface AUBRoot : UIViewController <UITableViewDataSource,UITableViewDelegate,EKEventEditViewDelegate,EKCalendarChooserDelegate>
@end
@implementation AUBRoot { AUBStore *_s; NSDate *_day; UIView *_strip; UITableView *_table; AUBGrid *_grid; BOOL _month,_week; NSArray *_sections; NSTimer *_timer; }
- (void)viewDidLoad {
  [super viewDidLoad]; _s=[AUBStore new]; _day=NSDate.date; self.view.backgroundColor=UIColor.whiteColor;
  self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"Auj." style:UIBarButtonItemStylePlain target:self action:@selector(today)];
  self.navigationItem.rightBarButtonItems=@[
    [[UIBarButtonItem alloc]initWithTitle:@"⚙︎" style:UIBarButtonItemStylePlain target:self action:@selector(settings)],
    [[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)],
    [[UIBarButtonItem alloc]initWithTitle:@"|||" style:UIBarButtonItemStylePlain target:self action:@selector(toggle)]];
  _strip=[UIView new]; _table=[UITableView new]; _table.dataSource=self; _table.delegate=self; _table.separatorColor=AUB_LINE;
  _grid=[AUBGrid new]; _grid.hidden=YES; __weak typeof(self) me=self;
  _grid.openEvent=^(EKEvent *e){ [me open:e]; }; _grid.createAt=^(NSDate *d){ [me create:d]; };
  for(UIView *v in @[_strip,_table,_grid]) [self.view addSubview:v];
  for(NSNumber *d in @[@(UISwipeGestureRecognizerDirectionLeft),@(UISwipeGestureRecognizerDirectionRight),@(UISwipeGestureRecognizerDirectionUp),@(UISwipeGestureRecognizerDirectionDown)]){
    UISwipeGestureRecognizer *g=[[UISwipeGestureRecognizer alloc]initWithTarget:self action:@selector(swipe:)]; g.direction=d.unsignedIntegerValue; [_strip addGestureRecognizer:g];
  }
  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reload) name:EKEventStoreChangedNotification object:_s.ek];
  _timer=[NSTimer scheduledTimerWithTimeInterval:60 target:self selector:@selector(reload) userInfo:nil repeats:YES];
  [_s.ek requestAccessToEntityType:EKEntityTypeEvent completion:^(BOOL ok,NSError *err){ dispatch_async(dispatch_get_main_queue(),^{
    if(ok){ [me reload]; return; }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Accès refusé" message:@"Autorise Aube dans Réglages > Confidentialité > Calendriers." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]]; [me presentViewController:a animated:YES completion:nil];
  });}];
}
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; [self reload]; }
- (void)reload {
  CGRect a=UIEdgeInsetsInsetRect(self.view.bounds,self.view.safeAreaInsets);
  int rows=_month?6:2; CGFloat rh=U(36), sh=U(18)+rows*rh;
  _strip.frame=CGRectMake(a.origin.x,a.origin.y,a.size.width,_week?0:sh); _strip.hidden=_week;
  CGRect body=CGRectMake(a.origin.x,CGRectGetMaxY(_strip.frame),a.size.width,CGRectGetMaxY(a)-CGRectGetMaxY(_strip.frame));
  _table.frame=_grid.frame=body; _table.hidden=_week; _grid.hidden=!_week;
  NSDateFormatter *df=[NSDateFormatter new]; df.locale=[NSLocale localeWithLocaleIdentifier:@"fr_FR"]; df.dateFormat=@"LLLL yyyy"; self.title=[df stringFromDate:_day].capitalizedString;
  if(_week){ [_grid showFrom:_day store:_s]; return; }
  [_strip.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
  NSCalendar *g=[NSCalendar.currentCalendar copy]; g.firstWeekday=1; // dimanche, comme la maquette
  NSDate *first=_day; if(_month) [g rangeOfUnit:NSCalendarUnitMonth startDate:&first interval:NULL forDate:_day];
  [g rangeOfUnit:NSCalendarUnitWeekOfYear startDate:&first interval:NULL forDate:first];
  CGFloat cw=a.size.width/7;
  for(int i=0;i<7;i++) AUBLabel(_strip,CGRectMake(i*cw,0,cw,U(18)),@[@"D",@"L",@"M",@"M",@"J",@"V",@"S"][i],FONT(10,UIFontWeightRegular),UIColor.grayColor).textAlignment=NSTextAlignmentCenter;
  for(int i=0;i<rows*7;i++){
    NSDate *d=[g dateByAddingUnit:NSCalendarUnitDay value:i toDate:first options:0];
    UIButton *b=[[UIButton alloc]initWithFrame:CGRectMake(i%7*cw+(cw-U(28))/2,U(18)+i/7*rh+U(4),U(28),U(28))];
    BOOL sel=[g isDate:d inSameDayAsDate:_day];
    [b setTitle:@([g component:NSCalendarUnitDay fromDate:d]).stringValue forState:UIControlStateNormal];
    [b setTitleColor:sel?UIColor.whiteColor:([g isDateInToday:d]?AUB_MAIN:UIColor.darkGrayColor) forState:UIControlStateNormal];
    b.titleLabel.font=FONT(14,UIFontWeightRegular); b.backgroundColor=sel?AUB_MAIN:UIColor.clearColor; b.layer.cornerRadius=U(14);
    b.tag=[g components:NSCalendarUnitDay fromDate:[g startOfDayForDate:_day] toDate:d options:0].day;
    [b addTarget:self action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside]; [_strip addSubview:b];
  }
  NSMutableArray *m=[NSMutableArray new],*p=[NSMutableArray new],*s=[NSMutableArray new];
  for(EKEvent *e in [_s eventsForDay:_day]){
    NSInteger h=[g component:NSCalendarUnitHour fromDate:e.startDate];
    [(e.allDay||h<12?m:h<18?p:s) addObject:e];
  }
  _sections=@[@[@"Matin",m],@[@"Après-midi",p],@[@"Soirée",s]]; [_table reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView*)t { return _sections.count; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return [_sections[s][1] count]; }
- (NSString*)tableView:(UITableView*)t titleForHeaderInSection:(NSInteger)s { return _sections[s][0]; }
- (CGFloat)tableView:(UITableView*)t heightForRowAtIndexPath:(NSIndexPath*)i { return U(52); }
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i {
  UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  EKEvent *e=_sections[i.section][1][i.row]; CGFloat w=t.bounds.size.width;
  NSString *time=e.allDay?@"Journée":[NSDateFormatter localizedStringFromDate:e.startDate dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
  AUBLabel(c.contentView,CGRectMake(12,U(8),U(56),U(16)),time,FONT(11,UIFontWeightRegular),UIColor.darkGrayColor);
  UIView *dot=[[UIView alloc]initWithFrame:CGRectMake(U(72),U(8),U(18),U(18))]; dot.layer.cornerRadius=U(9); dot.backgroundColor=[UIColor colorWithCGColor:e.calendar.CGColor]; [c.contentView addSubview:dot];
  AUBLabel(c.contentView,CGRectMake(U(100),U(7),w-U(108),U(20)),e.title,FONT(15,UIFontWeightRegular),UIColor.darkTextColor);
  NSMutableArray *info=[NSMutableArray new]; if(e.location.length) [info addObject:e.location];
  for(EKParticipant *x in e.attendees) if(x.name) [info addObject:x.name];
  AUBLabel(c.contentView,CGRectMake(U(100),U(28),w-U(108),U(16)),[info componentsJoinedByString:@" · "],FONT(11,UIFontWeightRegular),UIColor.grayColor);
  return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i { [t deselectRowAtIndexPath:i animated:YES]; [self open:_sections[i.section][1][i.row]]; }
- (void)shift:(NSInteger)n unit:(NSCalendarUnit)u { _day=[NSCalendar.currentCalendar dateByAddingUnit:u value:n toDate:_day options:0]; [self reload]; }
- (void)pick:(UIButton*)b { [self shift:b.tag unit:NSCalendarUnitDay]; }
- (void)today { _day=NSDate.date; [self reload]; }
- (void)toggle { _week=!_week; [self reload]; }
- (void)swipe:(UISwipeGestureRecognizer*)g {
  if(g.direction&(UISwipeGestureRecognizerDirectionUp|UISwipeGestureRecognizerDirectionDown)){ _month=g.direction==UISwipeGestureRecognizerDirectionDown; [self reload]; return; }
  [self shift:g.direction==UISwipeGestureRecognizerDirectionLeft?1:-1 unit:_month?NSCalendarUnitMonth:NSCalendarUnitWeekOfYear];
}
- (void)add { [self create:[_day dateByAddingTimeInterval:0]]; }
- (void)create:(NSDate*)d { EKEvent *e=[EKEvent eventWithEventStore:_s.ek]; e.startDate=d; e.endDate=[d dateByAddingTimeInterval:3600]; e.calendar=_s.ek.defaultCalendarForNewEvents; [self open:e]; }
- (void)open:(EKEvent*)e { EKEventEditViewController *v=[EKEventEditViewController new]; v.eventStore=_s.ek; v.event=e; v.editViewDelegate=self; [self presentViewController:v animated:YES completion:nil]; }
- (void)eventEditViewController:(EKEventEditViewController*)v didCompleteWithAction:(EKEventEditViewAction)a { [v dismissViewControllerAnimated:YES completion:^{ [self reload]; }]; }
- (void)settings {
  UIAlertController *a=[UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
  [a addAction:[UIAlertAction actionWithTitle:@"Calendriers" style:0 handler:^(id x){
    EKCalendarChooser *c=[[EKCalendarChooser alloc]initWithSelectionStyle:EKCalendarChooserSelectionStyleMultiple displayStyle:EKCalendarChooserDisplayAllCalendars entityType:EKEntityTypeEvent eventStore:self->_s.ek];
    c.selectedCalendars=self->_s.selected; c.delegate=self; c.showsDoneButton=YES;
    [self presentViewController:[[UINavigationController alloc]initWithRootViewController:c] animated:YES completion:nil];
  }]];
  for(NSArray *o in @[@[@"Plus dense",@(-.05)],@[@"Moins dense",@.05]]) [a addAction:[UIAlertAction actionWithTitle:o[0] style:0 handler:^(id x){
    double f=[NSUserDefaults.standardUserDefaults doubleForKey:@"fine"]; f=MAX(.85,MIN(1.15,(f>0?f:1)+[o[1] doubleValue]));
    [NSUserDefaults.standardUserDefaults setDouble:f forKey:@"fine"]; [self reload]; }]];
  [a addAction:[UIAlertAction actionWithTitle:@"Annuler" style:UIAlertActionStyleCancel handler:nil]];
  [self presentViewController:a animated:YES completion:nil];
}
- (void)calendarChooserDidFinish:(EKCalendarChooser*)c { _s.selected=c.selectedCalendars; [c dismissViewControllerAnimated:YES completion:^{ [self reload]; }]; }
@end
