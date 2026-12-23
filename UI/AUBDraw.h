#import "AUBTheme.h"
// Logo et icônes dessinés en code : fond transparent, nets à toutes les tailles
UIImage *AUBLogo(CGFloat width);
// barre blanche en deux moitiés droites, comme sur la maquette d'accueil
void AUBBottomBar(UIView *v,NSString *left,NSString *right,UIButton **l,UIButton **r);
UIImage *AUBIcon(NSString *name,CGFloat size,UIColor *color);
UIImage *AUBBadge(NSString *name,CGFloat size,UIColor *fill);
