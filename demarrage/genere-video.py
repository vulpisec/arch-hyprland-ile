"""Thème de démarrage à partir d'une vidéo : images et textes d'arrêt. Lancé par mettre-video.sh. genere-video.py <dossier d'images i*.png>"""
import sys,os,glob,shutil
from multiprocessing import Pool
from PIL import Image,ImageDraw,ImageFont,ImageFilter
ICI=os.path.dirname(os.path.abspath(__file__)); T=ICI+"/plymouth/demarrage"; SU=ICI+"/plymouth/demarrage-suite"
def une(a):
    n,f=a; i=Image.open(f).convert("RGB"); i.save(f"{SU}/f{n}.bmp")   # BMP : lu en 3 ms au lieu de 12 pour un PNG
    if n==0: i.save(T+"/f0.png")
def texte(s,n):
    F=ImageFont.truetype(os.popen("fc-match -f '%{file}' 'Roboto:medium'").read(),30); w=int(F.getlength(s))+40; o=Image.new("RGBA",(w,64)); d=ImageDraw.Draw(o); d.text((20,14),s,font=F,fill=(20,14,8,190)); o=o.filter(ImageFilter.GaussianBlur(5)); ImageDraw.Draw(o).text((20,12),s,font=F,fill=(255,246,226,255)); o.save(f"{T}/{n}.png")
if __name__=="__main__":
    for d in (T,SU): shutil.rmtree(d,ignore_errors=True); os.makedirs(d)
    L=sorted(glob.glob(sys.argv[1]+"/i*.png"))
    with Pool(6) as p: p.map(une,list(enumerate(L)),4)
    texte("À bientôt !","bientot"); texte("Je reviens !","reviens")
    open(T+"/demarrage.plymouth","w").write("[Plymouth Theme]\nName=Demarrage\nDescription=Vidéo de démarrage\nModuleName=script\n\n[script]\nImageDir=/usr/share/plymouth/themes/demarrage\nScriptFile=/usr/share/plymouth/themes/demarrage/demarrage.script\n")
    open(T+"/demarrage.script","w").write(open(ICI+"/video.script").read().replace("@N@",str(len(L))))
    # à l'arrêt, seule la dernière image sert : elle doit être dans le dossier principal
    Image.open(L[-1]).convert("RGB").save(T+"/fin.png")
    open(T+"/duree","w").write("%.2f\n"%(len(L)/60))
