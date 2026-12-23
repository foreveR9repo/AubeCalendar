#import "AUBWeeks.h"
#define ROW U(54)
static const NSInteger WEEKS=1040; // 10 ans de chaque côté
@implementation AUBWeeks { UITableView *_list; NSCalendar *_g; NSDate *_base,*_day; NSInteger _rows; BOOL _placed; NSDateFormatter *_mf; }
- (instancetype)initWithFrame:(CGRect)f {
  if(!(self=[super initWithFrame:f])) return nil;
  self.clipsToBounds=YES; self.backgroundColor=UIColor.whiteColor;
  _g=[NSCalendar.currentCalendar copy]; _g.firstWeekday=1; // dimanche, comme la maquette
  NSDate *start=NSDate.date; [_g rangeOfUnit:NSCalendarUnitWeekOfYear startDate:&start interval:NULL forDate:start];
  _base=[_g dateByAddingUnit:NSCalendarUnitDay value:-7*(WEEKS/2) toDate:start options:0];
  _mf=[NSDateFormatter new]; _mf.locale=[NSLocale localeWithLocaleIdentifier:@"fr_FR"]; _mf.dateFormat=@"LLL";
  _list=[[UITableView alloc]initWithFrame:CGRectZero style:UITableViewStylePlain];
  _list.dataSource=self; _list.delegate=self; _list.rowHeight=ROW; _list.estimatedRowHeight=0;
  _list.separatorStyle=UITableViewCellSeparatorStyleNone; _list.showsVerticalScrollIndicator=NO; _list.scrollsToTop=NO;
  [self addSubview:_list];
  return self;
}
- (void)layoutSubviews {
  [super layoutSubviews]; CGFloat w=self.bounds.size.width, top=U(24);
  if(_list.bounds.size.width!=w){
    for(UIView *v in self.subviews) if(v!=_list) [v removeFromSuperview];
    for(int i=0;i<7;i++) AUBLabel(self,CGRectMake(i*w/7,0,w/7,U(22)),@[@"D",@"L",@"M",@"M",@"J",@"V",@"S"][i],FONT(11,UIFontWeightRegular),(i==0||i==6)?RGB(190,194,198):UIColor.darkGrayColor).textAlignment=NSTextAlignmentCenter;
    _list.frame=CGRectMake(0,top,w,MAX(0,self.bounds.size.height-top)); [_list reloadData];
  } else _list.frame=CGRectMake(0,top,w,MAX(0,self.bounds.size.height-top));
}
- (NSDate*)date:(NSInteger)i { return [_g dateByAddingUnit:NSCalendarUnitDay value:i toDate:_base options:0]; }
- (NSInteger)index:(NSDate*)d { return [_g components:NSCalendarUnitDay fromDate:_base toDate:[_g startOfDayForDate:d] options:0].day; }
- (NSInteger)top { return lround(_list.contentOffset.y/ROW); }
- (void)show:(NSDate*)day rows:(NSInteger)rows { _day=day; _rows=rows; [self layoutIfNeeded]; [_list reloadData]; }
- (void)reveal:(BOOL)month animated:(BOOL)animated {
  NSInteger row=[self index:_day]/7;
  if(month){ NSDate *first=_day; [_g rangeOfUnit:NSCalendarUnitMonth startDate:&first interval:NULL forDate:_day]; row=[self index:first]/7; }
  else if(_placed && row>=[self top] && row<[self top]+_rows) return;
  row=MAX(0,MIN(WEEKS-_rows,row)); [_list layoutIfNeeded];
  // au-delà de quelques semaines, on saute directement
  [_list setContentOffset:CGPointMake(0,row*ROW) animated:animated && _placed && labs(row-[self top])<9];
  _placed=YES;
}
- (NSDate*)middleDate { return [self date:([self top]+_rows/2)*7+3]; }
- (BOOL)selectionVisible { NSInteger r=[self index:_day]/7; return r>=[self top] && r<[self top]+_rows; }
- (UIView*)selectedButton {
  [_list layoutIfNeeded];
  for(UITableViewCell *c in _list.visibleCells) for(UIView *v in c.contentView.subviews) if([v isKindOfClass:UIButton.class] && ((UIButton*)v).selected) return v;
  return nil;
}
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s { return WEEKS; }
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)ip {
  UITableViewCell *c=[t dequeueReusableCellWithIdentifier:@"w"]?:[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"w"];
  c.selectionStyle=UITableViewCellSelectionStyleNone;
  [c.contentView.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
  CGFloat cw=t.bounds.size.width/7;
  UIView *line=[[UIView alloc]initWithFrame:CGRectMake(0,0,cw*7,.5)]; line.backgroundColor=AUB_LINE; [c.contentView addSubview:line];
  for(int i=0;i<7;i++){
    NSDate *d=[self date:ip.row*7+i]; NSInteger num=[_g component:NSCalendarUnitDay fromDate:d];
    BOOL sel=[_g isDate:d inSameDayAsDate:_day], we=(i==0||i==6), one=num==1;
    UIButton *b=[[UIButton alloc]initWithFrame:CGRectMake(i*cw+(cw-U(38))/2,U(8),U(38),U(38))];
    if(one) AUBLabel(c.contentView,CGRectMake(i*cw,U(10),cw,U(13)),[_mf stringFromDate:d].capitalizedString,FONT(10,UIFontWeightRegular),sel?UIColor.whiteColor:AUB_MINT).textAlignment=NSTextAlignmentCenter;
    [b setTitle:@(num).stringValue forState:UIControlStateNormal];
    [b setTitleColor:sel?UIColor.whiteColor:(one?AUB_MINT:[_g isDateInToday:d]?AUB_MAIN:we?RGB(170,174,178):RGB(90,94,98)) forState:UIControlStateNormal];
    b.titleLabel.font=FONT(17,UIFontWeightLight); b.layer.cornerRadius=U(19);
    if(one) b.titleEdgeInsets=UIEdgeInsetsMake(U(10),0,0,0);
    if(sel){ b.backgroundColor=AUB_MAIN; b.selected=YES; [b setTitleColor:UIColor.whiteColor forState:UIControlStateSelected]; b.tintColor=UIColor.clearColor; }
    b.tag=ip.row*7+i; [b addTarget:self action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside];
    [c.contentView insertSubview:b atIndex:1];
  }
  return c;
}
- (void)tap:(UIButton*)b { self.pick([self date:b.tag]); }
// arrêt sur une ligne entière, jamais au milieu d'une date
- (void)scrollViewWillEndDragging:(UIScrollView*)s withVelocity:(CGPoint)v targetContentOffset:(inout CGPoint*)p { p->y=round(p->y/ROW)*ROW; }
- (void)scrollViewDidEndDragging:(UIScrollView*)s willDecelerate:(BOOL)d { if(!d) [s setContentOffset:CGPointMake(0,round(s.contentOffset.y/ROW)*ROW) animated:YES]; }
- (void)scrollViewDidScroll:(UIScrollView*)s { if(s.isDragging || s.isDecelerating) if(self.scrolled) self.scrolled(); }
@end
