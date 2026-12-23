#import "AUBDraw.h"
void AUBBottomBar(UIView *v,NSString *left,NSString *right,UIButton **l,UIButton **r){
  CGFloat w=v.bounds.size.width, h=v.bounds.size.height, low=v.safeAreaInsets.bottom, bh=U(53);
  UIView *bar=[[UIView alloc]initWithFrame:CGRectMake(0,h-bh-low,w,bh+low)]; bar.backgroundColor=UIColor.whiteColor; [v addSubview:bar];
  for(int i=0;i<2;i++){
    UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom]; b.frame=CGRectMake(i*w/2,0,w/2,bh);
    [b setTitle:i?right:left forState:UIControlStateNormal]; b.titleLabel.font=FONT(16,i?UIFontWeightRegular:UIFontWeightMedium);
    [b setTitleColor:i?RGB(30,125,170):RGB(20,20,20) forState:UIControlStateNormal];
    [b setTitleColor:RGB(170,170,170) forState:UIControlStateHighlighted]; [bar addSubview:b];
    if(i){ if(r) *r=b; } else if(l) *l=b;
  }
  for(int i=0;i<2;i++){ UIView *s=[[UIView alloc]initWithFrame:i?CGRectMake(w/2,0,.5,bh):CGRectMake(0,0,w,.5)]; s.backgroundColor=RGB(225,225,225); [bar addSubview:s]; }
}
UIImage *AUBLogo(CGFloat width){
  CGFloat r=width/2, h=r*1.25;
  UIGraphicsBeginImageContextWithOptions(CGSizeMake(width,h),NO,0);
  CGContextRef c=UIGraphicsGetCurrentContext(); CGFloat a=asin(.25);
  [[UIBezierPath bezierPathWithArcCenter:CGPointMake(r,r) radius:r startAngle:M_PI-a endAngle:a clockwise:YES] addClip];
  CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
  CGGradientRef g=CGGradientCreateWithColors(cs,(__bridge CFArrayRef)@[(id)RGB(0,224,255).CGColor,(id)RGB(0,232,120).CGColor],NULL);
  CGContextDrawLinearGradient(c,g,CGPointMake(width*.15,0),CGPointMake(width*.85,h),3);
  CGGradientRelease(g); CGColorSpaceRelease(cs);
  UIImage *i=UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext();
  return [i imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}
static void Line(CGFloat x1,CGFloat y1,CGFloat x2,CGFloat y2){
  UIBezierPath *p=[UIBezierPath bezierPath]; [p moveToPoint:CGPointMake(x1,y1)]; [p addLineToPoint:CGPointMake(x2,y2)];
  p.lineWidth=2; p.lineCapStyle=kCGLineCapRound; [p stroke];
}
static void Oval(CGFloat x,CGFloat y,CGFloat w,CGFloat h){ [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(x,y,w,h)] fill]; }
static void Box(CGFloat x,CGFloat y,CGFloat w,CGFloat h){ [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(x,y,w,h) cornerRadius:1.5] fill]; }
// grille de 24 x 24
static void Draw(NSString *n){
  if([n isEqual:@"mail"]){
    Box(2,5,20,14); CGContextSetBlendMode(UIGraphicsGetCurrentContext(),kCGBlendModeClear); Line(2,6,12,13); Line(12,13,22,6);
    CGContextSetBlendMode(UIGraphicsGetCurrentContext(),kCGBlendModeNormal);
  } else if([n isEqual:@"cols"]){ Line(6,4,6,20); Line(12,4,12,20); Line(18,4,18,20); }
  else if([n isEqual:@"plus"]){ Line(12,3,12,21); Line(3,12,21,12); }
  else if([n isEqual:@"gear"]){
    for(int i=0;i<8;i++){ CGFloat a=i*M_PI/4; UIBezierPath *p=[UIBezierPath bezierPath]; [p moveToPoint:CGPointMake(12+6*cos(a),12+6*sin(a))]; [p addLineToPoint:CGPointMake(12+10*cos(a),12+10*sin(a))]; p.lineWidth=4; [p stroke]; }
    UIBezierPath *p=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(7,7,10,10)]; p.lineWidth=4; [p stroke];
  } else if([n isEqual:@"run"]){ Oval(13,2,5,5); Line(13,9,10,15); Line(13,9,8,10); Line(13,10,18,12); Line(10,15,15,17); Line(15,17,13,22); Line(10,15,5,19); }
  else if([n isEqual:@"talk"]){ Oval(2,4,14,11); Oval(9,9,13,10); Line(5,17,6,13); Line(19,21,17,17); }
  else if([n isEqual:@"gift"]){ Box(3,8,18,4); Box(5,13,14,8); Line(12,7,8,3); Line(12,7,16,3); }
  else if([n isEqual:@"food"]){ Line(8,3,8,21); Line(5,3,5,9); Line(11,3,11,9); Line(5,10,11,10); Oval(15,3,5,11); Line(17.5,12,17.5,21); }
  else if([n isEqual:@"cal"]){ Box(4,6,16,3); UIBezierPath *p=[UIBezierPath bezierPathWithRect:CGRectMake(5,6,14,14)]; p.lineWidth=2; [p stroke]; Line(8,3,8,6); Line(16,3,16,6); }
  else if([n isEqual:@"days3"]){
    UIBezierPath *p=[UIBezierPath bezierPathWithRect:CGRectMake(3,5,18,17)]; p.lineWidth=2; [p stroke]; Line(7,2,7,5); Line(17,2,17,5); Line(3,9,21,9);
    Line(9.5,12,14.5,12); Line(14.5,12,11.5,15); Line(11.5,15,14.5,17); Line(14.5,17,12.5,19); Line(12.5,19,9.5,19);
  }
  else if([n isEqual:@"pin"]){ Oval(6,2,12,12); UIBezierPath *p=[UIBezierPath bezierPath]; [p moveToPoint:CGPointMake(7,11)]; [p addLineToPoint:CGPointMake(12,22)]; [p addLineToPoint:CGPointMake(17,11)]; [p fill]; }
  else if([n isEqual:@"sun"]){ Oval(7,7,10,10); for(int i=0;i<8;i++){ CGFloat a=i*M_PI/4; Line(12+8*cos(a),12+8*sin(a),12+10*cos(a),12+10*sin(a)); } }
  else { // cloud, rain, snow
    Oval(3,8,9,9); Oval(8,4,11,11); Oval(13,9,8,8); Box(7,11,11,6);
    if([n isEqual:@"rain"]){ Line(8,19,7,22); Line(13,19,12,22); Line(18,19,17,22); }
    if([n isEqual:@"snow"]){ Oval(6,19,3,3); Oval(11,20,3,3); Oval(16,19,3,3); }
  }
}
UIImage *AUBIcon(NSString *name,CGFloat size,UIColor *color){
  UIGraphicsBeginImageContextWithOptions(CGSizeMake(size,size),NO,0);
  CGContextScaleCTM(UIGraphicsGetCurrentContext(),size/24,size/24); [color set]; Draw(name);
  UIImage *i=UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext();
  return [i imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}
UIImage *AUBBadge(NSString *name,CGFloat size,UIColor *fill){
  UIImage *icon=AUBIcon(name,size*.64,UIColor.whiteColor);
  UIGraphicsBeginImageContextWithOptions(CGSizeMake(size,size),NO,0);
  [fill setFill]; Oval(0,0,size,size); [icon drawAtPoint:CGPointMake(size*.18,size*.18)];
  UIImage *i=UIGraphicsGetImageFromCurrentImageContext(); UIGraphicsEndImageContext(); return i;
}
