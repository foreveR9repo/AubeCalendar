#import "AUBViews.h"
#import "AUBScreens.h"
#import "AUBDraw.h"
#import "Core/AUBWeather.h"
@interface AUBRoot : UIViewController <UITableViewDataSource,UITableViewDelegate>
@end
@implementation AUBRoot { AUBStore *_s; NSDate *_day; UIView *_strip; UITableView *_table; AUBGrid *_grid; BOOL _month,_week; NSArray *_sections; NSTimer *_timer; UIView *_bar; UILabel *_month_l; AUBWeather *_sky; }
- (void)viewDidLoad {
  [super viewDidLoad]; _s=[AUBStore new]; _day=NSDate.date; self.view.backgroundColor=UIColor.whiteColor;
  _bar=[UIView new]; [self.view addSubview:_bar];
  NSArray *icons=@[@"mail",@"cols",@"plus",@"gear"]; SEL acts[4]={@selector(mail),@selector(toggle),@selector(add),@selector(settings)};
  NSArray *names=@[@"Mail",@"Vue 3 jours",@"Nouvel événement",@"Réglages"];
  for(int i=0;i<4;i++){ UIButton *x=[UIButton new]; [x setImage:AUBIcon(icons[i],U(24),AUB_GREY) forState:UIControlStateNormal]; x.accessibilityLabel=names[i]; x.tag=i+1; [x addTarget:self action:acts[i] forControlEvents:UIControlEventTouchUpInside]; [_bar addSubview:x]; }
  UIButton *logo=[UIButton new]; [logo setImage:AUBLogo(U(34)) forState:UIControlStateNormal]; logo.accessibilityLabel=@"Aujourd’hui"; [logo addTarget:self action:@selector(today) forControlEvents:UIControlEventTouchUpInside]; [_bar addSubview:logo];
  _month_l=AUBLabel(_bar,CGRectZero,@"",FONT(13,UIFontWeightRegular),AUB_GREY);
  _sky=[AUBWeather new];
  _strip=[UIView new]; _table=[[UITableView alloc]initWithFrame:CGRectZero style:UITableViewStylePlain]; _table.backgroundColor=UIColor.whiteColor; _table.tableFooterView=[UIView new];
  if(@available(iOS 15.0,*)) _table.sectionHeaderTopPadding=0; // pas d’espace en trop sur iOS 15+ _table.dataSource=self; _table.delegate=self; _table.separatorColor=AUB_LINE;
  _grid=[AUBGrid new]; _grid.hidden=YES; __weak typeof(self) me=self;
  _sky.updated=^{ [me reload]; };
  _grid.openEvent=^(EKEvent *e){ [me open:e]; }; _grid.createAt=^(NSDate *d){ [me create:d]; };
  for(UIView *v in @[_strip,_table,_grid]) [self.view addSubview:v];
  for(NSNumber *d in @[@(UISwipeGestureRecognizerDirectionLeft),@(UISwipeGestureRecognizerDirectionRight),@(UISwipeGestureRecognizerDirectionUp),@(UISwipeGestureRecognizerDirectionDown)]){
    UISwipeGestureRecognizer *g=[[UISwipeGestureRecognizer alloc]initWithTarget:self action:@selector(swipe:)]; g.direction=d.unsignedIntegerValue; [_strip addGestureRecognizer:g];
  }
  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reload) name:EKEventStoreChangedNotification object:_s.ek];
  [NSNotificationCenter.defaultCenter addObserver:_sky selector:@selector(refresh) name:UIApplicationDidBecomeActiveNotification object:nil];
  _timer=[NSTimer scheduledTimerWithTimeInterval:60 target:self selector:@selector(reload) userInfo:nil repeats:YES];
  [_s.ek requestAccessToEntityType:EKEntityTypeEvent completion:^(BOOL ok,NSError *err){ dispatch_async(dispatch_get_main_queue(),^{
    if(ok){ [me reload]; [me askContacts]; return; }
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Accès refusé" message:@"Autorise Aube dans Réglages > Confidentialité > Calendriers." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]]; [me presentViewController:a animated:YES completion:nil];
  });}];
}
- (void)viewWillAppear:(BOOL)x { [super viewWillAppear:x]; [self.navigationController setNavigationBarHidden:YES animated:NO]; [self reload]; }
- (void)askContacts { [_s.contacts requestAccessForEntityType:CNEntityTypeContacts completionHandler:^(BOOL ok,NSError *e){ dispatch_async(dispatch_get_main_queue(),^{ [self reload]; [self->_sky refresh]; }); }]; }
- (void)mail { [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"message://"] options:@{} completionHandler:nil]; }
- (void)viewDidLayoutSubviews { [super viewDidLayoutSubviews]; [self reload]; }
- (void)reload {
  CGRect a=UIEdgeInsetsInsetRect(self.view.bounds,self.view.safeAreaInsets);
  CGFloat bh=U(52), slot=U(59);
  _bar.frame=CGRectMake(a.origin.x,a.origin.y,a.size.width,bh);
  for(UIView *v in _bar.subviews) if(v.tag) v.frame=CGRectMake(a.size.width-(5-v.tag)*slot,0,slot,bh); else if([v isKindOfClass:UIButton.class]) v.frame=CGRectMake(4,0,U(56),bh);
  _month_l.frame=CGRectMake(U(60),0,a.size.width-U(60)-4*slot,bh);
  int rows=_month?6:2; CGFloat rh=U(54), sh=U(24)+rows*rh;
  _strip.frame=CGRectMake(a.origin.x,CGRectGetMaxY(_bar.frame),a.size.width,_week?0:sh); _strip.hidden=_week;
  CGRect body=CGRectMake(a.origin.x,CGRectGetMaxY(_strip.frame),a.size.width,CGRectGetMaxY(a)-CGRectGetMaxY(_strip.frame));
  _table.frame=_grid.frame=body; _table.hidden=_week; _grid.hidden=!_week;
  NSDateFormatter *df=[NSDateFormatter new]; df.locale=[NSLocale localeWithLocaleIdentifier:@"fr_FR"]; df.dateFormat=@"LLLL yyyy"; _month_l.text=(_week||_month)?[df stringFromDate:_day].capitalizedString:@""; _month_l.adjustsFontSizeToFitWidth=YES;
  if(_week){ [_grid showFrom:_day store:_s]; return; }
  [_strip.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
  NSCalendar *g=[NSCalendar.currentCalendar copy]; g.firstWeekday=1; // dimanche, comme la maquette
  NSDate *first=_day; if(_month) [g rangeOfUnit:NSCalendarUnitMonth startDate:&first interval:NULL forDate:_day];
  [g rangeOfUnit:NSCalendarUnitWeekOfYear startDate:&first interval:NULL forDate:first];
  CGFloat cw=a.size.width/7;
  for(int i=0;i<7;i++) AUBLabel(_strip,CGRectMake(i*cw,0,cw,U(22)),@[@"D",@"L",@"M",@"M",@"J",@"V",@"S"][i],FONT(11,UIFontWeightRegular),(i==0||i==6)?RGB(190,194,198):UIColor.darkGrayColor).textAlignment=NSTextAlignmentCenter;
  NSDateFormatter *mf=[NSDateFormatter new]; mf.locale=df.locale; mf.dateFormat=@"LLL";
  for(int i=0;i<rows;i++){ UIView *l=[[UIView alloc]initWithFrame:CGRectMake(0,U(24)+i*rh,a.size.width,.5)]; l.backgroundColor=AUB_LINE; [_strip addSubview:l]; }
  for(int i=0;i<rows*7;i++){
    NSDate *d=[g dateByAddingUnit:NSCalendarUnitDay value:i toDate:first options:0];
    CGFloat y=U(24)+i/7*rh; NSInteger num=[g component:NSCalendarUnitDay fromDate:d];
    BOOL sel=[g isDate:d inSameDayAsDate:_day], we=(i%7==0||i%7==6), one=num==1;
    UIButton *b=[[UIButton alloc]initWithFrame:CGRectMake(i%7*cw+(cw-U(38))/2,y+U(8),U(38),U(38))];
    if(one) AUBLabel(_strip,CGRectMake(i%7*cw,y+U(10),cw,U(13)),[mf stringFromDate:d].capitalizedString,FONT(10,UIFontWeightRegular),AUB_MINT).textAlignment=NSTextAlignmentCenter;
    [b setTitle:@(num).stringValue forState:UIControlStateNormal];
    [b setTitleColor:sel?UIColor.whiteColor:(one?AUB_MINT:[g isDateInToday:d]?AUB_MAIN:we?RGB(170,174,178):RGB(90,94,98)) forState:UIControlStateNormal];
    b.titleLabel.font=FONT(17,UIFontWeightLight); b.layer.cornerRadius=U(19);
    if(one) b.titleEdgeInsets=UIEdgeInsetsMake(U(10),0,0,0);
    if(sel){ b.backgroundColor=AUB_MAIN; [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal]; }
    b.tag=[g components:NSCalendarUnitDay fromDate:[g startOfDayForDate:_day] toDate:d options:0].day;
    [b addTarget:self action:@selector(pick:) forControlEvents:UIControlEventTouchUpInside]; [_strip addSubview:b];
  }
  // lignes : @[événement] ou, pour les anniversaires, tous ceux du moment regroupés
  NSMutableArray *parts=[@[[NSMutableArray new],[NSMutableArray new],[NSMutableArray new]] mutableCopy], *gifts=[NSMutableArray new];
  for(EKEvent *e in [_s eventsForDay:_day]){
    if(e.calendar.type==EKCalendarTypeBirthday){ [gifts addObject:e]; continue; }
    NSInteger h=[g component:NSCalendarUnitHour fromDate:e.startDate];
    [parts[e.allDay||h<12?0:h<18?1:2] addObject:@[e]];
  }
  if(gifts.count) [parts[2] addObject:gifts];
  _sections=@[@[@"Matin",parts[0]],@[@"Après-midi",parts[1]],@[@"Soirée",parts[2]]]; [_table reloadData];
  df.dateFormat=@"EEEE d MMMM";
  UIView *head=[[UIView alloc]initWithFrame:CGRectMake(0,0,a.size.width,U(34))]; head.backgroundColor=RGB(244,247,250);
  NSString *long_=[df stringFromDate:_day].uppercaseString, *prefix=[g isDateInToday:_day]?@"AUJOURD’HUI • ":@"";
  NSMutableAttributedString *t=[[NSMutableAttributedString alloc]initWithString:[prefix stringByAppendingString:long_] attributes:@{NSFontAttributeName:FONT(13,UIFontWeightRegular),NSForegroundColorAttributeName:AUB_MAIN}];
  if(prefix.length) [t addAttribute:NSFontAttributeName value:FONT(13,UIFontWeightBold) range:NSMakeRange(0,11)];
  AUBLabel(head,CGRectMake(U(16),0,a.size.width-U(32),U(34)),nil,nil,nil).attributedText=t;
  _table.tableHeaderView=head;
}
- (CGFloat)tableView:(UITableView*)t heightForHeaderInSection:(NSInteger)s { return U(38); }
- (UIView*)tableView:(UITableView*)t viewForHeaderInSection:(NSInteger)s {
  CGFloat w=t.bounds.size.width; UIView *v=[[UIView alloc]initWithFrame:CGRectMake(0,0,w,U(38))]; v.backgroundColor=UIColor.whiteColor;
  AUBLabel(v,CGRectMake(U(16),0,w/2,U(38)),_sections[s][0],FONT(14,UIFontWeightRegular),AUB_MINT);
  NSInteger now=[NSCalendar.currentCalendar component:NSCalendarUnitHour fromDate:NSDate.date];
  if([NSCalendar.currentCalendar isDateInToday:_day] && s==(now<12?0:now<18?1:2)) AUBLabel(v,CGRectMake(0,0,U(12),U(38)),@"▶",FONT(9,UIFontWeightRegular),AUB_MINT);
  NSArray *m=[_sky at:_day hour:(s==0?9:s==1?15:20)];
  if(m){
    int k=[m[1] intValue]; NSString *n=k<=1?@"sun":k<=48?@"cloud":((k>=71&&k<=77)||k==85||k==86)?@"snow":@"rain";
    UIImageView *i=[[UIImageView alloc]initWithImage:AUBIcon(n,U(20),UIColor.darkGrayColor)]; i.frame=CGRectMake(w-U(72),U(9),U(20),U(20)); [v addSubview:i];
    AUBLabel(v,CGRectMake(w-U(48),0,U(36),U(38)),[NSString stringWithFormat:@"%ld°",lround([m[0] doubleValue])],FONT(14,UIFontWeightRegular),UIColor.darkTextColor).textAlignment=NSTextAlignmentRight;
  }
  UIView *l=[[UIView alloc]initWithFrame:CGRectMake(0,U(38)-.5,w,.5)]; l.backgroundColor=AUB_LINE; [v addSubview:l];
  return v;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView*)t { return _sections.count; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return [_sections[s][1] count]; }
- (NSString*)tableView:(UITableView*)t titleForHeaderInSection:(NSInteger)s { return _sections[s][0]; }
- (NSArray*)peopleInRow:(NSArray*)row {
  NSMutableArray *p=[NSMutableArray new]; for(EKEvent *e in row) [p addObjectsFromArray:[_s peopleFor:e]]; return p;
}
- (BOOL)isGift:(NSArray*)row { return ((EKEvent*)row[0]).calendar.type==EKCalendarTypeBirthday; }
- (CGFloat)tableView:(UITableView*)t heightForRowAtIndexPath:(NSIndexPath*)i {
  NSArray *row=_sections[i.section][1][i.row]; BOOL faces=[self peopleInRow:row].count>0;
  if([self isGift:row]) return faces?U(66):U(52);
  return U(48)+(faces?U(52):0)+(((EKEvent*)row[0]).location.length?U(24):0);
}
- (UIImageView*)face:(CNContact*)c size:(CGFloat)d {
  UIImageView *v=[[UIImageView alloc]initWithFrame:CGRectMake(0,0,d,d)]; v.layer.cornerRadius=d/2; v.clipsToBounds=YES; v.contentMode=UIViewContentModeScaleAspectFill;
  v.accessibilityLabel=c.givenName;
  if(c.thumbnailImageData){ v.image=[UIImage imageWithData:c.thumbnailImageData]; return v; }
  v.backgroundColor=RGB(200,208,216);
  NSString *ini=[NSString stringWithFormat:@"%@%@",c.givenName.length?[c.givenName substringWithRange:[c.givenName rangeOfComposedCharacterSequenceAtIndex:0]]:@"",c.familyName.length?[c.familyName substringWithRange:[c.familyName rangeOfComposedCharacterSequenceAtIndex:0]]:@""];
  AUBLabel(v,v.bounds,ini.uppercaseString,FONT(15,UIFontWeightRegular),UIColor.whiteColor).textAlignment=NSTextAlignmentCenter;
  return v;
}
- (NSArray*)look:(EKEvent*)e {
  if(e.calendar.type==EKCalendarTypeBirthday) return @[@"gift",RGB(94,110,130)];
  NSString *t=[(e.title?:@"") stringByFoldingWithOptions:NSDiacriticInsensitiveSearch|NSCaseInsensitiveSearch locale:nil];
  NSArray *kinds=@[@[@"run",RGB(255,171,46),@"courir|course|footing|running|run|sport|gym|muscu|foot|velo|piscine"],
    @[@"talk",RGB(52,214,140),@"reunion|meeting|appel|call|rdv|rendez|visio|entretien"],
    @[@"food",RGB(240,98,146),@"dejeuner|diner|resto|restaurant|repas|brunch|lunch"],
    @[@"gift",RGB(94,110,130),@"anniv|anniversaire|birthday|fete|noel"]];
  for(NSArray *k in kinds) if([t rangeOfString:[NSString stringWithFormat:@"\\b(%@)\\b",k[2]] options:NSRegularExpressionSearch].length) return k;
  return @[@"cal",[UIColor colorWithCGColor:e.calendar.CGColor]];
}
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i {
  UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  NSArray *row=_sections[i.section][1][i.row]; EKEvent *e=row[0]; CGFloat w=t.bounds.size.width, x=U(112);
  BOOL gift=[self isGift:row]; NSArray *look=[self look:e], *who=[self peopleInRow:row];
  UIImageView *dot=[[UIImageView alloc]initWithImage:AUBBadge(look[0],U(28),look[1])]; dot.frame=CGRectMake(U(75),gift?U(who.count?19:12):U(10),U(28),U(28)); [c.contentView addSubview:dot];
  CGFloat y=U(10);
  if(!gift){
    NSString *time=e.allDay?@"Journée":[NSDateFormatter localizedStringFromDate:e.startDate dateStyle:NSDateFormatterNoStyle timeStyle:NSDateFormatterShortStyle];
    AUBLabel(c.contentView,CGRectMake(U(16),U(12),U(58),U(16)),time,FONT(13,UIFontWeightRegular),UIColor.darkTextColor);
    if(!e.allDay){
      long m=(long)([e.endDate timeIntervalSinceDate:e.startDate]/60);
      NSString *d=m<60?[NSString stringWithFormat:@"%ld min",m]:m%60?[NSString stringWithFormat:@"%ld h %02ld",m/60,m%60]:[NSString stringWithFormat:@"%ld h",m/60];
      AUBLabel(c.contentView,CGRectMake(U(16),U(28),U(58),U(16)),d,FONT(12,UIFontWeightRegular),UIColor.grayColor);
    }
    AUBLabel(c.contentView,CGRectMake(x,U(12),w-x-8,U(24)),e.title,FONT(17,UIFontWeightRegular),UIColor.darkTextColor);
    y=U(44);
  } else if(!who.count) AUBLabel(c.contentView,CGRectMake(x,U(14),w-x-8,U(24)),[[row valueForKey:@"title"] componentsJoinedByString:@", "],FONT(15,UIFontWeightRegular),UIColor.darkTextColor);
  if(who.count){
    CGFloat d=U(42), fx=x; NSUInteger max=MAX(1,(NSInteger)((w-x)/(d+U(8))));
    for(NSUInteger k=0;k<MIN(max,who.count);k++){
      UIImageView *f=[self face:who[k] size:d]; f.frame=CGRectMake(fx,y,d,d); [c.contentView addSubview:f]; fx+=d+U(8);
    }
    if(who.count==1 && !gift){ CNContact *p=who[0]; AUBLabel(c.contentView,CGRectMake(fx+4,y,w-fx-12,d),[[NSString stringWithFormat:@"%@ %@",p.givenName,p.familyName] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet],FONT(14,UIFontWeightRegular),AUB_MAIN); }
    y+=U(52);
  }
  if(!gift && e.location.length){
    UIImageView *p=[[UIImageView alloc]initWithImage:AUBIcon(@"pin",U(13),AUB_GREY)]; p.frame=CGRectMake(x,y+U(2),U(13),U(13)); [c.contentView addSubview:p];
    AUBLabel(c.contentView,CGRectMake(x+U(17),y,w-x-U(25),U(17)),e.location,FONT(13,UIFontWeightRegular),AUB_GREY);
  }
  return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i {
  [t deselectRowAtIndexPath:i animated:YES]; NSArray *row=_sections[i.section][1][i.row];
  if(![self isGift:row]){ [self open:row[0]]; return; }
  UIAlertController *a=[UIAlertController alertControllerWithTitle:@"Anniversaires" message:[[row valueForKey:@"title"] componentsJoinedByString:@"\n"] preferredStyle:UIAlertControllerStyleAlert];
  [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]]; [self presentViewController:a animated:YES completion:nil];
}
- (void)shift:(NSInteger)n unit:(NSCalendarUnit)u { _day=[NSCalendar.currentCalendar dateByAddingUnit:u value:n toDate:_day options:0]; [self reload]; }
- (void)pick:(UIButton*)b { [self shift:b.tag unit:NSCalendarUnitDay]; }
- (void)today { _day=NSDate.date; _week=NO; [self reload]; }
- (void)toggle { _week=!_week; [self reload]; }
- (void)swipe:(UISwipeGestureRecognizer*)g {
  if(g.direction&(UISwipeGestureRecognizerDirectionUp|UISwipeGestureRecognizerDirectionDown)){ _month=g.direction==UISwipeGestureRecognizerDirectionDown; [self reload]; return; }
  [self shift:g.direction==UISwipeGestureRecognizerDirectionLeft?1:-1 unit:_month?NSCalendarUnitMonth:NSCalendarUnitWeekOfYear];
}
- (void)add { [self create:[_day dateByAddingTimeInterval:0]]; }
- (void)create:(NSDate*)d { EKEvent *e=[EKEvent eventWithEventStore:_s.ek]; e.startDate=d; e.endDate=[d dateByAddingTimeInterval:3600]; e.calendar=_s.ek.defaultCalendarForNewEvents; [self open:e]; }
- (void)open:(EKEvent*)e { [self presentViewController:AUBWrap([[AUBEditor alloc]initWithStore:_s event:e]) animated:YES completion:nil]; }
- (void)settings { [self presentViewController:AUBWrap([[AUBSettings alloc]initWithStore:_s]) animated:YES completion:nil]; }
@end
