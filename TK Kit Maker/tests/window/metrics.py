import os
from fontTools.ttLib import TTFont
D=os.path.join(os.environ['APPDATA'],'REAPER/Scripts/TK Scripts/TK Kit Maker/fonts')
o=['return {']
for f in os.listdir(D):
    if not f.endswith('.ttf'): continue
    t=TTFont(os.path.join(D,f)); h=t['hhea']; u=t['head'].unitsPerEm; c=t.getBestCmap(); m=t['hmtx']
    o.append('["%s"]={asc=%f,lh=%f,adv={%s}},'%(f,h.ascent/u,(h.ascent-h.descent)/u,','.join('[%d]=%f'%(k,m[c[k]][0]/u) for k in range(32,256) if k in c)))
o.append('}'); open('metrics.lua','w').write('\n'.join(o))
