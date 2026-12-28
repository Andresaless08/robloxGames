"""Desenha a planta proposta do restaurante novo: python ferramentas/desenhar-planta.py
Coordenadas em studs, iguais às do jogo (x para a direita, z para baixo = rua)."""
import glob, math
from PIL import Image, ImageDraw, ImageFont
F = sorted(glob.glob(r"C:\Program Files (x86)\Roblox\Versions\*\content\fonts"))[0] + "\\"
E, X0, Z0, X1, Z1 = 15, -66, -4, 49, 91
TOPO, LADO = 90, 0
W, H = (X1 - X0) * E, (Z1 - Z0) * E + TOPO + 150
img = Image.new("RGB", (W, H), (28, 34, 40)); d = ImageDraw.Draw(img)
fonte = lambda t, n="BuilderSans-ExtraBold.otf": ImageFont.truetype(F + n, t)
p = lambda x, z: ((x - X0) * E, (z - Z0) * E + TOPO)

def caixa(x, z, l, c, cor, texto="", t=19, tinta=(255, 255, 255), raio=8, borda=None):
    a, b = p(x - l / 2, z - c / 2), p(x + l / 2, z + c / 2)
    d.rounded_rectangle([*a, *b], raio, fill=cor, outline=borda, width=3 if borda else 0)
    if texto: d.multiline_text(p(x, z), texto, font=fonte(t), fill=tinta, anchor="mm", align="center", spacing=2)

def faixa(x0, z0, x1, z1, cor): d.rectangle([*p(x0, z0), *p(x1, z1)], fill=cor)
def rotulo(x, z, s, t=18, cor=(255, 255, 255), a="mm"): d.multiline_text(p(x, z), s, font=fonte(t), fill=cor, anchor=a, align="center", spacing=2, stroke_width=3, stroke_fill=(20, 24, 28))

def seta(pts, cor, g=6):
    q = [p(*u) for u in pts]
    d.line(q, fill=cor, width=g, joint="curve")
    (ax, ay), (bx, by) = q[-2], q[-1]; an = math.atan2(by - ay, bx - ax); s = 17
    d.polygon([(bx + 6 * math.cos(an), by + 6 * math.sin(an))] + [(bx - s * math.cos(an + k), by - s * math.sin(an + k)) for k in (0.55, -0.55)], fill=cor)

def pessoa(x, z, cor):
    cx, cy = p(x, z); d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=cor, outline=(30, 30, 30), width=2); d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=(250, 214, 178))

def parede(x0, z0, x1, z1): faixa(min(x0, x1) - .5, min(z0, z1) - .5, max(x0, x1) + .5, max(z0, z1) + .5, (150, 74, 56))
def vao(x0, z0, x1, z1, cor=(47, 178, 168)): faixa(min(x0, x1) - .5, min(z0, z1) - .5, max(x0, x1) + .5, max(z0, z1) + .5, cor)

PAO, CARNE, PRONTO, GENTE = (255, 200, 60), (240, 92, 76), (96, 214, 110), (120, 190, 255)
faixa(X0, Z0, X1, 76, (74, 118, 60)); faixa(-60, 64, 34, 76, (196, 190, 180)); faixa(X0, 76, X1, 90.9, (70, 72, 78))
for x in range(X0 + 2, X1, 8): faixa(x, 82.7, x + 4, 83.3, (230, 210, 120))
faixa(35, Z0, 46, 76, (142, 128, 108))
# pisos
faixa(-58, 20, -14, 64, (168, 120, 78)); faixa(-14, 20, 22, 64, (206, 214, 218))
for i in range(9):
    for j in range(11):
        if (i + j) % 2: faixa(-14 + i * 4, 20 + j * 4, -10 + i * 4, 24 + j * 4, (186, 196, 202))
for a in [(-58, 20, 22, 20), (-58, 64, 22, 64), (-58, 20, -58, 64), (22, 20, 22, 64), (-14, 20, -14, 64)]: parede(*a)
vao(10, 20, 18, 20); vao(22, 23, 22, 31); vao(-14, 47, -14, 55); vao(-36, 64, -28, 64)
vao(-9, 64, 1, 64, (255, 226, 150)); vao(7, 64, 17, 64, (255, 226, 150))

# salão: 16 mesas
n = 0
for z in (57.2, 46.6, 36, 25.4):
    for x in (-31.7, -42.2, -21.4, -52.6):
        n += 1; comprada = n > 4
        for dx, dz in ((-3, 0), (3, 0), (0, -3), (0, 3)): caixa(x + dx, z + dz, 1.8, 1.8, (38, 122, 116), raio=5)
        cx, cy = p(x, z); r = 2.1 * E
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(116, 74, 44) if not comprada else (150, 108, 74), outline=(255, 226, 150) if not comprada else (110, 76, 50), width=4)
        d.text((cx, cy), str(n), font=fonte(22), fill=(255, 255, 255), anchor="mm")
caixa(-15, 41.3, 2.2, 7.5, (206, 62, 74), "R\nE\nF\nR\nI", 15)

# pão (lado norte e divisa)
caixa(-2, 7, 10, 9, (176, 126, 78), "MOINHO\n(farinha)", 21)
caixa(4, 23.4, 9, 5, (226, 190, 130), "MESA DE\nMASSA", 19, (60, 40, 20))
caixa(-6.5, 24, 10, 6, (120, 128, 138), "FORNO\n4 › 8 › 12", 20)
caixa(-11.4, 36, 4, 9, (150, 100, 60), "PÃES", 18)
# carne (lado leste)
caixa(18.6, 35, 5.6, 5, (150, 60, 60), "MOEDOR", 17)
caixa(18.6, 42, 5.6, 7, (96, 150, 190), "GELA-\nDEIRA", 18)
caixa(18.6, 51, 5.6, 9, (84, 90, 98), "FRITA-\nDEIRA\n(2 vagas)", 16)
caixa(3, 43, 14, 5, (47, 140, 132), "MONTAGEM", 23)
caixa(4, 60.6, 32, 3.6, (128, 82, 48), "B A L C Ã O", 21)
caixa(40.5, 27, 8, 17, (235, 238, 240), "CAMINHÃO\nDA CARNE", 19, (40, 50, 60))

# caminhos
seta([(3.4, 7), (14, 7), (14, 26.5), (6, 26.7)], PAO); seta([(-.4, 22.4), (-1.4, 22.4)], PAO)
seta([(-7, 27.4), (-9, 33)], PAO); seta([(-9, 37), (-3, 41)], PAO)
seta([(36, 27), (24, 27), (19, 27), (19, 32)], CARNE); seta([(18.6, 37.6), (18.6, 38.4)], CARNE); seta([(18.6, 45.6), (18.6, 46.4)], CARNE)
seta([(15.4, 50), (11, 46)], CARNE)
seta([(1, 46), (-3, 58)], PRONTO); seta([(5, 46), (11, 58)], PRONTO)
# filas na calçada
for i in range(5): pessoa(-4 - i * 4.2 if i else -4, 67.2, GENTE); pessoa(12 + i * 4.2, 67.2, GENTE)
for x0, x1 in ((-23.5, -6), (14, 31)): d.line([*p(x0, 69.6), *p(x1, 69.6)], fill=(200, 60, 60), width=5)
seta([(-4, 71.5), (-32, 71.5), (-32, 65.5)], GENTE); 
rotulo(-14, 73.8, "FILA 1", 22); rotulo(21, 72, "FILA 2", 22); rotulo(-41, 67, "ENTRADA\nDO SALÃO", 18)
rotulo(-4, 62.8 + 2.2 - 1, "", 14); rotulo(-36.9, 41.3, "SALÃO", 40); rotulo(4, 33.5, "COZINHA", 34)
rotulo(24.8, 21, "porta da\ncarne", 16, a="lm"); rotulo(14, 17.4, "porta da fazenda", 17); rotulo(-10.6, 57.4, "passagem", 15)
rotulo(-50, 80, "RUA", 30); rotulo(-53, 73.6, "CALÇADA", 20); rotulo(-38, 6, "FAZENDA", 36); rotulo(40.5, 58, "ESTRADA", 22)
d.text((24, 10), "Restaurante novo: proposta de planta", font=fonte(42), fill=(255, 255, 255))
d.text((24, 60), "80 de largura por 44 de fundo (hoje 52 por 58). Mesas 1 a 4 já vêm prontas; 5 a 16 são compradas.", font=fonte(21), fill=(190, 200, 208))
y = H - 118
for i, (cor, s) in enumerate([(PAO, "Pão: moinho, massa, forno, armário"), (CARNE, "Carne: moedor, geladeira, fritadeira"), (PRONTO, "Sanduíche pronto"), (GENTE, "Cliente: pede fora, entra para comer")]):
    x = 24 + (i % 2) * 720; yy = y + (i // 2) * 46; d.rounded_rectangle([x, yy, x + 44, yy + 26], 6, fill=cor); d.text((x + 58, yy + 13), s, font=fonte(25), fill=(255, 255, 255), anchor="lm")
img.save("arte/plantas/restaurante-novo.png"); print(img.size)
