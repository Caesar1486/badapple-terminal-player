# 片名卡：真字体渲染 + 扫描线质感，接在彩虹猫之后、终端之前。无 AI 图、无假界面。
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import numpy as np, os
W,H=1920,1080
BOLD='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
CJK='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
REG='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'

def base():
    g=np.zeros((H,W,3),np.uint8)
    yy=np.arange(H)[:,None]
    v=(8+14*(1-yy/H)).astype(np.uint8)
    g[...,0]=v; g[...,1]=v; g[...,2]=np.clip(v+4,0,255)
    img=Image.fromarray(g)
    # 扫描线
    d=ImageDraw.Draw(img)
    for y in range(0,H,4):
        d.line([(0,y),(W,y)],fill=(14,14,18))
    return img

def draw(i,N):
    t=i/(N-1)
    img=base()
    a=min(1.0,i/12.0)
    rise=int(46*(1-min(1,i/18.0)))
    z=1.0+0.022*t
    fs=int(150*z)
    f=ImageFont.truetype(BOLD,fs)
    txt='BAD APPLE!!'
    gap=int(24*z)
    tw=sum(f.getlength(c) for c in txt)+gap*(len(txt)-1)
    x0=(W-tw)/2; y0=H*0.36-64+rise
    # 光晕层
    g=Image.new('RGB',(W,H),(0,0,0)); dg=ImageDraw.Draw(g)
    xx=x0
    for ch in txt:
        dg.text((xx,y0),ch,font=f,fill=(90,110,150)); xx+=f.getlength(ch)+gap
    g=g.filter(ImageFilter.GaussianBlur(26))
    img=Image.blend(img,Image.blend(img,g,0.45),a*0.9)
    d=ImageDraw.Draw(img)
    col=tuple(int(c*a) for c in (240,240,244))
    xx=x0
    for ch in txt:
        d.text((xx,y0),ch,font=f,fill=col); xx+=f.getlength(ch)+gap
    # 分隔线 + 副标题
    yl=y0+fs+34
    lw=int(230*a)
    d.line([(W/2-lw,yl),(W/2+lw,yl)],fill=tuple(int(c*a*0.6) for c in (118,124,145)),width=2)
    fs2=ImageFont.truetype(CJK,58)
    s='一条命令   在终端里跑完'
    d.text(((W-d.textlength(s,font=fs2))/2, yl+30), s, font=fs2,
           fill=tuple(int(c*a*0.74) for c in (172,176,192)))
    # 钩子句
    fh=ImageFont.truetype(CJK,40)
    h='2977 帧，一张图都没用'
    d.text(((W-d.textlength(h,font=fh))/2, yl+118),h,font=fh,
           fill=tuple(int(c*a*0.55) for c in (196,176,142)))
    # 角标：真实数据
    f3=ImageFont.truetype(REG,30)
    d.text((90,H-92),'2977 帧 / 30 fps',font=f3,fill=tuple(int(c*a*0.5) for c in (150,154,170)))
    s2='终端 · C++17'
    d.text((W-90-d.textlength(s2,font=f3),H-92),s2,font=f3,
           fill=tuple(int(c*a*0.5) for c in (150,154,170)))
    f4=ImageFont.truetype(REG,38)
    n='忧 渊'
    d.text(((W-d.textlength(n,font=f4))/2,H-150),n,font=f4,
           fill=tuple(int(c*a*0.62) for c in (152,156,172)))
    return img

out='build/cut/title_frames'; os.makedirs(out,exist_ok=True)
N=90
for i in range(N):
    draw(i,N).save(f'{out}/t{i:04d}.png')
print('frames',N)
