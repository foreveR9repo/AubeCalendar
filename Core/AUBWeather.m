#import "AUBWeather.h"
@implementation AUBWeather { CLLocationManager *_loc; NSDictionary *_data; NSDate *_last; }
- (void)refresh {
  if([NSUserDefaults.standardUserDefaults boolForKey:@"noWeather"] || (_last && -_last.timeIntervalSinceNow<3600)) return;
  if(!_loc){ _loc=[CLLocationManager new]; _loc.delegate=self; _loc.desiredAccuracy=kCLLocationAccuracyThreeKilometers; [_loc requestWhenInUseAuthorization]; }
  CLAuthorizationStatus s=CLLocationManager.authorizationStatus;
  if(s==kCLAuthorizationStatusAuthorizedWhenInUse || s==kCLAuthorizationStatusAuthorizedAlways) [_loc requestLocation];
}
- (void)locationManager:(CLLocationManager*)m didChangeAuthorizationStatus:(CLAuthorizationStatus)s { [self refresh]; }
- (void)locationManager:(CLLocationManager*)m didFailWithError:(NSError*)e {}
- (void)locationManager:(CLLocationManager*)m didUpdateLocations:(NSArray<CLLocation*>*)l {
  CLLocationCoordinate2D c=l.lastObject.coordinate; _last=NSDate.date;
  NSString *u=[NSString stringWithFormat:@"https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f&hourly=temperature_2m,weather_code&timezone=auto&past_days=7&forecast_days=16",c.latitude,c.longitude];
  [[NSURLSession.sharedSession dataTaskWithURL:[NSURL URLWithString:u] completionHandler:^(NSData *d,NSURLResponse *r,NSError *e){
    NSDictionary *j=d?[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL]:nil;
    NSDictionary *h=[j isKindOfClass:NSDictionary.class]?j[@"hourly"]:nil; if(!h) return;
    NSMutableDictionary *m2=[NSMutableDictionary new]; NSArray *t=h[@"time"],*v=h[@"temperature_2m"],*k=h[@"weather_code"];
    for(NSUInteger i=0;i<t.count && i<v.count && i<k.count;i++) if(v[i]!=NSNull.null && k[i]!=NSNull.null) m2[t[i]]=@[v[i],k[i]];
    dispatch_async(dispatch_get_main_queue(),^{ self->_data=m2; if(self.updated) self.updated(); });
  }] resume];
}
- (NSArray*)at:(NSDate*)day hour:(NSInteger)h {
  if([NSUserDefaults.standardUserDefaults boolForKey:@"noWeather"]) return nil;
  NSDateFormatter *f=[NSDateFormatter new]; f.locale=[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]; f.dateFormat=@"yyyy-MM-dd";
  return _data[[NSString stringWithFormat:@"%@T%02ld:00",[f stringFromDate:day],(long)h]];
}
@end
