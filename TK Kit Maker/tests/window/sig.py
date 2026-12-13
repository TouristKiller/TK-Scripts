import re,os
src=open(os.path.join(os.environ['APPDATA'],'REAPER/Scripts/ReaTeam Extensions/API/imgui.py'),encoding='utf-8').read()
out=['return {']
for m in re.finditer(r'^def (\w+)\(([^)]*)\):\n(.*?)(?=^def |\Z)',src,re.M|re.S):
    name,args,body=m.groups()
    a=[x.strip() for x in args.split(',') if x.strip()]
    req=sum('=' not in x for x in a)
    am=re.search(r'args = \((.*)\)\n',body)
    kinds=[]
    for x in a:
        n=x.split('=')[0].strip()
        mm=am and re.search(r'(c_int|c_double|c_bool|rpr_packsc|rpr_packs|c_void_p)\(%s\b'%re.escape(n),am.group(1))
        kinds.append({'c_int':'i','c_double':'d','c_bool':'b','rpr_packsc':'s','rpr_packs':'s','c_void_p':'p'}[mm.group(1)] if mm else '?')
    out.append('  ["%s"]={req=%d,max=%d,k="%s"},'%(name,req,len(a),''.join(kinds)))
out.append('}')
open('sig.lua','w').write('\n'.join(out))
