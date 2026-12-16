"""Planche du grimoire « Mes runes » (16/12/2026) : assets/runes/grimoire_runes.png, à importer une fois sur Roblox.

    python outils/runes/planche_grimoire.py            (depuis la racine du dépôt ; demande Pillow et numpy)

Son identifiant va dans Runes.IMAGE_GRIMOIRE (src/partage/Runes.lua). Contenu :
 - les 20 runes entières (192 × 192, 5 raretés × 4 pouvoirs depuis le coin haut gauche). L'étiquette « +x % » des images
   sources (assets/runes/sources) est effacée : le bas de la rune, qu'elle cachait, est refait par symétrie du haut ;
 - en y = 800 : le signe de chaque pouvoir pris sur la rune Divine (160 × 160, Force, Vente, Chance, Bourse), puis le cadenas (x = 640).
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
TOP={'Force':290,'Vente':293,'Chance':295,'Bourse':299}
X0,X1=88,320
def sans_badge(f, pv, r, c=200):
    a=np.array(Image.open(f).convert('RGBA')).astype(float)
    t=TOP[pv]-9
    b=a.copy()
    for y in range(t,408):
        sy=int(round(2*c-y))
        src=a[sy,X0:X1] if 0<=sy<408 else np.zeros((X1-X0,4))
        k=min(1,(y-t+1)/7)  # raccord doux
        b[y,X0:X1]=src*k+a[y,X0:X1]*(1-k) if y<t+7 else src
        if r==5 and y>330:
            b[y,X0:X1,3]*=max(0,1-(y-330)/22)
    # bords latéraux de la zone remplacée : fondu horizontal sur 6 px
    for x in range(6):
        k=(x+1)/7
        for xx in (X0+x, X1-1-x):
            b[t:,xx]=b[t:,xx]*k+a[t:,xx]*(1-k)
    return Image.fromarray(np.clip(b,0,255).astype('uint8'))
P=["Force","Vente","Chance","Bourse"]; R=["Commune","Rare","Epique","Legendaire","Divine"]
S='assets/runes/sources/Rune_%s_%d_%s.png'
out=Image.new('RGBA',(1024,1024))
for i,pv in enumerate(P):
    for j,r in enumerate(R):
        im=sans_badge(S%(pv,j+1,r),pv,j+1).crop((12,6,396,390)).resize((192,192),Image.LANCZOS)
        out.alpha_composite(im,(j*192,i*192))
# médaillons : le signe de chaque pouvoir, pris sur la rune Divine
def medaillon(pv, cy):
    a=Image.open(S%(pv,5,'Divine')).convert('RGBA')
    big=a.resize((816,816),Image.LANCZOS)
    cx,cy,rad=408,cy*2,205
    c=big.crop((cx-rad,cy-rad,cx+rad,cy+rad))
    m=Image.new('L',(rad*2,rad*2),0); ImageDraw.Draw(m).ellipse((6,6,rad*2-6,rad*2-6),fill=255)
    m=m.filter(ImageFilter.GaussianBlur(3))
    c.putalpha(Image.fromarray((np.array(c)[...,3].astype(float)*np.array(m)/255).astype('uint8')))
    return c.resize((160,160),Image.LANCZOS)
CY={'Force':176,'Vente':186,'Chance':186,'Bourse':192}
for i,pv in enumerate(P):
    out.alpha_composite(medaillon(pv,CY[pv]),(i*160,800))
# cadenas dessiné (4x puis réduit)
k=4; W=160*k; L=Image.new('RGBA',(W,W)); d=ImageDraw.Draw(L)
o=(46,30,20,255)
# anse
d.rounded_rectangle((W*.27,W*.08,W*.73,W*.62),radius=W*.23,outline=o,width=int(W*.15))
d.rounded_rectangle((W*.27+12,W*.08+12,W*.73-12,W*.62-12),radius=W*.2,outline=(196,204,222,255),width=int(W*.15)-24)
d.arc((W*.31,W*.12,W*.69,W*.58),200,300,fill=(250,252,255,255),width=int(W*.03))
# corps
d.rounded_rectangle((W*.14,W*.42,W*.86,W*.92),radius=W*.1,fill=o)
d.rounded_rectangle((W*.14+14,W*.42+14,W*.86-14,W*.92-14),radius=W*.08,fill=(240,170,40,255))
d.rounded_rectangle((W*.14+14,W*.42+14,W*.86-14,W*.6),radius=W*.08,fill=(255,214,90,255))
d.rounded_rectangle((W*.2,W*.47,W*.8,W*.52),radius=W*.02,fill=(255,240,170,255))
d.rounded_rectangle((W*.14+14,W*.8,W*.86-14,W*.92-14),radius=W*.06,fill=(206,128,24,255))
# serrure
d.ellipse((W*.43,W*.58,W*.57,W*.72),fill=o); d.polygon([(W*.46,W*.68),(W*.54,W*.68),(W*.56,W*.83),(W*.44,W*.83)],fill=o)
L=L.resize((160,160),Image.LANCZOS)
out.alpha_composite(L,(640,800))
out.save('assets/runes/grimoire_runes.png')
