"""Desenha a segunda folha de ícones coloridos do HUD por código (sem IA):
    python ferramentas/montar-icones.py
Grava arte/originais/icones-hud2.png (6 colunas x 4 linhas, 128 px por célula, fundo transparente).
Ordem: trigo, milho, pasto, mesa, seta, ficha / equipe, check, xis, sapato, megafone, etiqueta /
       vassoura, bandeja, chefe, chapeu, frigideira, coroa / pessoa, copo, rolo, moedor, forno, maquina
"""
import math
import os
from PIL import Image, ImageDraw

K = 4  # desenha 4x maior e reduz no fim
ESC = (58, 30, 20)  # contorno
CONTORNO = 2.6  # em unidades da célula de 128

PELE = (255, 214, 170)
CABELO = (96, 58, 36)
MADEIRA = (196, 138, 78)
MADEIRA_ESC = (140, 92, 52)
OURO = (255, 200, 40)
OURO_ESC = (222, 150, 20)
INOX = (214, 220, 228)
INOX_ESC = (150, 160, 172)
VERMELHO = (232, 62, 48)
VERMELHO_ESC = (176, 36, 30)
VERDE = (84, 200, 76)
VERDE_ESC = (44, 140, 56)
BRANCO = (255, 252, 244)
AZUL = (70, 150, 230)
CREME = (255, 236, 196)


class Tela:
    def __init__(self):
        self.im = Image.new("RGBA", (128 * K, 128 * K), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    @staticmethod
    def u(v):
        return v * K

    def box(self, x0, y0, x1, y1):
        return [self.u(x0), self.u(y0), self.u(x1), self.u(y1)]

    def ell(self, x0, y0, x1, y1, cor, borda=True):
        self.d.ellipse(self.box(x0, y0, x1, y1), fill=cor, outline=ESC if borda else None, width=round(self.u(CONTORNO)))

    def rr(self, x0, y0, x1, y1, r, cor, borda=True):
        self.d.rounded_rectangle(self.box(x0, y0, x1, y1), radius=self.u(r), fill=cor,
                                 outline=ESC if borda else None, width=round(self.u(CONTORNO)))

    def poly(self, pts, cor, borda=True):
        p = [(self.u(x), self.u(y)) for x, y in pts]
        self.d.polygon(p, fill=cor)
        if borda:
            self.d.line(p + [p[0]], fill=ESC, width=round(self.u(CONTORNO)), joint="curve")
            for x, y in p:
                r = self.u(CONTORNO) / 2
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=ESC)

    def linha(self, pts, larg, cor, borda=True):
        """Traço grosso de pontas redondas, com contorno."""
        p = [(self.u(x), self.u(y)) for x, y in pts]

        def tracar(l, c):
            self.d.line(p, fill=c, width=round(self.u(l)), joint="curve")
            r = self.u(l) / 2
            for x, y in (p[0], p[-1]):
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=c)

        if borda:
            tracar(larg + 2 * CONTORNO, ESC)
        tracar(larg, cor)

    def girar(self, desenho, graus, cx, cy):
        """Desenha numa tela separada, gira em volta de (cx, cy) e cola."""
        t = Tela()
        desenho(t)
        giro = t.im.rotate(graus, resample=Image.BICUBIC, center=(self.u(cx), self.u(cy)))
        self.im.alpha_composite(giro)
        self.d = ImageDraw.Draw(self.im)

    def pronto(self):
        return self.im.resize((128, 128), Image.LANCZOS)


def clarear(c, t=0.45):
    return tuple(round(v + (255 - v) * t) for v in c)


def escurecer(c, t=0.3):
    return tuple(round(v * (1 - t)) for v in c)


def brilho(t, x0, y0, x1, y1, cor=BRANCO):
    """Reflexo: elipse clara sem contorno por cima da forma."""
    ov = Image.new("RGBA", t.im.size, (0, 0, 0, 0))
    ImageDraw.Draw(ov).ellipse(t.box(x0, y0, x1, y1), fill=cor + (150,))
    t.im.alpha_composite(ov)
    t.d = ImageDraw.Draw(t.im)


# ---------------------------------------------------------------- ícones


def trigo():
    t = Tela()
    for dx, ang in ((-20, 14), (0, 0), (20, -14)):
        def espiga(s, dx=dx):
            s.linha([(64 + dx * 0.35, 118), (64 + dx * 0.15, 40)], 4, (206, 168, 70))
            for i in range(5):
                y = 40 + i * 9
                s.ell(64 + dx * 0.15 - 12, y - 2, 64 + dx * 0.15 - 1, y + 12, OURO)
                s.ell(64 + dx * 0.15 + 1, y - 2, 64 + dx * 0.15 + 12, y + 12, OURO)
            s.ell(64 + dx * 0.15 - 6, 16, 64 + dx * 0.15 + 6, 42, OURO)
        t.girar(espiga, ang, 64, 118)
    t.rr(40, 86, 88, 100, 5, VERMELHO)
    brilho(t, 46, 88, 70, 93)
    return t


def milho():
    t = Tela()
    # folhas de trás
    t.poly([(64, 112), (22, 76), (30, 44), (58, 80)], VERDE_ESC)
    t.poly([(64, 112), (106, 76), (98, 44), (70, 80)], VERDE_ESC)
    # espiga
    def espiga(s):
        s.ell(42, 8, 86, 100, OURO)
        for r in range(7):
            for c in range(3):
                x = 51 + c * 13
                y = 20 + r * 11
                s.ell(x - 4.5, y - 4.5, x + 4.5, y + 4.5, clarear(OURO, 0.35), borda=False)
    t.girar(espiga, 0, 64, 64)
    t.poly([(64, 118), (40, 68), (64, 86), (88, 68)], VERDE)
    t.poly([(64, 118), (50, 80), (64, 92)], clarear(VERDE, 0.3), borda=False)
    return t


def pasto():
    t = Tela()
    t.ell(8, 84, 120, 118, VERDE)
    brilho(t, 20, 90, 70, 100, clarear(VERDE, 0.6))
    for x in (24, 54, 84):
        t.rr(x, 36, x + 14, 104, 4, MADEIRA)
        t.poly([(x, 40), (x + 7, 26), (x + 14, 40)], MADEIRA)
    t.rr(12, 50, 116, 62, 4, MADEIRA_ESC)
    t.rr(12, 76, 116, 88, 4, MADEIRA_ESC)
    for x in (14, 50, 100):
        t.poly([(x, 106), (x + 4, 92), (x + 8, 106)], VERDE_ESC, borda=False)
    return t


def mesa():
    t = Tela()
    t.ell(30, 100, 98, 122, INOX_ESC)
    t.rr(56, 56, 72, 108, 4, INOX)
    t.ell(10, 24, 118, 72, escurecer(VERMELHO, 0.25))
    t.ell(10, 16, 118, 64, VERMELHO)
    brilho(t, 24, 24, 70, 42)
    t.ell(34, 28, 94, 52, clarear(VERMELHO, 0.2), borda=False)
    return t


def seta():
    t = Tela()
    t.poly([(64, 6), (118, 62), (84, 62), (84, 120), (44, 120), (44, 62), (10, 62)], VERDE)
    t.poly([(64, 18), (96, 52), (78, 52), (78, 112), (64, 112)], VERDE_ESC, borda=False)
    t.poly([(64, 18), (30, 52), (50, 52), (50, 112), (64, 112)], clarear(VERDE, 0.3), borda=False)
    return t


def ficha():
    t = Tela()
    def bilhete(s):
        s.rr(8, 30, 120, 98, 12, OURO)
        s.ell(-2, 54, 18, 74, (0, 0, 0, 0), borda=False)
    t.girar(bilhete, -8, 64, 64)
    # cantos recortados (bilhete) e estrela
    t.ell(1, 52, 17, 76, (0, 0, 0, 0), borda=False)
    est = []
    for i in range(10):
        r = 26 if i % 2 == 0 else 11
        a = -math.pi / 2 + i * math.pi / 5
        est.append((64 + r * math.cos(a), 64 + r * math.sin(a)))
    t.poly(est, BRANCO)
    t.rr(12, 36, 116, 92, 10, OURO_ESC, borda=False) if False else None
    return t


def pessoa_corpo(t, cx, cy, cor_roupa, cor_cabelo=CABELO, esc=1.0):
    """Pessoinha de desenho: cabeça grande e corpinho. (cx, cy) = centro da cabeça."""
    r = 17 * esc
    t.rr(cx - 17 * esc, cy + 14 * esc, cx + 17 * esc, cy + 56 * esc, 11 * esc, cor_roupa)
    t.ell(cx - r, cy - r, cx + r, cy + r, PELE)
    t.d.pieslice(t.box(cx - r, cy - r, cx + r, cy + r), 180, 360, fill=cor_cabelo)
    t.d.arc(t.box(cx - r, cy - r, cx + r, cy + r), 0, 360, fill=ESC, width=round(t.u(CONTORNO)))
    for dx in (-6, 6):
        t.ell(cx + dx * esc - 2, cy + 1 * esc, cx + dx * esc + 2, cy + 7 * esc, ESC, borda=False)
    t.d.arc(t.box(cx - 6 * esc, cy + 4 * esc, cx + 6 * esc, cy + 12 * esc), 20, 160, fill=ESC, width=round(t.u(1.8)))


def equipe():
    t = Tela()
    pessoa_corpo(t, 28, 40, (90, 160, 230), esc=0.9)
    pessoa_corpo(t, 100, 40, VERDE, (230, 180, 60), esc=0.9)
    pessoa_corpo(t, 64, 52, VERMELHO, esc=1.08)
    return t


def pessoa():
    t = Tela()
    pessoa_corpo(t, 64, 42, (90, 160, 230), esc=1.3)
    return t


def check():
    t = Tela()
    t.linha([(24, 68), (50, 96), (104, 30)], 22, VERDE)
    t.linha([(26, 66), (50, 90), (100, 30)], 7, clarear(VERDE, 0.45), borda=False)
    return t


def xis():
    t = Tela()
    t.linha([(26, 26), (102, 102)], 22, VERMELHO)
    t.linha([(102, 26), (26, 102)], 22, VERMELHO, borda=False)
    t.linha([(26, 26), (102, 102)], 22, VERMELHO, borda=False)
    t.linha([(32, 30), (60, 58)], 6, clarear(VERMELHO, 0.5), borda=False)
    return t


def sapato():
    t = Tela()
    t.poly([(10, 78), (14, 36), (44, 30), (60, 56), (96, 62), (118, 82), (118, 98), (10, 98)], VERMELHO)
    t.poly([(14, 36), (44, 30), (52, 44), (14, 56)], VERMELHO_ESC)
    t.rr(8, 92, 120, 112, 9, BRANCO)
    t.linha([(54, 52), (66, 44)], 5, BRANCO)
    t.linha([(64, 60), (76, 52)], 5, BRANCO)
    t.linha([(76, 66), (88, 58)], 5, BRANCO)
    t.poly([(60, 98), (96, 98), (100, 84), (92, 76)], clarear(VERMELHO, 0.2), borda=False)
    return t


def megafone():
    t = Tela()
    def corpo(s):
        s.poly([(18, 48), (72, 20), (72, 100), (18, 76)], VERMELHO)
        s.rr(8, 46, 30, 78, 6, VERMELHO_ESC)
        s.rr(66, 14, 88, 106, 8, BRANCO)
    t.girar(corpo, 12, 50, 64)
    t.rr(30, 88, 48, 116, 6, (90, 90, 100))
    for i, a in enumerate((-28, 0, 28)):
        t.d.arc(t.box(86 - i * 0, 40, 124, 92), a - 25, a + 25, fill=ESC, width=round(t.u(5))) if False else None
    t.linha([(100, 40), (116, 30)], 5, OURO)
    t.linha([(104, 62), (122, 62)], 5, OURO)
    t.linha([(100, 84), (116, 94)], 5, OURO)
    return t


def etiqueta():
    t = Tela()
    def tag(s):
        s.poly([(12, 64), (34, 32), (104, 32), (104, 96), (34, 96)], VERMELHO)
        s.ell(28, 55, 44, 71, BRANCO)
        s.rr(54, 46, 94, 56, 4, clarear(VERMELHO, 0.4), borda=False)
        s.rr(54, 72, 84, 82, 4, clarear(VERMELHO, 0.4), borda=False)
    t.girar(tag, 22, 64, 64)
    return t


def vassoura():
    t = Tela()
    def v(s):
        s.rr(58, 10, 70, 78, 5, MADEIRA)
        s.poly([(42, 74), (86, 74), (96, 108), (32, 108)], OURO)
        for x in (46, 55, 64, 73, 82):
            s.linha([(x, 86), (x - (64 - x) * 0.2, 104)], 1.6, OURO_ESC, borda=False)
        s.rr(38, 70, 90, 84, 5, VERMELHO)
    t.girar(v, 28, 64, 64)
    return t


def bandeja():
    t = Tela()
    t.ell(6, 78, 122, 116, INOX_ESC)
    t.ell(6, 70, 122, 106, INOX)
    # hambúrguer
    t.rr(18, 62, 66, 90, 14, (236, 160, 70))
    t.rr(16, 78, 68, 88, 4, (110, 60, 36))
    t.rr(16, 86, 68, 98, 6, (236, 160, 70))
    # copo
    t.poly([(80, 40), (108, 40), (104, 96), (84, 96)], BRANCO)
    t.poly([(82, 54), (106, 54), (105, 66), (83, 66)], VERMELHO, borda=False)
    t.rr(76, 32, 112, 42, 4, VERMELHO)
    t.linha([(96, 34), (100, 14)], 3, VERMELHO)
    return t


def chapeu_peca(t, cx, topo, larg=1.0):
    """Chapéu de cozinheiro alto: nuvem branca com faixa."""
    t.ell(cx - 34 * larg, topo + 14, cx - 6 * larg, topo + 50, BRANCO)
    t.ell(cx + 6 * larg, topo + 14, cx + 34 * larg, topo + 50, BRANCO)
    t.ell(cx - 22 * larg, topo, cx + 22 * larg, topo + 46, BRANCO)
    t.rr(cx - 28 * larg, topo + 38, cx + 28 * larg, topo + 66, 6, BRANCO)
    t.linha([(cx - 22 * larg, topo + 54), (cx + 22 * larg, topo + 54)], 3, (220, 214, 200), borda=False)


def chapeu():
    t = Tela()
    chapeu_peca(t, 64, 12, 1.3)
    t.rr(30, 80, 98, 106, 6, (230, 226, 214))
    return t


def chefe():
    t = Tela()
    t.rr(26, 82, 102, 126, 14, BRANCO)
    t.poly([(44, 82), (84, 82), (78, 118), (50, 118)], (232, 228, 216), borda=False)
    t.ell(44, 44, 84, 90, PELE)
    t.d.pieslice(t.box(44, 44, 84, 90), 190, 350, fill=CABELO)
    for dx in (-8, 8):
        t.ell(64 + dx - 2, 62, 64 + dx + 2, 70, ESC, borda=False)
    t.d.arc(t.box(54, 64, 74, 82), 25, 155, fill=ESC, width=round(t.u(2)))
    chapeu_peca(t, 64, 0, 0.78)
    t.linha([(64, 96), (64, 112)], 2.5, (200, 196, 184), borda=False)
    return t


def frigideira():
    t = Tela()
    def pan(s):
        s.rr(74, 54, 124, 70, 8, MADEIRA)
        s.ell(8, 28, 86, 96, (60, 62, 70))
        s.ell(16, 34, 78, 84, (92, 96, 106))
        s.ell(22, 40, 72, 78, (232, 168, 60), borda=False)
        s.ell(34, 46, 54, 64, (255, 240, 200), borda=False)
    t.girar(pan, 0, 64, 64)
    brilho(t, 22, 36, 44, 46, (255, 255, 255))
    return t


def coroa():
    t = Tela()
    t.poly([(12, 98), (12, 38), (38, 66), (64, 22), (90, 66), (116, 38), (116, 98)], OURO)
    t.poly([(64, 30), (84, 68), (64, 98), (44, 68)], clarear(OURO, 0.35), borda=False)
    t.rr(10, 90, 118, 112, 7, OURO_ESC)
    for x, cor in ((30, VERMELHO), (64, AZUL), (98, VERDE)):
        t.ell(x - 8, 92, x + 8, 108, cor)
    for x, y in ((12, 36), (64, 20), (116, 36)):
        t.ell(x - 7, y - 7, x + 7, y + 7, BRANCO)
    return t


def copo():
    t = Tela()
    t.linha([(74, 40), (84, 8), (100, 8)], 6, VERMELHO)
    t.rr(26, 32, 102, 46, 6, VERMELHO)
    t.poly([(32, 46), (96, 46), (88, 120), (40, 120)], BRANCO)
    t.poly([(35, 64), (93, 64), (91, 80), (37, 80)], VERMELHO, borda=False)
    t.poly([(38, 96), (90, 96), (88, 108), (40, 108)], VERMELHO, borda=False)
    t.linha([(40, 52), (45, 112)], 3, (255, 255, 255), borda=False)
    return t


def rolo():
    t = Tela()
    def r(s):
        s.rr(4, 52, 22, 76, 8, MADEIRA_ESC)
        s.rr(106, 52, 124, 76, 8, MADEIRA_ESC)
        s.rr(18, 36, 110, 92, 18, MADEIRA)
        s.rr(26, 42, 100, 54, 6, clarear(MADEIRA, 0.4), borda=False)
    t.girar(r, 32, 64, 64)
    return t


def moedor():
    t = Tela()
    t.rr(26, 94, 104, 122, 8, INOX_ESC)
    t.rr(34, 58, 96, 98, 8, INOX)
    t.poly([(14, 14), (116, 14), (92, 62), (38, 62)], INOX)
    t.poly([(20, 18), (110, 18), (104, 30), (26, 30)], clarear(INOX, 0.5), borda=False)
    t.rr(8, 82, 36, 96, 5, INOX_ESC)
    t.linha([(96, 80), (120, 62)], 6, (90, 90, 100))
    t.ell(114, 52, 128, 68, VERMELHO) if False else t.ell(112, 52, 126, 66, VERMELHO)
    t.ell(48, 70, 62, 84, (232, 120, 110))
    t.ell(70, 70, 84, 84, (232, 120, 110))
    return t


def forno():
    t = Tela()
    t.rr(8, 14, 120, 116, 12, INOX)
    t.rr(8, 14, 120, 40, 12, INOX_ESC)
    for x, c in ((26, VERMELHO), (50, OURO), (74, VERDE)):
        t.ell(x - 7, 20, x + 7, 34, c)
    t.rr(22, 50, 106, 104, 8, (48, 56, 74))
    t.rr(28, 56, 100, 98, 5, (86, 130, 190))
    t.poly([(34, 94), (50, 60), (62, 60), (46, 94)], (170, 205, 245), borda=False)
    t.rr(30, 40, 98, 48, 4, (110, 118, 130))
    t.ell(40, 78, 56, 94, (232, 164, 70), borda=False)
    t.ell(66, 78, 86, 94, (232, 164, 70), borda=False)
    return t


def maquina():
    t = Tela()
    t.rr(20, 6, 108, 122, 12, VERMELHO)
    t.rr(28, 14, 100, 38, 6, BRANCO)
    t.ell(36, 18, 52, 34, VERDE) if False else None
    t.rr(34, 20, 94, 32, 4, (226, 60, 50), borda=False)
    for i, c in enumerate((VERDE, OURO, AZUL)):
        t.ell(32 + i * 22, 46, 50 + i * 22, 64, c)
    t.rr(40, 74, 88, 84, 4, (60, 40, 40))
    t.rr(34, 90, 94, 118, 6, (70, 74, 84))
    t.poly([(46, 92), (82, 92), (78, 114), (50, 114)], (36, 38, 46), borda=False)
    t.poly([(52, 96), (76, 96), (74, 108), (54, 108)], BRANCO, borda=False)
    return t


ORDEM = [trigo, milho, pasto, mesa, seta, ficha,
         equipe, check, xis, sapato, megafone, etiqueta,
         vassoura, bandeja, chefe, chapeu, frigideira, coroa,
         pessoa, copo, rolo, moedor, forno, maquina]

if __name__ == "__main__":
    raiz = os.path.join(os.path.dirname(__file__), "..", "arte", "originais")
    folha = Image.new("RGBA", (128 * 6, 128 * 4), (0, 0, 0, 0))
    for i, f in enumerate(ORDEM):
        folha.alpha_composite(f().pronto(), ((i % 6) * 128, (i // 6) * 128))
    destino = os.path.join(raiz, "icones-hud2.png")
    folha.save(destino)
    # prévia em fundo escuro, para conferir
    fundo = Image.new("RGBA", folha.size, (24, 32, 40, 255))
    fundo.alpha_composite(folha)
    fundo.convert("RGB").save(os.path.join(raiz, "icones-hud2-previa.png"))
    print("ok", destino)
