#import "AUBViews.h"
@implementation AUBGrid { NSMutableArray *_events; NSDate *_start; BOOL _scrolled; UIView *_head; }
- (void)layoutSubviews {
  [super layoutSubviews];
  CGRect r=_head.frame; r.origin.y=MAX(0,self.contentOffset.y); _head.frame=r; [self bringSubviewToFront:_head];
}
- (void)showFrom:(NSDate*)day store:(AUBStore*)store {
  [self.subviews makeObjectsPerformSelector:@selector(removeFromSuperview)];
  _events=[NSMutableArray new]; NSCalendar *g=NSCalendar.currentCalendar; _start=[g startOfDayForDate:day];
  CGFloat W=self.bounds.size.width, L=U(38), cw=(W-L)/3, H=U(40), top=U(22);
  NSDateFormatter *df=[NSDateFormatter new]; df.locale=[NSLocale localeWithLocaleIdentifier:@"fr_FR"]; df.dateFormat=@"EEE d/M";
  NSMutableArray *days=[NSMutableArray new]; NSUInteger allMax=0;
  for(int i=0;i<3;i++){
    NSDate *d=[g dateByAddingUnit:NSCalendarUnitDay value:i toDate:_start options:0];
    NSArray *ev=[store eventsForDay:d]; [days addObject:@[d,ev]];
    allMax=MAX(allMax,[ev filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"allDay == YES"]].count);
  }
  CGFloat y0=top+allMax*U(20)+U(4);
  _head=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,y0)]; _head.backgroundColor=UIColor.whiteColor; [self addSubview:_head];
  for(int h=0;h<24;h++){
    UIView *line=[[UIView alloc]initWithFrame:CGRectMake(L,y0+h*H,W-L,.5)]; line.backgroundColor=AUB_LINE; [self addSubview:line];
    AUBLabel(self,CGRectMake(4,y0+h*H-7,L,14),[NSString stringWithFormat:@"%02d h",h],FONT(10,UIFontWeightRegular),UIColor.grayColor);
  }
  for(int i=0;i<3;i++){
    NSDate *d=days[i][0]; CGFloat x=L+i*cw; int all=0; BOOL today=[g isDateInToday:d];
    UIView *col=[[UIView alloc]initWithFrame:CGRectMake(x,0,.5,y0+24*H)]; col.backgroundColor=AUB_LINE; [self addSubview:col];
    AUBLabel(_head,CGRectMake(x,2,cw,U(18)),[df stringFromDate:d],FONT(11,UIFontWeightSemibold),today?AUB_INK:UIColor.grayColor).textAlignment=NSTextAlignmentCenter;
    // chevauchements : première colonne libre
    NSMutableArray<NSDate*> *ends=[NSMutableArray new]; NSMutableArray *placed=[NSMutableArray new];
    for(EKEvent *e in days[i][1]){
      if(e.allDay){ [self add:e frame:CGRectMake(x+1,top+(all++)*U(20),cw-2,U(19))]; [_head addSubview:self.subviews.lastObject]; continue; }
      NSUInteger c=0; while(c<ends.count && [ends[c] compare:e.startDate]==NSOrderedDescending) c++;
      ends[c]=e.endDate; [placed addObject:@[e,@(c)]];
    }
    for(NSArray *p in placed){
      EKEvent *e=p[0]; CGFloat w=(cw-2)/ends.count;
      CGFloat a=MAX(0,[e.startDate timeIntervalSinceDate:d]/3600), b=MIN(24,[e.endDate timeIntervalSinceDate:d]/3600);
      [self add:e frame:CGRectMake(x+1+[p[1] intValue]*w,y0+a*H,w-1,MAX(U(16),(b-a)*H-1))];
    }
    if(today){
      UIView *now=[[UIView alloc]initWithFrame:CGRectMake(x,y0+[NSDate.date timeIntervalSinceDate:d]/3600*H,cw,1.5)];
      now.backgroundColor=UIColor.redColor; [self addSubview:now];
    }
  }
  self.contentSize=CGSizeMake(W,y0+24*H+8);
  if(!_scrolled){ _scrolled=YES; self.contentOffset=CGPointMake(0,7*H); }
  if(!self.gestureRecognizers || ![[self.gestureRecognizers valueForKey:@"class"] containsObject:UILongPressGestureRecognizer.class])
    [self addGestureRecognizer:[[UILongPressGestureRecognizer alloc]initWithTarget:self action:@selector(press:)]];
  self.tag=(NSInteger)y0;
}
- (void)add:(EKEvent*)e frame:(CGRect)r {
  UIColor *c=[UIColor colorWithCGColor:e.calendar.CGColor];
  UIButton *b=[[UIButton alloc]initWithFrame:r]; b.backgroundColor=[c colorWithAlphaComponent:.22]; b.clipsToBounds=YES;
  UIView *bar=[[UIView alloc]initWithFrame:CGRectMake(0,0,2,r.size.height)]; bar.backgroundColor=c; [b addSubview:bar];
  UILabel *l=AUBLabel(b,CGRectMake(5,1,r.size.width-6,MIN(r.size.height-2,U(30))),e.title,FONT(10.5,UIFontWeightRegular),UIColor.darkTextColor);
  l.numberOfLines=2; b.tag=_events.count; [_events addObject:e];
  [b addTarget:self action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside]; [self addSubview:b];
}
- (void)tap:(UIButton*)b { self.openEvent(_events[b.tag]); }
- (void)press:(UILongPressGestureRecognizer*)g {
  if(g.state!=UIGestureRecognizerStateBegan) return;
  CGPoint p=[g locationInView:self]; CGFloat L=U(38); if(p.x<L || p.y-self.contentOffset.y<self.tag) return;
  int day=(p.x-L)/((self.bounds.size.width-L)/3), h=MAX(0,MIN(23,(int)((p.y-self.tag)/U(40))));
  NSDate *d=[NSCalendar.currentCalendar dateByAddingUnit:NSCalendarUnitDay value:day toDate:_start options:0];
  self.createAt([d dateByAddingTimeInterval:h*3600]);
}
@end
