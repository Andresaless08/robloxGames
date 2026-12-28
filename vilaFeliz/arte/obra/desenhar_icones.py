"""Desenha os icones brancos do modo construcao (vetor, sem IA) numa folha 1024x1024 com casas de 128."""
import math, colorsys
from PIL import Image, ImageDraw, ImageFilter
S=10.24; N=1024
W=(255,255,255,255); T=(0,0,0,0); G=(255,255,255,150)
class Q:
    def __init__(s): s.im=Image.new("RGBA",(N,N),(255,255,255,0)); s.d=ImageDraw.Draw(s.im)
    def p(s,pts,c=W): s.d.polygon([(x*S,y*S) for x,y in pts],fill=c)
    def r(s,x0,y0,x1,y1,rad=0,c=W): s.d.rounded_rectangle((x0*S,y0*S,x1*S,y1*S),rad*S,fill=c)
    def e(s,x,y,r,c=W): s.d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),fill=c)
    def l(s,pts,w,c=W):
        q=[(x*S,y*S) for x,y in pts]; s.d.line(q,fill=c,width=int(w*S),joint="curve")
        for x,y in pts: s.e(x,y,w/2,c)
    def arc(s,x,y,r,a0,a1,w,c=W):
        pts=[(x+r*math.cos(math.radians(a)),y+r*math.sin(math.radians(a))) for a in [a0+(a1-a0)*i/60 for i in range(61)]]
        s.l(pts,w,c); return pts
    def rot(s,a): s.im=s.im.rotate(a,resample=Image.BICUBIC,center=(N/2,N/2)); s.d=ImageDraw.Draw(s.im)
def casa(q):
    q.r(70,16,80,40,2); q.p([(50,10),(94,50),(86,58),(50,25),(14,58),(6,50)]); q.p([(50,31),(82,60),(82,88),(18,88),(18,60)]); q.r(42,62,58,88.5,1,T)
def parede(q):
    q.r(8,14,92,86,5)
    for y in (30,48,66): q.r(8,y,92,y+4,0,T)
    for i,(y0,y1) in enumerate(((14,30),(34,48),(52,66),(70,86))):
        for x in ((34,62) if i%2==0 else (20,48,76)): q.r(x,y0,x+4,y1,0,T)
def porta(q):
    q.r(20,6,80,94,4); q.r(28,14,72,94,1,T); q.r(32,18,68,94,2); q.r(39,26,61,46,2,T); q.r(39,64,61,86,2,T); q.e(61.5,55,3.6,T)
def janela(q):
    q.r(10,10,90,90,6); 
    for x,y in((19,19),(53,19),(19,53),(53,53)): q.r(x,y,x+28,y+28,2,T)
def piso(q):
    # quadrado em perspectiva com 4 ladrilhos e espessura
    q.p([(50,18),(95,44),(95,56),(50,82),(5,56),(5,44)],(255,255,255,130))
    q.p([(50,14),(95,42),(50,70),(5,42)])
    q.l([(27.5,28),(72.5,56)],3.4,T); q.l([(72.5,28),(27.5,56)],3.4,T)
def telhado(q):
    q.p([(50,14),(96,58),(87,66),(50,31),(13,66),(4,58)]); q.p([(50,40),(76,64),(24,64)],(255,255,255,170)); q.r(20,70,80,78,3); q.r(20,82,80,88,3,(255,255,255,170))
def sofa(q):
    q.r(20,20,80,60,10); q.r(48,20,52,50,0,T); q.r(4,40,24,80,9); q.r(76,40,96,80,9); q.r(26,53,74,78,3); q.r(14,78,22,90,2); q.r(78,78,86,90,2); q.r(26,50,74,53,0,T)
def rolo(q):
    q.r(8,12,78,40,7); q.l([(80,26),(91,26),(91,50),(50,54),(50,64)],7); q.r(42,60,58,94,5)
def arrumar(q):
    for a in range(4):
        q.p([(50,4),(65,22),(35,22)]); q.r(45.5,20,54.5,52,0); q.rot(90)
def martelo(q):
    q.r(44,34,57,96,5); q.r(22,12,72,38,4); q.p([(70,14),(80,14),(94,30),(92,38),(78,33),(70,33)]); q.r(14,9,28,41,3); q.rot(-38); m=q.im.resize((int(N*.88),)*2,Image.LANCZOS); q.im=Image.new('RGBA',(N,N),(255,255,255,0)); q.im.paste(m,(int(N*.05),int(N*.09)))
def lixeira(q):
    q.r(16,18,84,28,4); q.r(38,8,62,20,4); q.r(43,13,57,18,0,T); q.p([(22,34),(78,34),(73,92),(27,92)]); 
    for x in (37,50,63): q.l([(x,44),(x,82)],5,T)
def desfazer(q):
    q.arc(50,56,29,-90,120,10.5); q.r(36,21.7,51,32.3); q.p([(38,4),(38,50),(10,27)])
def girar(q):
    q.arc(50,52,33,-40,250,10); q.p([(62,8),(94,22),(68,46)])
def mira(q):
    q.arc(50,50,32,0,360,6); 
    for a in range(4): q.r(47,4,53,30,3); q.rot(90)
    q.e(50,50,5)
def roda(q):
    for a in range(720):
        c=colorsys.hsv_to_rgb(a/720,0.82,1); q.d.pieslice((4*S,4*S,96*S,96*S),a/2-90,a/2-89,fill=tuple(int(v*255) for v in c)+(255,))
    q.e(50,50,17,W)
def caixa(q):
    q.r(8,16,92,38,4); q.p([(14,43),(86,43),(86,88),(14,88)]); q.r(36,50,64,59,4,T)
def moeda(q):
    q.e(50,50,43); q.e(50,50,34,T); q.e(50,50,30); q.r(45.5,32,54.5,68,2,T)
def fechar(q):
    q.l([(20,20),(80,80)],14); q.l([(80,20),(20,80)],14)
def direita(q): q.l([(36,16),(68,50),(36,84)],13)
def check(q): q.l([(16,54),(40,78),(86,26)],14)
def cozinha(q):
    q.r(22,6,78,94,8); q.r(22,36,78,40,0,T); q.r(64,16,70,30,3,T); q.r(64,46,70,68,3,T)
def quarto(q):
    q.r(6,22,15,86,3); q.r(6,54,94,74,5); q.r(85,60,94,86,3); q.r(20,38,42,51,5); q.r(46,36,91,51,7)
def banheiro(q):
    q.r(6,48,94,56,4); q.p([(12,59),(88,59),(80,82),(20,82)]); q.r(24,80,32,92,2); q.r(68,80,76,92,2); q.arc(31,25,11,180,360,6); q.r(17,24,23,50); q.r(39,24,45,32,1)
def crianca(q):
    q.arc(50,50,38,0,360,7); q.e(36,46,5); q.e(64,46,5); q.arc(50,52,18,25,155,6); q.arc(52,20,10,200,400,6)
def luz(q):
    q.e(50,38,29); q.p([(34,58),(66,58),(62,74),(38,74)]); q.r(38,78,62,84,3); q.r(42,87,58,93,3); q.arc(50,38,18,180,250,5,T)
def estrela(q):
    q.p([(50+(46 if i%2==0 else 20)*math.sin(math.radians(i*36)),53-(46 if i%2==0 else 20)*math.cos(math.radians(i*36))) for i in range(10)])
def grade(q):
    for x in (10,55):
        for y in (10,55): q.r(x,y,x+35,y+35,7)
def info(q):
    q.e(50,50,44); q.r(44,44,56,76,3,T); q.e(50,29,7,T)
def coluna(q):
    q.r(22,8,78,20,3); q.r(30,23,70,77,0); q.r(22,80,78,92,3)
    for x in (41,55): q.r(x,26,x+4,74,1,T)
def natural(q): # sem cor: circulo com risco
    q.arc(50,50,38,0,360,9); q.l([(24,76),(76,24)],9)
nomes=["casa","parede","porta","janela","piso","telhado","sofa","rolo","arrumar","martelo","lixeira","desfazer","refazer","girar","mira","roda","caixa","moeda","fechar","direita","esquerda","check","cozinha","quarto","banheiro","crianca","luz","estrela","grade","info","coluna","natural"]
folha=Image.new("RGBA",(1024,1024),(255,255,255,0))
for i,n in enumerate(nomes):
    q=Q()
    if n=="refazer": desfazer(q); q.im=q.im.transpose(Image.FLIP_LEFT_RIGHT)
    elif n=="esquerda": direita(q); q.im=q.im.transpose(Image.FLIP_LEFT_RIGHT)
    else: globals()[n](q)
    # reduz com alfa pre-multiplicado (sem borda escura)
    a=q.im.getchannel("A").resize((112,112),Image.LANCZOS)
    if n=="martelo": a=q.im.getchannel('A').resize((112,112),Image.LANCZOS)
    if n=="roda":
        rgb=q.im.convert("RGB").resize((112,112),Image.LANCZOS)
    else: rgb=Image.new("RGB",(112,112),(255,255,255))
    rgb.putalpha(a)
    folha.paste(rgb,((i%8)*128+8,(i//8)*128+8))
folha.save("icones_obra.png")
# brilho macio (9 fatias): retangulo redondo borrado
L=256; b=Image.new("L",(L,L),0); ImageDraw.Draw(b).rounded_rectangle((52,52,L-53,L-53),36,fill=255)
b=b.filter(ImageFilter.GaussianBlur(17)); br=Image.new("RGBA",(L,L),(255,255,255,0)); br.putalpha(b); br.save("brilho_obra.png")
f=Image.new("RGBA",(1024,540),(30,40,58,255)); f.alpha_composite(folha.crop((0,0,1024,540))); f.save("previa.png")
print(nomes)
