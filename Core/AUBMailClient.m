#import "AUBMailClient.h"
#import <Security/Security.h>
#import <CommonCrypto/CommonDigest.h>

// Les octets sont manipulés en Latin-1 (1 octet = 1 caractère) puis décodés avec le bon jeu de caractères
static NSString *Latin(NSData *d){ return [[NSString alloc]initWithData:d encoding:NSISOLatin1StringEncoding]; }
static NSData *Bytes(NSString *s){ return [s dataUsingEncoding:NSISOLatin1StringEncoding]?:NSData.data; }
static NSString *Text(NSData *d,NSString *charset){
  NSStringEncoding e=NSUTF8StringEncoding;
  if(charset.length){ CFStringEncoding c=CFStringConvertIANACharSetNameToEncoding((__bridge CFStringRef)charset); if(c!=kCFStringEncodingInvalidId) e=CFStringConvertEncodingToNSStringEncoding(c); }
  return [[NSString alloc]initWithData:d encoding:e]?:Latin(d);
}
static NSString *Match(NSString *s,NSString *pattern){
  NSRegularExpression *r=[NSRegularExpression regularExpressionWithPattern:pattern options:NSRegularExpressionCaseInsensitive error:NULL];
  NSTextCheckingResult *m=s?[r firstMatchInString:s options:0 range:NSMakeRange(0,s.length)]:nil;
  return m && [m rangeAtIndex:1].location!=NSNotFound?[s substringWithRange:[m rangeAtIndex:1]]:nil;
}
static NSData *Quoted(NSString *s){
  NSMutableData *o=[NSMutableData new]; NSData *d=Bytes(s); const unsigned char *p=d.bytes; NSUInteger n=d.length;
  for(NSUInteger i=0;i<n;i++){
    unsigned char c=p[i];
    if(c=='=' && i+1<n){
      if(p[i+1]=='\n'){ i++; continue; }
      if(p[i+1]=='\r' && i+2<n && p[i+2]=='\n'){ i+=2; continue; }
      if(i+2<n && isxdigit(p[i+1]) && isxdigit(p[i+2])){ char h[3]={p[i+1],p[i+2],0}; c=(unsigned char)strtol(h,NULL,16); i+=2; }
    }
    [o appendBytes:&c length:1];
  }
  return o;
}
static NSData *Base64(NSString *s){
  NSString *t=[[s componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] componentsJoinedByString:@""];
  t=[t substringToIndex:t.length-t.length%4]; // message coupé
  return [[NSData alloc]initWithBase64EncodedString:t options:NSDataBase64DecodingIgnoreUnknownCharacters]?:NSData.data;
}
// en-têtes « =?utf-8?B?...?= » (RFC 2047)
static NSString *Header(NSString *s){
  if(!s) return @"";
  NSRegularExpression *r=[NSRegularExpression regularExpressionWithPattern:@"=\\?([^?*]+)(?:\\*[^?]*)?\\?([bq])\\?(.*?)\\?=" options:NSRegularExpressionCaseInsensitive error:NULL];
  NSMutableString *o=[NSMutableString new]; NSUInteger at=0;
  for(NSTextCheckingResult *m in [r matchesInString:s options:0 range:NSMakeRange(0,s.length)]){
    NSString *gap=[s substringWithRange:NSMakeRange(at,m.range.location-at)];
    if([gap stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet].length) [o appendString:Text(Bytes(gap),nil)];
    NSString *cs=[s substringWithRange:[m rangeAtIndex:1]], *kind=[s substringWithRange:[m rangeAtIndex:2]].lowercaseString, *v=[s substringWithRange:[m rangeAtIndex:3]];
    [o appendString:Text([kind isEqual:@"b"]?Base64(v):Quoted([v stringByReplacingOccurrencesOfString:@"_" withString:@" "]),cs)];
    at=NSMaxRange(m.range);
  }
  [o appendString:Text(Bytes([s substringFromIndex:at]),nil)];
  return o;
}
// sépare les en-têtes (clés en minuscules) du corps
static NSDictionary *Split(NSString *raw,NSString **body){
  NSRange r=[raw rangeOfString:@"\r\n\r\n"];
  NSString *head=r.length?[raw substringToIndex:r.location]:raw;
  if(body) *body=r.length?[raw substringFromIndex:NSMaxRange(r)]:@"";
  head=[head stringByReplacingOccurrencesOfString:@"\r\n " withString:@" "];
  head=[head stringByReplacingOccurrencesOfString:@"\r\n\t" withString:@" "];
  NSMutableDictionary *d=[NSMutableDictionary new];
  for(NSString *l in [head componentsSeparatedByString:@"\r\n"]){
    NSRange c=[l rangeOfString:@":"]; if(!c.length) continue;
    d[[l substringToIndex:c.location].lowercaseString]=[[l substringFromIndex:c.location+1] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
  }
  return d;
}
// cherche le texte HTML, sinon le texte brut, dans les parties MIME
static void Walk(NSString *raw,int depth,NSString **html,NSString **plain){
  NSString *body; NSDictionary<NSString*,NSString*> *h=Split(raw,&body); NSString *type=h[@"content-type"]?:@"text/plain";
  if([h[@"content-disposition"].lowercaseString hasPrefix:@"attachment"]) return;
  NSString *low=type.lowercaseString, *bound=Match(type,@"boundary=\"?([^\";]+)");
  if([low hasPrefix:@"multipart/"] && bound && depth<6){
    NSArray *parts=[body componentsSeparatedByString:[@"--" stringByAppendingString:bound]];
    for(NSUInteger i=1;i<parts.count;i++){ NSString *p=parts[i]; if([p hasPrefix:@"--"]) break; if([p hasPrefix:@"\r\n"]) p=[p substringFromIndex:2]; Walk(p,depth+1,html,plain); }
    return;
  }
  BOOL isHtml=[low hasPrefix:@"text/html"]; if(!isHtml && ![low hasPrefix:@"text/plain"]) return;
  NSString *enc=h[@"content-transfer-encoding"].lowercaseString;
  NSData *d=[enc isEqual:@"base64"]?Base64(body):[enc isEqual:@"quoted-printable"]?Quoted(body):Bytes(body);
  NSString *t=Text(d,Match(type,@"charset=\"?([^\";\\s]+)"));
  if(isHtml){ if(!*html) *html=t; } else if(!*plain) *plain=t;
}

// ---- Google ----
static NSString *Form(NSString *s){
  NSMutableCharacterSet *ok=[NSMutableCharacterSet alphanumericCharacterSet]; [ok addCharactersInString:@"-._~"];
  return [s stringByAddingPercentEncodingWithAllowedCharacters:ok];
}
static NSString *Redirect(void){
  NSString *i=[[AUBMailClient googleClientID] stringByReplacingOccurrencesOfString:@".apps.googleusercontent.com" withString:@""];
  return [NSString stringWithFormat:@"com.googleusercontent.apps.%@:/oauth",i];
}
// appel bloquant au serveur de jetons
static NSDictionary *Token(NSDictionary *fields,NSString **error){
  NSMutableArray *p=[NSMutableArray new]; for(NSString *k in fields) [p addObject:[NSString stringWithFormat:@"%@=%@",k,Form(fields[k])]];
  NSMutableURLRequest *r=[NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://oauth2.googleapis.com/token"] cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20];
  r.HTTPMethod=@"POST"; r.HTTPBody=[[p componentsJoinedByString:@"&"] dataUsingEncoding:NSUTF8StringEncoding];
  [r setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
  dispatch_semaphore_t s=dispatch_semaphore_create(0); __block NSDictionary *j=nil; __block NSString *err=nil;
  [[NSURLSession.sharedSession dataTaskWithRequest:r completionHandler:^(NSData *d,NSURLResponse *x,NSError *e){
    if(d) j=[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL]; err=e.localizedDescription; dispatch_semaphore_signal(s); }] resume];
  dispatch_semaphore_wait(s,DISPATCH_TIME_FOREVER);
  if(j[@"access_token"]) return j;
  if(error) *error=[j[@"error"] isEqual:@"invalid_grant"]?@"Session Google expirée : déconnecte-toi puis reconnecte-toi.":(err?:j[@"error_description"]?:@"Connexion Google refusée.");
  return nil;
}

// ---- connexion IMAP (appels bloquants, toujours hors du fil principal) ----
@interface AUBIMAP : NSObject
@property NSURLSessionStreamTask *task;
@property NSMutableData *buffer;
@property NSString *error;
@property int count;
@end
@implementation AUBIMAP
- (BOOL)fill {
  dispatch_semaphore_t s=dispatch_semaphore_create(0); __block NSData *got=nil;
  [_task readDataOfMinLength:1 maxLength:65536 timeout:20 completionHandler:^(NSData *d,BOOL eof,NSError *e){ got=d; if(e) self.error=e.localizedDescription; dispatch_semaphore_signal(s); }];
  dispatch_semaphore_wait(s,DISPATCH_TIME_FOREVER);
  if(!got.length){ if(!_error) _error=@"Connexion interrompue."; return NO; }
  [_buffer appendData:got]; return YES;
}
- (NSString*)line {
  NSData *end=[NSData dataWithBytes:"\r\n" length:2];
  for(;;){
    NSRange r=[_buffer rangeOfData:end options:0 range:NSMakeRange(0,_buffer.length)];
    if(r.length){ NSString *l=Latin([_buffer subdataWithRange:NSMakeRange(0,r.location)]); [_buffer replaceBytesInRange:NSMakeRange(0,NSMaxRange(r)) withBytes:NULL length:0]; return l; }
    if(_buffer.length>2000000 || ![self fill]) return nil;
  }
}
- (NSString*)literal:(NSUInteger)n {
  if(n>2000000){ _error=@"Réponse trop grande."; return nil; }
  while(_buffer.length<n) if(![self fill]) return nil;
  NSString *s=Latin([_buffer subdataWithRange:NSMakeRange(0,n)]); [_buffer replaceBytesInRange:NSMakeRange(0,n) withBytes:NULL length:0]; return s;
}
// envoie une commande ; chaque réponse : @[texte, littéral]
- (NSArray*)run:(NSString*)command {
  if(_error) return nil;
  NSString *tag=[NSString stringWithFormat:@"a%d",++_count];
  [_task writeData:[[NSString stringWithFormat:@"%@ %@\r\n",tag,command] dataUsingEncoding:NSUTF8StringEncoding] timeout:20 completionHandler:^(NSError *e){ if(e) self.error=e.localizedDescription; }];
  NSMutableArray *out=[NSMutableArray new];
  for(;;){
    NSString *l=[self line]; if(!l) return nil;
    if([l hasPrefix:@"+"]){ [_task writeData:[NSData dataWithBytes:"\r\n" length:2] timeout:20 completionHandler:^(NSError *e){}]; continue; }
    if([l hasPrefix:[tag stringByAppendingString:@" "]]){
      if([[l substringFromIndex:tag.length+1].uppercaseString hasPrefix:@"OK"]) return out;
      _error=Text(Bytes([l substringFromIndex:tag.length+1]),nil); return nil;
    }
    NSMutableString *text=[l mutableCopy]; NSString *lit=@"", *n;
    while((n=Match(l,@"\\{(\\d+)\\}$"))){
      NSString *x=[self literal:n.integerValue]; if(!x) return nil; lit=x;
      l=[self line]; if(!l) return nil; [text appendString:l];
    }
    [out addObject:@[text,lit]];
  }
}
+ (NSString*)quote:(NSString*)s {
  s=[[s componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@""];
  s=[s stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"];
  return [NSString stringWithFormat:@"\"%@\"",[s stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""]];
}
// connexion + identification + boîte de réception en lecture seule
- (NSArray*)open:(NSDictionary*)a {
  NSString *login;
  if(a[@"refresh"]){
    NSString *err=nil; NSDictionary *t=Token(@{@"client_id":a[@"client"],@"refresh_token":a[@"refresh"],@"grant_type":@"refresh_token"},&err);
    if(!t){ _error=err; return nil; }
    NSString *auth=[NSString stringWithFormat:@"user=%@\001auth=Bearer %@\001\001",a[@"user"],t[@"access_token"]];
    login=[@"AUTHENTICATE XOAUTH2 " stringByAppendingString:[[auth dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0]];
  } else login=[NSString stringWithFormat:@"LOGIN %@ %@",[AUBIMAP quote:a[@"user"]],[AUBIMAP quote:a[@"pass"]]];
  _buffer=[NSMutableData new];
  _task=[NSURLSession.sharedSession streamTaskWithHostName:a[@"host"] port:993]; [_task resume]; [_task startSecureConnection];
  if(![self line]) return nil;
  if(![self run:login]){ if(!_error) _error=@"Connexion refusée."; return nil; }
  return [self run:@"EXAMINE INBOX"];
}
- (void)close { [self run:@"LOGOUT"]; [_task closeWrite]; [_task closeRead]; }
@end

@implementation AUBMailClient
+ (NSDictionary*)query { return @{(__bridge id)kSecClass:(__bridge id)kSecClassGenericPassword,(__bridge id)kSecAttrService:@"fr.perso.aubecalendrier.mail"}; }
+ (NSDictionary*)account {
  NSMutableDictionary *q=[[self query] mutableCopy]; q[(__bridge id)kSecReturnData]=@YES;
  CFTypeRef r=NULL; if(SecItemCopyMatching((__bridge CFDictionaryRef)q,&r)!=errSecSuccess) return nil;
  return [NSJSONSerialization JSONObjectWithData:(__bridge_transfer NSData*)r options:0 error:NULL];
}
+ (BOOL)save:(NSDictionary*)account {
  [self forget];
  NSMutableDictionary *q=[[self query] mutableCopy];
  q[(__bridge id)kSecValueData]=[NSJSONSerialization dataWithJSONObject:account options:0 error:NULL];
  q[(__bridge id)kSecAttrAccessible]=(__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly;
  return SecItemAdd((__bridge CFDictionaryRef)q,NULL)==errSecSuccess;
}
+ (void)forget { SecItemDelete((__bridge CFDictionaryRef)[self query]); }
// lu dans le schéma d'URL « com.googleusercontent.apps.XXXX » d'Info.plist
+ (NSString*)googleClientID {
  NSString *prefix=@"com.googleusercontent.apps.";
  for(NSDictionary *t in NSBundle.mainBundle.infoDictionary[@"CFBundleURLTypes"])
    for(NSString *s in t[@"CFBundleURLSchemes"]) if([s hasPrefix:prefix]) return [[s substringFromIndex:prefix.length] stringByAppendingString:@".apps.googleusercontent.com"];
  return nil;
}
+ (NSURL*)googleLogin:(NSString*)verifier state:(NSString*)state {
  unsigned char h[CC_SHA256_DIGEST_LENGTH]; NSData *v=[verifier dataUsingEncoding:NSUTF8StringEncoding]; CC_SHA256(v.bytes,(CC_LONG)v.length,h);
  NSString *c=[[NSData dataWithBytes:h length:sizeof h] base64EncodedStringWithOptions:0];
  c=[[[c stringByReplacingOccurrencesOfString:@"+" withString:@"-"] stringByReplacingOccurrencesOfString:@"/" withString:@"_"] stringByReplacingOccurrencesOfString:@"=" withString:@""];
  return [NSURL URLWithString:[NSString stringWithFormat:@"https://accounts.google.com/o/oauth2/v2/auth?client_id=%@&redirect_uri=%@&response_type=code&scope=%@&code_challenge=%@&code_challenge_method=S256&state=%@",
    Form([self googleClientID]),Form(Redirect()),Form(@"email https://mail.google.com/"),c,state]];
}
+ (void)googleAccount:(NSString*)code verifier:(NSString*)verifier done:(void(^)(NSDictionary*,NSString*))done {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
    NSString *err=nil;
    NSDictionary *t=Token(@{@"client_id":[self googleClientID],@"code":code,@"code_verifier":verifier,@"grant_type":@"authorization_code",@"redirect_uri":Redirect()},&err);
    // l'adresse est dans la 2e partie du jeton d'identité
    NSArray *parts=[t[@"id_token"] componentsSeparatedByString:@"."]; NSString *mail=nil;
    if(parts.count>1){
      NSString *p=[[parts[1] stringByReplacingOccurrencesOfString:@"-" withString:@"+"] stringByReplacingOccurrencesOfString:@"_" withString:@"/"];
      while(p.length%4) p=[p stringByAppendingString:@"="];
      NSData *d=[[NSData alloc]initWithBase64EncodedString:p options:0];
      if(d) mail=[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL][@"email"];
    }
    NSDictionary *a=mail && t[@"refresh_token"]?@{@"host":@"imap.gmail.com",@"user":mail,@"refresh":t[@"refresh_token"],@"client":[self googleClientID]}:nil;
    dispatch_async(dispatch_get_main_queue(),^{ done(a,a?nil:(err?:@"Connexion Google incomplète.")); });
  });
}
+ (void)inbox:(NSDictionary*)a done:(void(^)(NSArray*,NSString*))done {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
    AUBIMAP *c=[AUBIMAP new]; int total=0; NSMutableArray *list=[NSMutableArray new];
    for(NSArray *x in [c open:a]){ NSString *n=Match(x[0],@"^\\* (\\d+) EXISTS"); if(n) total=n.intValue; }
    if(total && !c.error){
      NSDateFormatter *df=[NSDateFormatter new]; df.locale=[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
      for(NSArray *x in [c run:[NSString stringWithFormat:@"FETCH %d:%d (UID FLAGS BODY.PEEK[HEADER.FIELDS (FROM SUBJECT DATE)])",MAX(1,total-29),total]]){
        NSString *uid=Match(x[0],@"UID (\\d+)"); if(!uid) continue;
        NSDictionary *h=Split(x[1],NULL);
        NSString *from=Header(h[@"from"]), *name=Match(from,@"^\\s*\"?([^\"<]+?)\"?\\s*<");
        NSString *ds=[[h[@"date"]?:@"" componentsSeparatedByString:@" ("] firstObject]; NSDate *date=nil;
        for(NSString *f in @[@"EEE, d MMM yyyy HH:mm:ss Z",@"d MMM yyyy HH:mm:ss Z",@"EEE, d MMM yyyy HH:mm Z"]){ df.dateFormat=f; if((date=[df dateFromString:ds])) break; }
        [list insertObject:@{@"uid":uid,@"from":name?:from,@"subject":Header(h[@"subject"]),@"date":date?:NSDate.distantPast,
          @"unread":@([x[0] rangeOfString:@"\\Seen"].location==NSNotFound)} atIndex:0];
      }
    }
    NSString *err=c.error; [c close];
    dispatch_async(dispatch_get_main_queue(),^{ done(err?nil:list,err); });
  });
}
+ (void)message:(NSString*)uid account:(NSDictionary*)a done:(void(^)(NSString*,BOOL,NSString*))done {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
    AUBIMAP *c=[AUBIMAP new]; NSString *raw=nil, *html=nil, *plain=nil;
    if([c open:a]) for(NSArray *x in [c run:[NSString stringWithFormat:@"UID FETCH %@ (BODY.PEEK[]<0.800000>)",uid]]) if([x[1] length]) raw=x[1];
    NSString *err=c.error; [c close];
    if(raw) Walk(raw,0,&html,&plain);
    dispatch_async(dispatch_get_main_queue(),^{ done(html?:plain?:@"(Message sans texte lisible)",html!=nil,err); });
  });
}
@end
