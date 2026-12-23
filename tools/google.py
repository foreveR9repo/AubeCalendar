import sys, plistlib
if len(sys.argv)!=2 or not sys.argv[1].endswith('.apps.googleusercontent.com'):
    sys.exit('usage : python3 tools/google.py XXXX.apps.googleusercontent.com')
p='Resources/Info.plist'
d=plistlib.load(open(p,'rb'))
d['CFBundleURLTypes']=[{'CFBundleURLSchemes':['com.googleusercontent.apps.'+sys.argv[1][:-len('.apps.googleusercontent.com')]]}]
plistlib.dump(d,open(p,'wb'))
print('Info.plist mis à jour')
