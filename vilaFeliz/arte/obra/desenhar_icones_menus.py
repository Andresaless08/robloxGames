"""Segunda folha de icones brancos (vetor, sem IA): Loja e Familia. Casas de 128 numa folha 1024x1024."""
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

def oferta(q):
    q.p([(46,8),(88,8),(92,12),(92,54),(50,94),(6,50)]); q.e(76,24,7,T); q.l([(34,62),(62,44)],5.5,T); q.e(38,46,5.5,T); q.e(58,60,5.5,T)
def sacola(q):
    q.p([(16,32),(84,32),(91,93),(9,93)]); q.arc(50,30,18,180,360,7); q.r(28.5,30,35.5,44,3); q.r(64.5,30,71.5,44,3)
    q.arc(50,56,14,20,160,6,T)
def pessoa(q,x,y,e,c=W):
    q.e(x,y,12*e,c); q.d.pieslice(((x-21*e)*S,(y+15*e)*S,(x+21*e)*S,(y+61*e)*S),180,360,fill=c)
def familia(q):
    for x in (27,73): q.e(x,24,15); q.r(x-21,43,x+21,88,15)
    q.e(50,52,15.5,T); q.r(30,64,70,100,16,T); q.e(50,52,11.5); q.r(34.5,67,65.5,92,11)
def metas(q):
    q.r(16,14,84,94,7); q.r(36,6,64,24,5,T); q.r(39,8,61,21,4); 
    for i,y in enumerate((40,58,76)):
        q.l([(27,y),(31.5,y+4.5),(39,y-5)],4.5,T); q.l([(50,y),(72,y)],5,T)
def presente(q):
    q.r(8,30,92,48,4); q.r(14,52,86,94,5); q.r(45,30,55,94,0,T); q.arc(36,20,10,0,360,6.5); q.arc(64,20,10,0,360,6.5)
def mamadeira(q):
    q.p([(43,20),(46,6),(54,6),(57,20)]); q.r(33,20,67,31,3); q.r(29,35,71,95,10)
    for y in (52,64,76): q.l([(54,y),(64,y)],4.5,T)
def lua(q):
    q.e(46,52,40); q.e(63,38,33,T); q.p([(76,10),(80,21),(91,25),(80,29),(76,40),(72,29),(61,25),(72,21)])
def escola(q):
    q.p([(50,16),(97,38),(50,60),(3,38)]); q.p([(24,53),(50,65.5),(76,53),(76,73),(50,86),(24,73)]); q.l([(89,42),(89,70)],5); q.e(89,74,5.5)
def coracao(q):
    q.e(29,34,22); q.e(71,34,22); q.p([(10.5,46),(89.5,46),(50,92)]); q.p([(30,30),(70,30),(80,55),(20,55)])
def maleta(q):
    q.r(6,30,94,88,8); q.arc(50,28,14,180,360,7); q.r(32.5,26,39.5,34,1); q.r(60.5,26,67.5,34,1); q.r(6,54,94,58,0,T); q.r(43,50,57,64,3,T); q.r(46,53,54,61,2)
def talheres(q):
    for x in (20,30,40): q.r(x-2.6,8,x+2.6,36,2.5)
    q.r(17.4,30,42.6,42,7); q.r(26,38,34,94,4); q.r(62,50,70,94,4); q.r(62,8,82,58,10); q.r(62,8,72,58,2)
def maca(q):
    q.e(35,58,28); q.e(65,58,28); q.e(41,72,22); q.e(59,72,22); q.e(50,28,8,T); q.l([(50,36),(54,16)],5.5); q.p([(56,20),(66,8),(82,8),(74,20)])
def sanitario(q):
    q.r(18,8,46,48,5); q.r(24,16,34,21,2,T); q.r(18,50,88,60,5); q.p([(24,63),(82,63),(74,78),(58,82),(58,94),(28,94)])
def gota(q):
    q.e(50,62,31); q.p([(50,4),(77,47),(23,47)]); q.arc(50,62,19,95,170,6,T)
def bola(q):
    q.e(50,50,43); q.arc(50,-6,44,40,140,5,T); q.arc(50,106,44,220,320,5,T); q.l([(50,34),(50,66)],0.1,T); q.p([(50,36),(54,46),(65,46),(56,53),(59,64),(50,57.5),(41,64),(44,53),(35,46),(46,46)],T)
def mais(q): q.r(42,12,58,88,7); q.r(12,42,88,58,7)
def relogio(q):
    q.arc(50,50,38,0,360,10); q.l([(50,28),(50,52),(66,60)],8)
def camiseta(q):
    q.p([(34,10),(66,10),(96,28),(84,50),(75,45),(75,92),(25,92),(25,45),(16,50),(4,28)]); q.e(50,9,12,T)
nomes=["oferta","sacola","familia","metas","presente","mamadeira","lua","escola","coracao","maleta","talheres","maca","sanitario","gota","bola","mais","relogio","camiseta"]
folha=Image.new("RGBA",(1024,1024),(255,255,255,0))
for i,n in enumerate(nomes):
    q=Q(); globals()[n](q)
    a=q.im.getchannel("A").resize((112,112),Image.LANCZOS)
    im=Image.new("RGB",(112,112),(255,255,255)); im.putalpha(a)
    folha.paste(im,((i%8)*128+8,(i//8)*128+8))
folha.save("icones_menus.png")
f=Image.new("RGBA",(1024,400),(30,40,58,255)); f.alpha_composite(folha.crop((0,0,1024,400))); f.save("previa_menus.png")
print(nomes)
