# Faixa de abertura do Vila Feliz (sem texto: o jogo escreve por cima). Uso: python arte/imagens/desenhar_faixa.py
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, random
S=3; W,H=1024,470
def P(x): return int(round(x*S))
tela=Image.new("RGBA",(W*S,H*S),(0,0,0,0))
def camada(): return Image.new("RGBA",tela.size,(0,0,0,0))
def mascara(poly):
    m=Image.new("L",tela.size,0); ImageDraw.Draw(m).polygon([(P(x),P(y)) for x,y in poly],fill=255); return m
def degrade(c1,c2,y0,y1):
    g=Image.new("RGBA",(1,tela.size[1]))
    for y in range(tela.size[1]):
        k=min(1,max(0,(y/S-y0)/(y1-y0))); g.putpixel((0,y),tuple(int(a+(b-a)*k) for a,b in zip(c1,c2))+(255,))
    return g.resize(tela.size)
def por(m,cor):
    global tela
    c=cor if isinstance(cor,Image.Image) else Image.new("RGBA",tela.size,cor if len(cor)==4 else cor+(255,))
    c=c.copy(); c.putalpha(ImageChops.multiply(c.getchannel("A"),m)); tela=Image.alpha_composite(tela,c)
def sombra(m,dx,dy,b,a):
    s=ImageChops.offset(m,P(dx),P(dy)).filter(ImageFilter.GaussianBlur(b*S)); por(s,(40,24,60,a))
def contorno(m,esp,cor):
    g=m.filter(ImageFilter.MaxFilter(3))
    n=max(1,int(esp*S/2))
    for _ in range(n): g=g.filter(ImageFilter.MaxFilter(5)) if False else g.filter(ImageFilter.MaxFilter(3))
    por(g,cor)
X0,X1,Y0,Y1=150,874,170,372
def arco(x): # a faixa sobe um pouquinho no meio
    k=(x-W/2)/((X1-X0)/2); return -26*(1-k*k)
def fita(a,b,topo,base,n=80):
    xs=[a+(b-a)*i/n for i in range(n+1)]
    return [(x,topo+arco(x)) for x in xs]+[(x,base+arco(x)) for x in reversed(xs)]
CORAL1,CORAL2=(255,148,128),(222,72,84); ESC1,ESC2=(206,74,84),(150,38,62); OURO1,OURO2=(255,226,130),(226,158,40); ROXO=(92,30,58)
# pontas da fita (atrás), com corte em V
for lado in (-1,1):
    def e(x): return x if lado<0 else W-x
    ponta=[(e(26),232),(e(214),214),(e(214),412),(e(26),428),(e(74),330)]
    m=mascara(ponta); sombra(m,0,8,9,90); contorno(m,3,ROXO); por(m,degrade((246,120,112),(196,58,76),214,428))
    for y0,y1 in ((0,0),): pass
    for dy in (16,):
        t=[(e(40),232+dy-1),(e(214),214+dy),(e(214),222+dy),(e(43),240+dy-1)]; b=[(e(44),412-dy+7),(e(214),396-dy+8),(e(214),404-dy+8),(e(41),420-dy+7)]
        for q in (t,b): por(ImageChops.multiply(mascara(q),m),degrade(OURO1,OURO2,214,428))
    # dobra escura
    dob=[(e(150),372+arco(150)*0),(e(214),372+arco(214)),(e(214),414)]
    md=mascara(dob); contorno(md,2,ROXO); por(md,degrade(ESC1,ESC2,360,415))
    # sombra da faixa da frente sobre a ponta
    sm=mascara([(e(150),180),(e(232),180),(e(232),430),(e(150),430)]).filter(ImageFilter.GaussianBlur(14*S)); por(ImageChops.multiply(sm,m),(80,16,44,120))
# faixa principal
m=mascara(fita(X0,X1,Y0,Y1)); sombra(m,0,10,12,110); contorno(m,3.4,ROXO); por(m,degrade(CORAL1,CORAL2,Y0-26,Y1))
for a,b in ((Y0+13,Y0+22),(Y1-22,Y1-13)): por(mascara(fita(X0,X1,a,b)),degrade(OURO1,OURO2,a-24,b))
for a,b in ((Y0+13,Y0+15.5),(Y1-22,Y1-19.5)): por(mascara(fita(X0,X1,a,b)),(255,246,200,210))
br=mascara(fita(X0+4,X1-4,Y0+30,Y0+92)).filter(ImageFilter.GaussianBlur(7*S)); por(ImageChops.multiply(br,m),(255,255,255,64))
lat=Image.new("L",tela.size,0); d=ImageDraw.Draw(lat); d.rectangle([P(X0),0,P(X0+26),P(H)],fill=150); d.rectangle([P(X1-26),0,P(X1),P(H)],fill=150)
por(ImageChops.multiply(lat.filter(ImageFilter.GaussianBlur(16*S)),m),(120,24,56,150))
def elipse(cx,cy,rx,ry,ang=0):
    q=Image.new("L",tela.size,0); pts=[]
    for i in range(72):
        t=2*math.pi*i/72; x,y=rx*math.cos(t),ry*math.sin(t); a=math.radians(ang); pts.append((cx+x*math.cos(a)-y*math.sin(a),cy+x*math.sin(a)+y*math.cos(a)))
    ImageDraw.Draw(q).polygon([(P(x),P(y)) for x,y in pts],fill=255); return q
def une(*ms):
    r=ms[0]
    for k in ms[1:]: r=ImageChops.lighter(r,k)
    return r
# nuvens atrás da casinha
def nuvem(cx,cy,k):
    m=une(elipse(cx-34*k,cy+6*k,24*k,18*k),elipse(cx-8*k,cy-8*k,28*k,26*k),elipse(cx+24*k,cy,26*k,20*k),elipse(cx,cy+12*k,52*k,13*k)); contorno(m,2.2,(120,150,196)); por(m,degrade((255,255,255),(206,226,248),cy-34*k,cy+26*k))
nuvem(398,118,1.05); nuvem(628,122,0.95)
# sol
sx,sy=606,70
raios=[]
for i in range(12):
    a=math.radians(i*30); a2=0.13
    raios.append(mascara([(sx+math.cos(a-a2)*30,sy+math.sin(a-a2)*30),(sx+math.cos(a)*50,sy+math.sin(a)*50),(sx+math.cos(a+a2)*30,sy+math.sin(a+a2)*30)]))
sol=une(elipse(sx,sy,30,30),*raios); contorno(sol,2.2,(190,112,20)); por(sol,degrade((255,240,140),(250,176,48),22,120)); por(elipse(sx-9,sy-10,9,7,-30),(255,255,255,130))
# casinha
def caixa(x0,y0,x1,y1,r=6):
    q=Image.new("L",tela.size,0); ImageDraw.Draw(q).rounded_rectangle([P(x0),P(y0),P(x1),P(y1)],P(r),fill=255); return q
cx=512
ch=caixa(546,40,566,84,3); contorno(ch,2.4,ROXO); por(ch,degrade((250,226,206),(214,170,150),40,84))
cp=caixa(452,86,572,164,8); contorno(cp,3,ROXO); por(cp,degrade((255,250,238),(244,220,196),86,164))
tel=mascara([(432,96),(512,30),(592,96),(584,106),(440,106)]); contorno(tel,3.2,ROXO); por(tel,degrade((255,122,106),(208,58,70),30,106))
por(mascara([(446,94),(512,40),(520,46),(462,94)]),(255,255,255,70))
pt=caixa(497,118,527,166,12); contorno(pt,2.2,ROXO); por(pt,degrade((122,196,246),(60,130,212),118,166)); por(elipse(520,143,2.6,2.6),(255,226,130,255))
for x in (463,539):
    j=caixa(x,114,x+23,137,5); contorno(j,2.2,ROXO); por(j,degrade((196,236,255),(130,196,240),114,137)); por(caixa(x+10.4,114,x+12.6,137,0),(255,255,255,255)); por(caixa(x,124.6,x+23,126.8,0),(255,255,255,255))
def coracao(cx,cy,k,c1,c2):
    pts=[]
    for i in range(80):
        t=2*math.pi*i/80; pts.append((cx+k*16*math.sin(t)**3,cy-k*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))))
    m=mascara(pts); contorno(m,2,ROXO); por(m,degrade(c1,c2,cy-14*k,cy+16*k)); por(elipse(cx-6*k,cy-6*k,3.4*k,2.4*k,-35),(255,255,255,170))
coracao(512,78,0.72,(255,150,180),(226,60,110))
# folhas e flores nos cantos da faixa
def folha(x,y,t,ang,c1=(150,214,110),c2=(66,150,74)):
    a=math.radians(ang); pts=[]
    for i in range(41):
        u=i/40; w=math.sin(math.pi*u)*t*0.27; pts.append((u*t,-w))
    for i in range(41):
        u=1-i/40; w=math.sin(math.pi*u)*t*0.27; pts.append((u*t,w))
    q=[(x+px*math.cos(a)-py*math.sin(a),y+px*math.sin(a)+py*math.cos(a)) for px,py in pts]; m=mascara(q); contorno(m,2,(28,84,52)); por(m,degrade(c1,c2,y-t*0.6,y+t*0.6))
    v=[(x+math.cos(a)*t*0.12-math.sin(a)*1.1,y+math.sin(a)*t*0.12+math.cos(a)*1.1),(x+math.cos(a)*t*0.86,y+math.sin(a)*t*0.86),(x+math.cos(a)*t*0.12+math.sin(a)*1.1,y+math.sin(a)*t*0.12-math.cos(a)*1.1)]; por(mascara(v),(220,250,190,200))
def flor(x,y,r,c1,c2,mi=(255,214,84)):
    m=une(*[elipse(x+math.cos(math.radians(i*72-90))*r*0.62,y+math.sin(math.radians(i*72-90))*r*0.62,r*0.5,r*0.5) for i in range(5)]); contorno(m,2.2,ROXO); por(m,degrade(c1,c2,y-r,y+r))
    c=elipse(x,y,r*0.34,r*0.34); contorno(c,1.6,(170,96,16)); por(c,degrade((255,240,150),mi,y-r*0.35,y+r*0.35)); por(elipse(x-r*0.1,y-r*0.12,r*0.1,r*0.08),(255,255,255,190))
for lado in (-1,1):
    def e(x): return x if lado<0 else W-x
    def g(a): return a if lado<0 else 180-a
    for x,y,t,a in ((196,176,62,-150),(208,170,58,-108),(238,166,54,-52),(176,204,52,170)): folha(e(x),y,t,g(a))
    flor(e(172),188,30,(255,255,255),(224,226,250)); flor(e(218),164,37,(255,190,214),(236,98,150)); flor(e(262),150,24,(255,232,140),(246,170,60),(236,120,60))
    for x,y,t,a in ((830 if lado>0 else 194,376,46,150 if lado<0 else 30),): pass
    folha(e(190),370,48,g(140)); folha(e(204),376,44,g(74)); flor(e(190),366,25,(190,170,255),(126,96,214))
tela=tela.resize((W,H),Image.LANCZOS)
bb=tela.getbbox(); print("caixa",bb)
tela.save("arte/imagens/faixa_abertura.png")
f=Image.new("RGBA",(W,H*2),(27,40,60,255)); f.paste(Image.new("RGBA",(W,H),(170,214,240,255)),(0,H)); f.alpha_composite(tela,(0,0)); f.alpha_composite(tela,(0,H)); f.convert("RGB").save("arte/amostras/faixa_abertura.jpg",quality=90)
