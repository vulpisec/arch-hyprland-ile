#!/usr/bin/env python3
"""Planches de sprites pixel art des deux personnages du bureau (dessinées ici, à partir de rien)."""
import os, sys
from PIL import Image, ImageDraw
D=os.path.join(sys.argv[1] if len(sys.argv)>1 else ".","")   # dossier où écrire
h=lambda c,a=255:tuple(int(c[i:i+2],16) for i in(0,2,4))+(a,)
# Hermes, le petit coursier : une casquette à hélice, une sacoche et du courrier. 5 humeurs (lignes) x 4 temps (colonnes), cases de 40x32
def coursier(humeur,f):
    im=Image.new("RGBA",(40,32)); d=ImageDraw.Draw(im); R=lambda x0,y0,x1,y1,c: d.rectangle((x0,y0,x1,y1),fill=h(c))
    eteint=humeur in("perdu","dort")
    corps,ombre,clair=("8b9aa6","64727e","a9b6c0") if eteint else ("4fc3a1","2f8f7a","8fe3c9")
    toque,bord=("b0785e","7d5140") if humeur=="perdu" else ("9a9384","6e695f") if eteint else ("f2b04a","c27a2c")
    cuir,cuir2,papier,pli,noir=("7a5a4a","5c4337","dfe5ea","9fb0bd","15202a")
    y=[0,0,1,1][f] if humeur=="dort" else [0,1,0,1][f] if humeur=="fini" else 0
    # jambes qui pendent et se balancent
    for x,s in ((15,(0,1,1,0)),(21,(1,0,0,1))):
        b=0 if eteint else s[f]; R(x,24+y,x+2,25+y,ombre); R(x+b,26+y,x+2+b,27+y,cuir2)
    # corps en haricot
    R(13,10+y,26,23+y,corps); R(12,12+y,27,21+y,corps); R(14,24+y,25,24+y,ombre); R(12,19+y,13,21+y,ombre); R(13,22+y,26,23+y,ombre); R(16,17+y,22,21+y,clair)
    # casquette, visière vers l'avant, et son hélice
    R(16,5+y,23,5+y,toque); R(14,6+y,25,7+y,toque); R(13,8+y,26,9+y,toque); R(13,9+y,30,9+y,bord); R(19,3+y,20,4+y,bord)
    l=(10,6,2,6)[f] if not eteint else (9,9,8,8)[f]
    if humeur=="perdu": R(11,3+y,18,3+y,pli); R(21,2+y,26,2+y,pli)
    else: R(19-l,2+y,20+l,2+y,papier); R(19-l//2,2+y,20+l//2,2+y,pli)
    # visage
    yeux=noir
    if humeur=="va": [R(x,12+y,x+1,14+y,yeux) for x in (18,23)]; R(21,16+y,22,16+y,yeux)
    if humeur=="fini": [(R(x-1,14+y,x-1,14+y,yeux),R(x,13+y,x+1,13+y,yeux),R(x+2,14+y,x+2,14+y,yeux)) for x in (17,23)]; R(20,16+y,22,17+y,yeux)
    if humeur=="lit": [R(x,14+y,x+1,15+y,yeux) for x in (17+(f>1),22+(f>1))]
    if humeur=="perdu": [[R(x+i,12+i+y,x+i,12+i+y,yeux),R(x+2-i,12+i+y,x+2-i,12+i+y,yeux)] for x in (16,22) for i in range(3)]; R(19,17+y,22,17+y,yeux)
    if humeur=="dort": [R(x,14+y,x+2,14+y,yeux) for x in (16,22)]
    if not eteint and humeur!="lit": R(15,15+y,16,15+y,"f08f7a"); R(26,15+y,26,15+y,"f08f7a")
    # bandoulière et sacoche, dans le dos
    for i in range(6): R(13+i,16+i+y,14+i,16+i+y,cuir)
    R(7,16+y,12,23+y,cuir); R(7,16+y,12,18+y,cuir2); R(9,18+y,10,19+y,toque)
    def lettre(x,Y): R(x,Y,x+7,Y+5,papier); [R(x+i,Y+min(i,7-i),x+i,Y+min(i,7-i),pli) for i in range(8)]; R(x+3,Y+3,x+4,Y+4,"e2694f")
    # bras, et la lettre selon l'humeur
    if humeur=="va": o=(0,1,1,0)[f]; R(26,17+y,29,18+y,ombre); lettre(29,14+o)
    elif humeur=="fini": R(27,11+y,28,17+y,ombre); R(28,9+y,29,11+y,ombre); lettre(29,4+y); R(11,13+y,12,16+y,ombre)
    elif humeur=="lit": lettre(17,18+y); R(25,20+y,27,21+y,ombre); R(15,20+y,16,21+y,ombre)
    else: R(27,17+y,28,21+y,ombre)
    if humeur=="perdu": lettre(29,26)
    # contour sombre, pour rester lisible sur tous les fonds
    px=im.load(); plein={(x,Y) for x in range(40) for Y in range(32) if px[x,Y][3]}
    for x in range(40):
        for Y in range(32):
            if (x,Y) not in plein and any((x+i,Y+j) in plein for i,j in ((1,0),(-1,0),(0,1),(0,-1))): px[x,Y]=h(noir)
    return im
S=Image.new("RGBA",(160,160))
for r,n in enumerate(("va","fini","lit","perdu","dort")):
    for f in range(4): S.paste(coursier(n,f),(f*40,r*32))
S.save(D+"hermes.png")
coursier("va",0).resize((160,128),Image.NEAREST).save(D+"hermes-verrou.png")
# Claude : 10 cases de 22x20
O,OS,N,G,GC,B=h("d97757"),h("b45a3e"),h("2a1712"),h("5b5f70"),h("8d93a8"),h("ffffff")
T=Image.new("RGBA",(220,20))
def perso(i,yeux,bg=0,bd=0,pc=False,haut=0,tasse=False):
    im=Image.new("RGBA",(22,20)); d=ImageDraw.Draw(im); y=4+haut
    if haut==3: d.rectangle((5,y,16,y+9),fill=O); d.rectangle((5,y+9,16,y+9),fill=OS); [d.rectangle((x,y+10,x+1,18),fill=OS) for x in (5,8,12,15)]
    else: d.rectangle((5,y,16,y+9),fill=O); d.rectangle((5,y+9,16,y+9),fill=OS); [d.rectangle((x,y+10,x,18),fill=OS) for x in (6,8,13,15)]
    for x0,b in ((3,bg),(17,bd)): d.rectangle((x0,y+4-b,x0+1,y+5-b),fill=O)
    if yeux=="o": [d.rectangle((x,y+2,x,y+4),fill=N) for x in (8,13)]
    if yeux=="-": [d.rectangle((x-1,y+4,x,y+4),fill=N) for x in (8,14)]
    if yeux=="v": [d.point(p,fill=N) for x in (8,13) for p in ((x-1,y+4),(x,y+3),(x+1,y+4))]
    if yeux=="b": [d.rectangle((x,y+4,x,y+5),fill=N) for x in (8,13)]
    if pc: d.rectangle((6,11,15,17),fill=G); d.rectangle((6,11,15,11),fill=GC); d.rectangle((10,14,11,14),fill=B); d.rectangle((4,18,17,18),fill=GC)
    T.paste(im,(i*22,0))
perso(0,"o"); perso(1,"-")                      # debout, cligne
perso(2,"b",pc=True,bg=-3,bd=-1); perso(3,"b",pc=True,bg=-1,bd=-3)   # tape
perso(4,"-",haut=3); perso(5,"v",bg=3,bd=3)     # dort, content
perso(6,"o",bd=3); perso(7,"o",bd=5)            # fait signe
for i,leve in ((8,(6,13)),(9,(8,15))):               # marche vers la droite
    perso(i,"",bg=(i==8),bd=(i==9)); d=ImageDraw.Draw(T); [d.rectangle((i*22+x,6,i*22+x,8),fill=N) for x in (10,15)]
    [T.putpixel((i*22+x,y),(0,0,0,0)) for x in leve for y in (17,18)]
T.save(D+"claude.png")
