"""Gerador de imagens do Último Hambúrguer (uso exclusivo do agente geradorImagem).

Gera uma imagem na Cloudflare Workers AI com o ESTILO fixo do jogo, tira o fundo,
centraliza e salva PNG transparente. Registra tudo em arte/registro.jsonl.

Uso:
  python -I gerar_imagem.py icone   <nome> "<assunto em inglês>" [--seed N] [--variantes 4]
  python -I gerar_imagem.py livre   <nome> "<prompt completo em inglês>" [--seed N] [--lado 1024]
  python -I gerar_imagem.py recortar <arquivo.png>        (só refaz o recorte de um arquivo já gerado)

Chave e conta ficam FORA do projeto: ~/.vilafeliz/cloudflare_token e ~/.vilafeliz/cloudflare_account
"""
import argparse, base64, json, random, sys, time, urllib.request, urllib.error
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]          # pasta do projeto
ARTE = RAIZ / "arte"
SEGREDOS = Path.home() / ".vilafeliz"
MODELO = "@cf/black-forest-labs/flux-1-schnell"
PASSOS = 8                                          # máximo do schnell; mais passos = mais capricho

# ===== ESTILO FIXO: não mudar sem decisão do agente principal (registrar em CLAUDE.md) =====
ESTILO_ICONE = (
    "a single {assunto}, game icon for a cooperative burger restaurant tycoon game, "
    "glossy 3D cartoon style, soft rounded chunky shapes, rich warm saturated colors, "
    "smooth soft shading with a gentle highlight on the top left, thick clean dark outline, "
    "centered, front three-quarter view, fills most of the frame, "
    "isolated on a plain flat solid pure {cor_nome} ({cor_hex}) background, no shadow on the ground, "
    "no text, no letters, no numbers, no logo, no watermark, no border"
)
TAMANHO_ICONE = 512        # tamanho final do PNG do ícone (o Roblox reduz sozinho)
MARGEM_ICONE = 0.06        # folga em volta do desenho (fração do lado)

# Cores de fundo para o recorte: cada imagem usa uma que NÃO aparece no desenho.
# (nome em inglês para o prompt, hex, tom aproximado 0-360, palavras do assunto que têm esse tom)
CORES_FUNDO = [
    ("magenta", "#FF00FF", 300, ("strawberry", "pink", "berry", "grape", "candy", "ham", "flower")),
    ("cyan", "#00FFFF", 180, ("water", "ice", "snow", "milk", "freezer", "fridge", "refrigerator", "blue", "bottle", "glass", "soda")),
    ("lime green", "#00FF00", 120, ("grass", "lettuce", "leaf", "plant", "tree", "green", "pickle", "cucumber", "farm", "field", "corn", "wheat", "cow")),
    ("blue", "#0000FF", 240, ("blue", "uniform", "jeans", "ice", "water", "sky")),
]


def escolher_cor(nome, assunto):
    """Escolhe a cor de fundo: a primeira (girando por nome) sem palavra do assunto parecida."""
    s = assunto.lower()
    livres = [c for c in CORES_FUNDO if not any(p in s for p in c[3])] or CORES_FUNDO
    return livres[sum(map(ord, nome)) % len(livres)]


def hue(r, g, b):
    import colorsys
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return h * 360, s, v


def cor_aparece_no_desenho(img, tom, limite=0.015):
    """True se uma parte grande do desenho (fora do fundo) tem o tom da cor de fundo."""
    img = img.convert("RGBA")
    px = img.getdata()
    total = igual = 0
    for r, g, b, a in px:
        if a < 250:
            continue
        total += 1
        h, s, v = hue(r, g, b)
        if s > 0.45 and v > 0.35 and min(abs(h - tom), 360 - abs(h - tom)) < 25:
            igual += 1
    return total > 0 and igual / total > limite


def ler_segredo(nome):
    p = SEGREDOS / nome
    if not p.exists():
        sys.exit(f"FALTA {p}: peça ao agente principal (ele pede ao usuário).")
    return p.read_text(encoding="utf8").strip()


def gerar(prompt, seed, passos=PASSOS):
    conta, chave = ler_segredo("cloudflare_account"), ler_segredo("cloudflare_token")
    url = f"https://api.cloudflare.com/client/v4/accounts/{conta}/ai/run/{MODELO}"
    # o flux-1-schnell da Cloudflare não aceita "seed" (erro 400): cada chamada já sai diferente
    corpo = json.dumps({"prompt": prompt, "steps": passos}).encode()
    for tentativa in range(3):
        req = urllib.request.Request(url, data=corpo, method="POST",
                                     headers={"Authorization": f"Bearer {chave}", "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                dados = json.loads(r.read())
            return base64.b64decode(dados["result"]["image"])
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:400]
            if e.code in (429, 500, 502, 503) and tentativa < 2:
                time.sleep(5 * (tentativa + 1))
                continue
            sys.exit(f"ERRO Cloudflare {e.code}: {msg}")


def so_pedacos_grandes(mascara, minimo=0.25, folga=15):
    """Joga fora pedaços soltos pequenos (sombra solta no chão, faíscas): fica só o que tem
    pelo menos `minimo` da área do maior pedaço. Pedaços a menos de `folga` px contam como juntos."""
    w, h = mascara.size
    grosso = mascara.filter(ImageFilter.MaxFilter(folga))
    g = grosso.tobytes()
    rot = [0] * (w * h)
    areas = [0]
    for i0 in range(w * h):
        if not g[i0] or rot[i0]:
            continue
        n = len(areas)
        areas.append(0)
        pilha = [i0]
        rot[i0] = n
        while pilha:
            i = pilha.pop()
            areas[n] += 1
            x = i % w
            for j in ((i - 1) if x > 0 else -1, (i + 1) if x < w - 1 else -1, i - w, i + w):
                if 0 <= j < w * h and g[j] and not rot[j]:
                    rot[j] = n
                    pilha.append(j)
    if len(areas) <= 2:
        return mascara
    limite = max(areas) * minimo
    bom = {n for n, a in enumerate(areas) if n and a >= limite}
    m = mascara.tobytes()
    return Image.frombytes("L", (w, h), bytes(m[i] if rot[i] in bom else 0 for i in range(w * h)))


def tirar_fundo(img, tolerancia=34):
    """Apaga o fundo claro ligado às bordas (inundação), sem furar o branco de dentro do desenho."""
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()
    # cor do fundo = média dos cantos
    cantos = [px[0, 0], px[w - 1, 0], px[0, h - 1], px[w - 1, h - 1]]
    fr, fg, fb = (sum(c[i] for c in cantos) // 4 for i in range(3))

    def parecido(c):
        return abs(c[0] - fr) + abs(c[1] - fg) + abs(c[2] - fb) <= tolerancia * 3

    fundo = bytearray(w * h)
    pilha = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    while pilha:
        x, y = pilha.pop()
        i = y * w + x
        if fundo[i] or not parecido(px[x, y]):
            continue
        fundo[i] = 1
        if x > 0: pilha.append((x - 1, y))
        if x < w - 1: pilha.append((x + 1, y))
        if y > 0: pilha.append((x, y - 1))
        if y < h - 1: pilha.append((x, y + 1))
    mascara = Image.frombytes("L", (w, h), bytes(0 if f else 255 for f in fundo))
    mascara = so_pedacos_grandes(mascara)
    # borda macia: encolhe 1 px (tira o halo branco) e suaviza
    dentro = mascara.filter(ImageFilter.MinFilter(3))
    borda = ImageChops.subtract(mascara.filter(ImageFilter.MaxFilter(5)), mascara.filter(ImageFilter.MinFilter(5)))
    mascara = dentro.filter(ImageFilter.GaussianBlur(0.8))
    # tira a cor do fundo misturada na beirada: na faixa da borda, usa a média dos vizinhos de dentro
    interior = mascara.filter(ImageFilter.MinFilter(7)).tobytes()
    bd = borda.tobytes()
    copia = img.copy()
    orig = copia.load()
    for i in range(w * h):
        if bd[i]:
            x, y = i % w, i // w
            sr = sg = sb = n = 0
            for yy in range(max(0, y - 4), min(h, y + 5)):
                for xx in range(max(0, x - 4), min(w, x + 5)):
                    if interior[yy * w + xx]:
                        r, g, b, _ = orig[xx, yy]
                        sr += r; sg += g; sb += b; n += 1
            if n:
                px[x, y] = (sr // n, sg // n, sb // n, px[x, y][3])
    img.putalpha(mascara)
    return img


def enquadrar(img, lado, margem):
    caixa = img.getbbox()
    if not caixa:
        sys.exit("ERRO: a imagem ficou vazia depois de tirar o fundo.")
    img = img.crop(caixa)
    util = int(lado * (1 - 2 * margem))
    escala = util / max(img.size)
    img = img.resize((max(1, round(img.width * escala)), max(1, round(img.height * escala))), Image.LANCZOS)
    tela = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    tela.paste(img, ((lado - img.width) // 2, (lado - img.height) // 2), img)
    return tela


def registrar(**d):
    ARTE.mkdir(exist_ok=True)
    d["quando"] = datetime.now().isoformat(timespec="seconds")
    with open(ARTE / "registro.jsonl", "a", encoding="utf8") as f:
        f.write(json.dumps(d, ensure_ascii=False) + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("modo", choices=["icone", "livre", "recortar"])
    ap.add_argument("nome")
    ap.add_argument("texto", nargs="?")
    ap.add_argument("--seed", type=int)
    ap.add_argument("--variantes", type=int, default=1)
    ap.add_argument("--lado", type=int, default=1024)
    a = ap.parse_args()

    if a.modo == "recortar":
        p = Path(a.nome)
        final = enquadrar(tirar_fundo(Image.open(p)), TAMANHO_ICONE, MARGEM_ICONE)
        destino = p.with_name(p.stem.replace("_bruto", "") + ".png")
        final.save(destino)
        print(destino)
        return

    if not a.texto:
        sys.exit("Falta o texto (assunto ou prompt).")
    pasta = ARTE / ("icones" if a.modo == "icone" else "imagens")
    (pasta / "brutos").mkdir(parents=True, exist_ok=True)
    for v in range(a.variantes):
        seed = a.seed if (a.seed is not None and a.variantes == 1) else random.randint(1, 2_000_000_000)
        sufixo = "" if a.variantes == 1 else f"_v{v + 1}"
        bruto = pasta / "brutos" / f"{a.nome}{sufixo}_bruto.jpg"
        prompt = a.texto
        if a.modo == "icone":
            # uma cor de fundo por imagem, que não aparece no desenho; se aparecer, tenta outra
            cor = escolher_cor(a.nome + sufixo, a.texto)
            for tentativa in range(2):
                prompt = ESTILO_ICONE.format(assunto=a.texto, cor_nome=cor[0], cor_hex=cor[1])
                dados = gerar(prompt, seed)
                bruto.write_bytes(dados)
                recortada = tirar_fundo(Image.open(bruto))
                if not cor_aparece_no_desenho(recortada, cor[2]) or tentativa == 1:
                    break
                print(f"AVISO: o desenho tem a cor {cor[0]}; refazendo com outra cor de fundo")
                cor = [c for c in CORES_FUNDO if c is not cor and c[2] != cor[2]][0]
            final = enquadrar(recortada, TAMANHO_ICONE, MARGEM_ICONE)
            destino = pasta / f"{a.nome}{sufixo}.png"
            final.save(destino)
        else:
            dados = gerar(prompt, seed)
            bruto.write_bytes(dados)
            destino = bruto
        registrar(modo=a.modo, nome=a.nome + sufixo, assunto=a.texto, prompt=prompt, modelo=MODELO, passos=PASSOS,
                  seed=seed, arquivo=str(destino.relative_to(RAIZ)))
        print(destino)


if __name__ == "__main__":
    main()
