#!/usr/bin/env python3
"""Temps de jeu : Steam, Dolphin et RetroArch. Sortie : nom<TAB>minutes, trié."""
import os,re,glob,json
H=os.path.expanduser('~'); R={}
def plus(n,m):
    n=re.sub(r'\s*[\(\[].*','',n); m0=re.match(r'(.*), (The|A|An|Le|La|Les) - (.*)',n)
    if m0: n=m0[3]
    if m>=1: R[n]=R.get(n,0)+m
# Steam
for base in (H+'/.local/share/Steam',H+'/.steam/steam',H+'/.var/app/com.valvesoftware.Steam/.local/share/Steam'):
    if not os.path.isdir(base): continue
    noms={}
    for a in glob.glob(base+'/steamapps/appmanifest_*.acf'):
        t=open(a,errors='ignore').read(); n=re.search(r'"name"\s+"([^"]+)"',t); noms[re.search(r'_(\d+)\.acf',a)[1]]=n and n[1]
    for f in glob.glob(base+'/userdata/*/config/localconfig.vdf'):
        for i,b in re.findall(r'"(\d+)"\s*\{([^{}]*"Playtime"[^{}]*)',open(f,errors='ignore').read()):
            if noms.get(i): plus(noms[i],int(re.search(r'"Playtime"\s+"(\d+)"',b)[1]))
    break
# Dolphin (millisecondes)
ini=H+'/.config/dolphin-emu/TimePlayed.ini'
if os.path.exists(ini):
    noms={}
    dirs=re.findall(r'^ISOPath\d+ = (.+)$',open(H+'/.config/dolphin-emu/Dolphin.ini',errors='ignore').read(),re.M) if os.path.exists(H+'/.config/dolphin-emu/Dolphin.ini') else []
    for d in dirs+glob.glob(H+'/Desktop/Jeux/*/Dolphin'):
        for f in glob.glob(glob.escape(d)+'/*'):
            if f.lower().endswith(('.iso','.gcm','.rvz','.wia')):
                with open(f,'rb') as g:
                    t=g.read(0x60); noms[(t[0x58:0x5e] if t[:3] in(b'RVZ',b'WIA') else t[:6]).decode('latin1')]=os.path.splitext(os.path.basename(f))[0]
    for i,v in re.findall(r'^(\w{6}) = (\w+)',open(ini).read(),re.M): plus(noms.get(i,i),int(v,0)/60000)
# RetroArch
for f in glob.glob(H+'/.config/retroarch/**/*.lrtl',recursive=True):
    try: h,m,s=map(int,json.load(open(f))['runtime'].split(':')); plus(os.path.splitext(os.path.basename(f))[0],h*60+m+s/60)
    except Exception: pass
for n,m in sorted(R.items(),key=lambda x:-x[1])[:3]: print(f'{n}\t{int(m)}')
