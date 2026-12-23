#import "AUBMail.h"
#import "Core/AUBMailClient.h"
#import <WebKit/WebKit.h>

@interface AUBReader : UIViewController <WKNavigationDelegate>
@property NSDictionary *message,*account;
@end
@implementation AUBReader { WKWebView *_web; BOOL _loaded; }
- (void)viewDidLoad {
  [super viewDidLoad]; self.view.backgroundColor=UIColor.whiteColor; self.title=_message[@"from"];
  WKWebViewConfiguration *c=[WKWebViewConfiguration new]; c.preferences.javaScriptEnabled=NO;
  _web=[[WKWebView alloc]initWithFrame:self.view.bounds configuration:c]; _web.navigationDelegate=self;
  _web.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [self.view addSubview:_web];
  [self page:@"<p style='color:#999'>Chargement…</p>"];
  [AUBMailClient message:_message[@"uid"] account:_account done:^(NSString *text,BOOL html,NSString *error){
    if(error){ [self page:[self escape:error]]; return; }
    [self page:html?text:[NSString stringWithFormat:@"<div style='white-space:pre-wrap;word-wrap:break-word'>%@</div>",[self escape:text]]];
  }];
}
- (NSString*)escape:(NSString*)s {
  s=[s stringByReplacingOccurrencesOfString:@"&" withString:@"&amp;"];
  s=[s stringByReplacingOccurrencesOfString:@"<" withString:@"&lt;"];
  return [s stringByReplacingOccurrencesOfString:@">" withString:@"&gt;"];
}
// images distantes et scripts bloqués (pas de pistage)
- (void)page:(NSString*)body {
  NSString *h=[NSString stringWithFormat:@"<meta charset='utf-8'><meta http-equiv='Content-Security-Policy' content=\"default-src 'none'; style-src 'unsafe-inline'; img-src data:\"><meta name='viewport' content='width=device-width,initial-scale=1'><style>body{font:15px -apple-system;margin:14px;word-wrap:break-word}img,table{max-width:100%%}</style><h3 style='font-weight:400'>%@</h3>%@",[self escape:_message[@"subject"]],body];
  _loaded=NO; [_web loadHTMLString:h baseURL:nil];
}
- (void)webView:(WKWebView*)w decidePolicyForNavigationAction:(WKNavigationAction*)a decisionHandler:(void(^)(WKNavigationActionPolicy))d {
  if(a.navigationType==WKNavigationTypeLinkActivated){ [UIApplication.sharedApplication openURL:a.request.URL options:@{} completionHandler:nil]; d(WKNavigationActionPolicyCancel); return; }
  d([a.request.URL.scheme isEqual:@"about"]?WKNavigationActionPolicyAllow:WKNavigationActionPolicyCancel);
}
@end

@implementation AUBMail { NSDictionary *_account; NSArray *_list; UITextField *_user,*_pass,*_host; NSInteger _kind; NSString *_verifier,*_state; BOOL _busy; NSString *_error; }
- (void)viewDidLoad {
  [super viewDidLoad];
  _account=[AUBMailClient account]; _kind=-1;
  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(google:) name:@"AUBOAuth" object:nil];
  self.refreshControl=[UIRefreshControl new]; [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];
  [self setup];
  if(_account) [self load];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)setup {
  self.title=_account?@"Réception":@"Connexion";
  self.tableView.backgroundColor=UIColor.whiteColor;
  UIBarButtonItem *close=[[UIBarButtonItem alloc]initWithTitle:@"Fermer" style:UIBarButtonItemStylePlain target:self action:@selector(close)];
  self.navigationItem.leftBarButtonItem=close; self.navigationItem.rightBarButtonItem=nil; self.tableView.tableHeaderView=nil;
  if(_account) self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"Déconnexion" style:UIBarButtonItemStylePlain target:self action:@selector(logout)];
  else {
    self.refreshControl=nil;
    if(!_user){
      _user=[self field:@"Adresse e-mail"]; _user.keyboardType=UIKeyboardTypeEmailAddress;
      _pass=[self field:@"Mot de passe d’application"]; _pass.secureTextEntry=YES;
      _host=[self field:@"Serveur IMAP (ex. imap.exemple.fr)"]; _host.keyboardType=UIKeyboardTypeURL;
    }
    if(_kind<0){
      UIBarButtonItem *other=[[UIBarButtonItem alloc]initWithTitle:@"Autre adresse" style:UIBarButtonItemStylePlain target:self action:@selector(other)];
      other.tintColor=AUB_MAIN; self.navigationItem.rightBarButtonItem=other; [self chooser];
    } else self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc]initWithTitle:@"Retour" style:UIBarButtonItemStylePlain target:self action:@selector(back)];
  }
  [self.tableView reloadData];
}
- (void)chooser {
  CGFloat w=self.view.bounds.size.width, bw=220;
  UIView *v=[[UIView alloc]initWithFrame:CGRectMake(0,0,w,260)];
  CGFloat y=60;
  for(int i=0;i<2;i++){
    UIImage *img=[UIImage imageNamed:i?@"SignYahoo":@"SignGoogle"];
    CGFloat h=round(bw*82/474);
    UIButton *b=[[UIButton alloc]initWithFrame:CGRectMake((w-bw)/2,y,bw,h)];
    [b setBackgroundImage:img forState:UIControlStateNormal]; b.accessibilityLabel=i?@"Se connecter avec Yahoo":@"Se connecter avec Google";
    [b addTarget:self action:i?@selector(tapYahoo):@selector(tapGoogle) forControlEvents:UIControlEventTouchUpInside]; [v addSubview:b];
    y+=h+12;
  }
  UILabel *e=AUBLabel(v,CGRectMake(24,y+8,w-48,80),_error,[UIFont systemFontOfSize:13],UIColor.grayColor); e.numberOfLines=4; e.textAlignment=NSTextAlignmentCenter;
  self.tableView.tableHeaderView=v;
}
- (void)other { if(!_busy) [self choose:3]; }
- (void)choose:(NSInteger)k { _kind=k; _error=nil; [self setup]; }
- (void)back { if(!_busy) [self choose:-1]; }
- (void)tapGoogle {
  if(_busy) return;
  if(![AUBMailClient googleClientID]){ [self choose:0]; return; }
  _verifier=[NSString stringWithFormat:@"%@%@",NSUUID.UUID.UUIDString,NSUUID.UUID.UUIDString]; _state=NSUUID.UUID.UUIDString;
  [UIApplication.sharedApplication openURL:[AUBMailClient googleLogin:_verifier state:_state] options:@{} completionHandler:nil];
}
- (void)tapYahoo { if(!_busy) [self choose:2]; }
// retour de Safari
- (void)google:(NSNotification*)n {
  NSMutableDictionary *q=[NSMutableDictionary new];
  for(NSURLQueryItem *i in [NSURLComponents componentsWithURL:n.object resolvingAgainstBaseURL:NO].queryItems) q[i.name]=i.value?:@"";
  if(!_state || ![q[@"state"] isEqual:_state]) return;
  _state=nil;
  if(!q[@"code"]){ _error=@"Connexion annulée."; [self setup]; return; }
  _busy=YES; self.title=@"Connexion…";
  [AUBMailClient googleAccount:q[@"code"] verifier:_verifier done:^(NSDictionary *a,NSString *error){
    if(a){ [self enter:a]; return; }
    self->_busy=NO; self->_error=error; [self setup];
  }];
}
// vérifie la boîte puis garde le compte
- (void)enter:(NSDictionary*)a {
  _busy=YES; _error=nil; self.title=@"Connexion…";
  [AUBMailClient inbox:a done:^(NSArray *m,NSString *error){
    self->_busy=NO;
    if(!error && ![AUBMailClient save:a]) error=@"Impossible d’enregistrer dans le trousseau.";
    if(error){ self->_error=error; [self setup]; return; }
    self->_account=a; self->_list=m; [self setup];
    self.refreshControl=[UIRefreshControl new]; [self.refreshControl addTarget:self action:@selector(load) forControlEvents:UIControlEventValueChanged];
  }];
}
- (UITextField*)field:(NSString*)hint {
  UITextField *f=[[UITextField alloc]initWithFrame:CGRectMake(16,0,self.view.bounds.size.width-32,44)];
  f.placeholder=hint; f.autocapitalizationType=UITextAutocapitalizationTypeNone; f.autocorrectionType=UITextAutocorrectionTypeNo; return f;
}
- (void)load {
  if(_busy) return; _busy=YES; _error=nil; if(!_list) self.title=@"Chargement…";
  NSDictionary *a=_account;
  [AUBMailClient inbox:a done:^(NSArray *m,NSString *error){
    if(a!=self->_account) return;
    self->_busy=NO; self->_error=error; if(m) self->_list=m; self.title=@"Réception";
    [self.refreshControl endRefreshing]; [self.tableView reloadData];
  }];
}
- (void)login {
  if(_busy) return; [self.view endEditing:YES];
  NSString *host=_kind<3?(_kind?@"imap.mail.yahoo.com":@"imap.gmail.com"):[_host.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
  NSString *user=[_user.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet], *pass=_pass.text;
  if(_kind<3) pass=[pass stringByReplacingOccurrencesOfString:@" " withString:@""]; // Google l'affiche avec des espaces
  if(!host.length || !user.length || !pass.length) return;
  [self enter:@{@"host":host,@"user":user,@"pass":pass}];
}
- (void)logout { [AUBMailClient forget]; _account=nil; _list=nil; _busy=NO; _error=nil; _kind=-1; [self setup]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView*)t { return _account?1:_kind<0?0:2; }
- (NSInteger)tableView:(UITableView*)t numberOfRowsInSection:(NSInteger)s {
  if(_account) return _list.count;
  if(s) return _kind==0?2:1;
  return _kind==3?3:2;
}
- (CGFloat)tableView:(UITableView*)t heightForRowAtIndexPath:(NSIndexPath*)i { return _account?64:44; }
- (NSString*)tableView:(UITableView*)t titleForFooterInSection:(NSInteger)s {
  if(_account) return _error?:(_list && !_list.count?@"Aucun message.":nil);
  if(s==0) return _error;
  return @"Il faut ici un « mot de passe d’application », pas ton mot de passe habituel. Chez Google, active d’abord la validation en deux étapes. Aube lit tes messages sans les modifier.";
}
- (UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)i {
  if(_account){
    UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    NSDictionary *m=_list[i.row]; CGFloat w=t.bounds.size.width; BOOL new_=[m[@"unread"] boolValue];
    if(new_){ UIView *d=[[UIView alloc]initWithFrame:CGRectMake(9,18,8,8)]; d.backgroundColor=AUB_MAIN; d.layer.cornerRadius=4; [c.contentView addSubview:d]; }
    AUBLabel(c.contentView,CGRectMake(24,11,w-120,22),m[@"from"],[UIFont systemFontOfSize:16 weight:new_?UIFontWeightSemibold:UIFontWeightRegular],UIColor.darkTextColor);
    NSDate *d=m[@"date"]; BOOL today=[NSCalendar.currentCalendar isDateInToday:d];
    if(![d isEqual:NSDate.distantPast]) AUBLabel(c.contentView,CGRectMake(w-92,11,80,22),[NSDateFormatter localizedStringFromDate:d dateStyle:today?NSDateFormatterNoStyle:NSDateFormatterShortStyle timeStyle:today?NSDateFormatterShortStyle:NSDateFormatterNoStyle],[UIFont systemFontOfSize:12],AUB_GREY).textAlignment=NSTextAlignmentRight;
    AUBLabel(c.contentView,CGRectMake(24,34,w-36,20),m[@"subject"],[UIFont systemFontOfSize:14 weight:UIFontWeightLight],UIColor.darkGrayColor);
    return c;
  }
  UITableViewCell *c=[[UITableViewCell alloc]initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
  if(i.section){ c.textLabel.text=i.row?@"Créer mon mot de passe (Google)":@"Se connecter"; c.textLabel.textColor=AUB_MAIN; c.textLabel.textAlignment=NSTextAlignmentCenter; return c; }
  c.selectionStyle=UITableViewCellSelectionStyleNone;
  NSArray *v=_kind==3?@[_user,_pass,_host]:@[_user,_pass]; [c.contentView addSubview:v[i.row]]; return c;
}
- (void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)i {
  [t deselectRowAtIndexPath:i animated:YES];
  if(_account){ AUBReader *r=[AUBReader new]; r.message=_list[i.row]; r.account=_account; [self.navigationController pushViewController:r animated:YES]; return; }
  if(i.section && !i.row) [self login];
  if(i.section && i.row) [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://myaccount.google.com/apppasswords"] options:@{} completionHandler:nil];
}
@end
