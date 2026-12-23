#import <CoreLocation/CoreLocation.h>
// Météo Open-Meteo (gratuite, sans clé)
@interface AUBWeather : NSObject <CLLocationManagerDelegate>
@property(copy) void (^updated)(void);
- (void)refresh;
// @[température, code météo] ou nil
- (NSArray*)at:(NSDate*)day hour:(NSInteger)h;
@end
