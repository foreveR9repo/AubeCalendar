import sys, os, json, plistlib
from PIL import Image
icon, logo = (Image.open(p).convert('RGB') for p in sys.argv[1:3])
R='Resources'; X='Assets.xcassets/AppIcon.appiconset'; os.makedirs(X,exist_ok=True)
imgs=[]
for pt,scales in ((20,(2,3)),(29,(2,3)),(40,(2,3)),(60,(2,3))):
    for s in scales:
        n=f'AppIcon{pt}x{pt}@{s}x.png'; im=icon.resize((pt*s,pt*s),Image.LANCZOS); im.save(f'{R}/{n}'); im.save(f'{X}/{n}')
        imgs.append(dict(idiom='iphone',size=f'{pt}x{pt}',scale=f'{s}x',filename=n))
icon.save(X+'/1024.png'); imgs.append(dict(idiom='ios-marketing',size='1024x1024',scale='1x',filename='1024.png'))
json.dump(dict(images=imgs,info=dict(version=1,author='xcode')),open(X+'/Contents.json','w'))
launch=[]
for w,h,s in ((320,568,2),(375,667,2),(414,736,3),(375,812,3),(414,896,2),(414,896,3)):
    n=f'Launch-{h}'; Image.new('RGB',(w*s,h*s),(243,243,243)).save(f'{R}/{n}@{s}x.png')
    d=dict(UILaunchImageName=n,UILaunchImageSize=f'{{{w}, {h}}}',UILaunchImageMinimumOSVersion='12.0',UILaunchImageOrientation='Portrait')
    if d not in launch: launch.append(d)
primary=dict(CFBundlePrimaryIcon=dict(CFBundleIconName='AppIcon',CFBundleIconFiles=['AppIcon20x20','AppIcon29x29','AppIcon40x40','AppIcon60x60']))
plistlib.dump(dict(CFBundleDisplayName='Aube Calendrier',CFBundleName='Aube Calendrier',CFBundleExecutable='AubeCalendrier',
 CFBundleIdentifier='fr.perso.aubecalendrier',CFBundlePackageType='APPL',CFBundleShortVersionString='2.9',CFBundleVersion='10',
 MinimumOSVersion='12.0',LSRequiresIPhoneOS=True,UIDeviceFamily=[1],UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],
 UIUserInterfaceStyle='Light',UILaunchScreen={},UILaunchImages=launch,CFBundleIconName='AppIcon',CFBundleIcons=primary,
 NSContactsUsageDescription='Aube affiche la photo des personnes liées à tes événements.',
 NSLocationWhenInUseUsageDescription='Aube utilise ta position pour afficher la météo (envoyée arrondie à Open-Meteo).',
 NSCalendarsUsageDescription='Aube affiche et modifie tes événements.'),open(R+'/Info.plist','wb'))
