"""Monta o logo do jogo (arte/originais/logo.png e logo-faixa.png): python ferramentas/montar-logo.py
Letra Luckiest Guy (livre, vem com o Roblox) e o hambúrguer de arte/icones."""
import glob, math, os
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

S = 2  # desenha maior e reduz no fim
FONTE = sorted(glob.glob(r"C:\Program Files (x86)\Roblox\Versions\*\content\fonts\LuckiestGuy-Regular.ttf"))[0]
ESCURO, SOMBRA = (43, 22, 14), (150, 62, 18)
CREME_ALTO, CREME_BAIXO = (255, 250, 232), (255, 196, 92)
TEAL_ALTO, TEAL_BAIXO, TEAL_ESC = (128, 240, 218), (26, 168, 152), (10, 88, 82)


def degrade(tam, a, b, y0, y1):
    col = Image.new("RGB", (1, tam[1]))
    for y in range(tam[1]):
        t = min(1, max(0, (y - y0) / max(1, y1 - y0)))
        col.putpixel((0, y), tuple(round(p + (q - p) * t) for p, q in zip(a, b)))
    return col.resize(tam)


def letras(tam, texto, corpo, centro, raio, borda, junto=0.98):
    """Máscara do texto num arco suave (raio grande = quase reto; None = reto)."""
    f = ImageFont.truetype(FONTE, corpo)
    larg = [f.getlength(c) * junto for c in texto]
    total, x = sum(larg), 0
    m = Image.new("L", tam, 0)
    for c, w in zip(texto, larg):
        d = x + w / 2 - total / 2
        x += w
        ang = d / raio if raio else 0
        px = centro[0] + (raio * math.sin(ang) if raio else d)
        py = centro[1] + (raio * (1 - math.cos(ang)) if raio else 0)
        q = Image.new("L", (corpo * 2, corpo * 2), 0)
        ImageDraw.Draw(q).text((corpo, corpo * 1.35), c, font=f, anchor="ms", fill=255, stroke_width=borda)
        q = q.rotate(-math.degrees(ang), Image.BICUBIC, center=(corpo, corpo))
        caixa = Image.new("L", tam, 0)
        caixa.paste(q, (round(px - corpo), round(py - corpo)))
        m = ImageChops.lighter(m, caixa)
    return m


def extrudar(m, quanto):
    r = m
    for i in range(1, quanto + 1, 2):
        r = ImageChops.lighter(r, ImageChops.offset(m, 0, i))
    return r


def pintar(img, mascara, cor):
    img.paste(cor if isinstance(cor, Image.Image) else Image.new("RGB", img.size, cor), (0, 0), mascara)
    a = img.getchannel("A")
    img.putalpha(ImageChops.lighter(a, mascara))


def palavra(img, texto, corpo, centro, raio, alto, baixo, sombra, fundo):
    k = corpo / 100
    cheia = letras(img.size, texto, corpo, centro, raio, 0)
    contorno = letras(img.size, texto, corpo, centro, raio, round(9 * k))
    pintar(img, extrudar(contorno, round(16 * k)), ESCURO)
    pintar(img, extrudar(letras(img.size, texto, corpo, centro, raio, round(2 * k)), round(10 * k)), sombra)
    caixa = cheia.getbbox()
    pintar(img, cheia, degrade(img.size, alto, baixo, caixa[1], caixa[3]))
    # fio de luz na parte de cima de cada letra
    luz = ImageChops.subtract(cheia, ImageChops.offset(cheia, 0, round(4 * k)))
    img.paste(Image.new("RGB", img.size, (255, 255, 255)), (0, 0), luz.point(lambda v: v * 0.8))


def burger(img, lado, centro, giro=0):
    b = Image.open("arte/icones/hamburguer.png").convert("RGBA")
    b = b.crop(b.getbbox())
    b.thumbnail((lado, lado), Image.LANCZOS)
    q = Image.new("RGBA", (lado * 2, lado * 2))
    q.alpha_composite(b, ((lado * 2 - b.width) // 2, (lado * 2 - b.height) // 2))
    q = q.rotate(giro, Image.BICUBIC)
    a = q.getchannel("A").filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1))
    orla = Image.new("RGBA", q.size, ESCURO + (255,))
    orla.putalpha(a)
    p = (round(centro[0] - lado), round(centro[1] - lado))
    img.alpha_composite(orla, p)
    img.alpha_composite(q, p)


def terminar(img, nome, largura):
    img = img.crop(img.getbbox())
    img = img.resize((largura, round(img.height * largura / img.width)), Image.LANCZOS)
    img.save(f"arte/originais/{nome}.png")
    print(nome, img.size)


# empilhado: hambúrguer no alto, ÚLTIMO e HAMBÚRGUER em arco
W, H = 1300 * S, 800 * S
i = Image.new("RGBA", (W, H))
burger(i, 360 * S, (W / 2, 205 * S), -6)
palavra(i, "ÚLTIMO", 150 * S, (W / 2, 390 * S), 1500 * S, TEAL_ALTO, TEAL_BAIXO, TEAL_ESC, ESCURO)
palavra(i, "HAMBÚRGUER", 178 * S, (W / 2, 555 * S), 2100 * S, CREME_ALTO, CREME_BAIXO, SOMBRA, ESCURO)
terminar(i, "logo", 1024)

# faixa: para placas compridas
W, H = 2000 * S, 420 * S
i = Image.new("RGBA", (W, H))
palavra(i, "ÚLTIMO", 170 * S, (390 * S, 210 * S), None, TEAL_ALTO, TEAL_BAIXO, TEAL_ESC, ESCURO)
palavra(i, "HAMBÚRGUER", 170 * S, (1420 * S, 210 * S), None, CREME_ALTO, CREME_BAIXO, SOMBRA, ESCURO)
burger(i, 225 * S, (793 * S, 215 * S), 8)
terminar(i, "logo-faixa", 1024)
