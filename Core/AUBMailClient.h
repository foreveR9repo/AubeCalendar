#import <Foundation/Foundation.h>
// Lecture seule en IMAP chiffré (port 993). Identifiants gardés dans le trousseau.
@interface AUBMailClient : NSObject
+ (NSDictionary*)account;                 // host, user, pass — ou nil
+ (BOOL)save:(NSDictionary*)account;
+ (void)forget;
// connexion Google (OAuth + PKCE). nil tant qu'aucun identifiant n'est dans Info.plist
+ (NSString*)googleClientID;
+ (NSURL*)googleLogin:(NSString*)verifier state:(NSString*)state;
+ (void)googleAccount:(NSString*)code verifier:(NSString*)verifier done:(void(^)(NSDictionary *account,NSString *error))done;
// les 30 derniers messages : uid, from, subject, date, unread
+ (void)inbox:(NSDictionary*)account done:(void(^)(NSArray *messages,NSString *error))done;
// text ou html
+ (void)message:(NSString*)uid account:(NSDictionary*)account done:(void(^)(NSString *text,BOOL html,NSString *error))done;
@end
