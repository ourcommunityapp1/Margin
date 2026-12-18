from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
from io import BytesIO
import copy, plistlib, hashlib, json, sys
dest=Path('.')
base='Katekize-build-10'
archive=Path('Katekize-unsigned.zip')
payload=archive.read_bytes()
with ZipFile(BytesIO(payload)) as src:
 assert src.testzip() is None
 props=plistlib.loads(src.read('Runner.xcarchive/Info.plist'))['ApplicationProperties']
 print(props)
 app='Runner.xcarchive/Products/Applications/Runner.app/'
 for info in [props,plistlib.loads(src.read(app+'Info.plist'))]:
  assert info['CFBundleIdentifier']=='com.katekize.app'
  assert info['CFBundleShortVersionString']=='1.2.0'
  assert info['CFBundleVersion']=='10'
 assert 'arm64' in props['Architectures']
 assert src.getinfo(app+'Runner').external_attr>>16 & 0o111
 basepath=app+'Frameworks/App.framework/flutter_assets/'
 assets=Path('mobile')
 assert len(src.read(basepath+'shaders/today_glass.frag')) > 0
 manifest=json.loads((assets/'assets/paintings/manifest.json').read_text())
 assert len(manifest['paintings'])==35
 for path in ['assets/paintings/manifest.json','assets/content/content.json','assets/images/today-clouds.png']+[x['asset'] for x in manifest['paintings']]:
  assert src.read(basepath+path)==(assets/path).read_bytes(),path
 print('Verified bundled manifest, 35 original WebPs and Scripture source')
 settings=Path('mobile/ios/ExportOptions-upload.plist')
 assert plistlib.loads(settings.read_bytes())['destination']=='upload'
 file=dest/(base+'.zip')
 with ZipFile(file,'w',compression=ZIP_DEFLATED,compresslevel=5) as out:
  for original in src.infolist():
   name=original.filename
   assert not name.startswith('/') and '..' not in name.split('/')
   item=copy.copy(original)
   item.filename=base+'/'+name
   out.writestr(item,src.read(original),compress_type=ZIP_DEFLATED)
  out.write(settings,base+'/'+settings.name)
 with ZipFile(file) as x:
  assert x.testzip() is None
  assert x.getinfo(base+'/'+app+'Runner').external_attr>>16 & 0o111
 print('Complete',file.stat().st_size,hashlib.sha256(file.read_bytes()).hexdigest())
