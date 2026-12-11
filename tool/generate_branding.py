from pathlib import Path
import json
from PIL import Image, ImageDraw
root=Path(__file__).resolve().parents[1]
def icon(size):
    scale=4
    im=Image.new('RGB',(size*scale,size*scale),'#087f5b')
    d=ImageDraw.Draw(im)
    def rect(box,color):d.rounded_rectangle(tuple(int(x*size*scale) for x in box),radius=int(size*scale*.035),fill=color)
    rect((.22,.52,.36,.78),'#a7f3d0');rect((.43,.38,.57,.78),'#ffffff');rect((.64,.24,.78,.78),'#ffffff')
    d.line([(int(x*size*scale),int(y*size*scale)) for x,y in [(.24,.37),(.45,.21),(.57,.21)]],fill='#a7f3d0',width=max(2,int(size*scale*.035)))
    return im.resize((size,size),Image.Resampling.LANCZOS)
icon(1024).save(root/'assets/branding/app-icon.png')
for density,size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    icon(size).save(root/f'android/app/src/main/res/mipmap-{density}/ic_launcher.png')
folder=root/'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for item in json.loads((folder/'Contents.json').read_text())['images']:
    if 'filename' in item:
        size=int(float(item['size'].split('x')[0])*float(item['scale'].replace('x','')))
        icon(size).save(folder/item['filename'])
launch=root/'ios/Runner/Assets.xcassets/LaunchImage.imageset'
for scale in [1,2,3]:
    icon(100*scale).save(launch/('LaunchImage'+('' if scale==1 else f'@{scale}x')+'.png'))
(root/'assets/branding/mark.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 100 100"><rect width="100" height="100" rx="22" fill="#087f5b"/><rect x="22" y="52" width="14" height="26" rx="3.5" fill="#a7f3d0"/><rect x="43" y="38" width="14" height="40" rx="3.5" fill="white"/><rect x="64" y="24" width="14" height="54" rx="3.5" fill="white"/><path d="M24 37L45 21H57" fill="none" stroke="#a7f3d0" stroke-width="3.5"/></svg>')
