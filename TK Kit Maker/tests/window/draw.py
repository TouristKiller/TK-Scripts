import sys,json,os,math
from PIL import Image,ImageDraw,ImageFont
from fontTools.ttLib import TTFont
D=os.path.join(os.environ['APPDATA'],'REAPER/Scripts/TK Scripts/TK Kit Maker/fonts')
SS=2; F={}; A={}
def font(n,s):
    if (n,s) not in F:
        if n not in A:
            t=TTFont(os.path.join(D,n)); A[n]=t['hhea'].ascent/t['head'].unitsPerEm
        F[n,s]=ImageFont.truetype(os.path.join(D,n),round(s*SS))
    return F[n,s],A[n]
def col(c): c=int(c)&0xFFFFFFFF; return (c>>24&255,c>>16&255,c>>8&255,c&255)
def one(d,c,ox,oy):
    S=lambda v:v*SS; X=lambda v:(v-ox)*SS; Y=lambda v:(v-oy)*SS; t=c['t']
    if t in('rectf','rect'):
        b=[X(c['x1']),Y(c['y1']),X(c['x2'])-1,Y(c['y2'])-1]
        if b[2]<b[0] or b[3]<b[1]: return
        r=min(S(c.get('r',0)),(b[2]-b[0])/2,(b[3]-b[1])/2)
        if t=='rectf':
            fl=c.get('fl',0); cor=(True,)*4 if fl==0 else ((True,True,False,False) if fl==1 else (False,False,True,True))
            if col(c['c'])[3]: d.rounded_rectangle(b,radius=r,fill=col(c['c']),corners=cor)
        else: d.rounded_rectangle(b,radius=r,outline=col(c['c']),width=max(1,round(S(c['th']))))
    elif t=='line': d.line([X(c['x1']),Y(c['y1']),X(c['x2']),Y(c['y2'])],fill=col(c['c']),width=max(1,round(S(c['th']))))
    elif t in('circlef','circle'):
        x,y,r=X(c['x']),Y(c['y']),S(c['r']); b=[x-r,y-r,x+r,y+r]
        if t=='circlef': d.ellipse(b,fill=col(c['c']))
        else: d.ellipse(b,outline=col(c['c']),width=max(1,round(S(c['th']))))
    elif t=='tri': d.polygon([X(c['x1']),Y(c['y1']),X(c['x2']),Y(c['y2']),X(c['x3']),Y(c['y3'])],fill=col(c['c']))
    elif t=='arc':
        x,y,r=X(c['x']),Y(c['y']),S(c['r']+c['th']/2); d.arc([x-r,y-r,x+r,y+r],math.degrees(c['a1']),math.degrees(c['a2']),fill=col(c['c']),width=max(1,round(S(c['th']))))
    elif t=='text':
        f,a=font(c['font'],c['size']); d.text((X(c['x']),Y(c['y']+a*c['size'])),c['s'],font=f,fill=col(c['c']),anchor='ls')
def bb(c):
    t=c['t']
    if t=='text': f,a=font(c['font'],c['size']); return c['x'],c['y'],c['x']+f.getlength(c['s'])/SS+1,c['y']+c['size']*1.25
    if 'r' in c and 'x' in c: r=c['r']+2; return c['x']-r,c['y']-r,c['x']+r,c['y']+r
    xs=[c[k] for k in('x1','x2','x3') if k in c]; ys=[c[k] for k in('y1','y2','y3') if k in c]; return min(xs)-1,min(ys)-1,max(xs)+1,max(ys)+1
def draw(log,png,W,H,crop=None):
    img=Image.new('RGB',((W+40)*SS,(H+40)*SS),(64,66,70)); d=ImageDraw.Draw(img,'RGBA')
    for l in open(log,encoding='utf-8'):
        c=json.loads(l); k=c['k']; b=bb(c)
        if b[2]<=k[0] or b[0]>=k[2] or b[3]<=k[1] or b[1]>=k[3]: continue
        if b[0]>=k[0]-2 and b[1]>=k[1]-2 and b[2]<=k[2]+2 and b[3]<=k[3]+2: one(d,c,0,0)
        else:
            x1,y1=max(0,int(max(k[0],b[0]))),max(0,int(max(k[1],b[1]))); x2,y2=min(W+40,math.ceil(min(k[2],b[2]))),min(H+40,math.ceil(min(k[3],b[3])))
            if x2<=x1 or y2<=y1: continue
            s=img.crop((x1*SS,y1*SS,x2*SS,y2*SS)); one(ImageDraw.Draw(s,'RGBA'),c,x1,y1); img.paste(s,(x1*SS,y1*SS))
    if crop: img=img.crop(tuple(v*SS for v in crop))
    else: img=img.resize((W+40,H+40),Image.LANCZOS)
    img.save(png)
a=sys.argv; draw(a[1],a[2],int(a[3]),int(a[4]),tuple(map(int,a[5].split(','))) if len(a)>5 else None)
