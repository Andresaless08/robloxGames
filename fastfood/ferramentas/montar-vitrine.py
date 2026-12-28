"""Monta o ícone (512x512) e a capa (1920x1080) do jogo: arte original + logo por cima.
Uso: python ferramentas/montar-vitrine.py   -> arte/vitrine/icone.png e capa.png"""
from pathlib import Path
from PIL import Image, ImageFilter

RAIZ = Path(__file__).resolve().parents[1]
ORI, SAIDA = RAIZ / "arte" / "originais", RAIZ / "arte" / "vitrine"
SAIDA.mkdir(exist_ok=True)


def com_sombra(base, logo, x, y):
    sombra = Image.new("RGBA", base.size, (0, 0, 0, 0))
    mascara = logo.getchannel("A").point(lambda a: int(a * 0.55))
    escuro = Image.new("RGBA", logo.size, (30, 20, 10, 255))
    escuro.putalpha(mascara)
    sombra.alpha_composite(escuro, (x + 6, y + 9))
    base.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(8)))
    base.alpha_composite(logo, (x, y))


def logo_de(largura):
    logo = Image.open(ORI / "logo.png").convert("RGBA")
    return logo.resize((largura, round(logo.height * largura / logo.width)), Image.LANCZOS)


# ---- ícone: vaca com o logo no alto, à direita
ic = Image.open(ORI / "icone1.jpeg").convert("RGBA").resize((1024, 1024), Image.LANCZOS)
lg = logo_de(470)
com_sombra(ic, lg, 1024 - lg.width - 18, 14)
ic.resize((512, 512), Image.LANCZOS).convert("RGB").save(SAIDA / "icone.png")

# ---- capa 1920x1080: arte esticada para a largura, logo no alto à esquerda
cp = Image.open(ORI / "capa1.jpeg").convert("RGBA")
cp = cp.resize((1920, round(cp.height * 1920 / cp.width)), Image.LANCZOS)
if cp.height > 1080:
    corte = (cp.height - 1080) // 2
    cp = cp.crop((0, corte, 1920, corte + 1080))
lg = logo_de(640)
com_sombra(cp, lg, 40, 24)
cp.convert("RGB").save(SAIDA / "capa.png")
print("ok", ic.size, cp.size)
