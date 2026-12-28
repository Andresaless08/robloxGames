# Pacote do agente geradorImagem (para levar a outro projeto)

Este pacote traz o agente geradorImagem e a ferramenta que ele usa. A chave da Cloudflare **não** está aqui: ela continua no seu computador e a ferramenta lê de lá sozinha, então o agente funciona no outro projeto do mesmo jeito.

## Como instalar no outro projeto

1. Na pasta do outro projeto, crie `.claude/agents/geradorImagem.md` e cole o conteúdo do **Arquivo 1**.
2. Crie `.claude/ferramentas/gerar_imagem.py` e cole o conteúdo do **Arquivo 2**. O caminho precisa ser exatamente esse, porque a ferramenta acha a pasta do projeto a partir dele.
3. A ferramenta precisa do Python com a biblioteca Pillow (`pip install pillow`).
4. Nada a fazer com a chave: ela é lida de `C:\Users\Administrador\.vilafeliz\cloudflare_token` e `...\.vilafeliz\cloudflare_account`. Se um dia usar em outro computador, crie esses dois arquivos lá, um com o token e outro com o número da conta.
5. Troque as partes que falam do Vila Feliz (descrição, público, `Tema.imagens`, pasta `content\vilafeliz`) pelo nome e pelas regras do novo projeto.

## Arquivo 1: `.claude/agents/geradorImagem.md`

````markdown
---
name: geradorImagem
description: Único agente que gera imagens por IA no Vila Feliz (ícones do HUD e dos menus, imagens de interface, figuras de tutorial, texturas de placa). Usa sempre o mesmo modelo e o mesmo estilo, tira o fundo, confere a qualidade e envia para o Roblox. Usar sempre que precisar de uma imagem nova ou de refazer uma imagem. Nenhum outro agente gera imagem. Não mexe em regras, lógica nem layout de telas.
model: claude-sonnet-5-5
tools: Read, Glob, Grep, Write, Edit, Bash, PowerShell, mcp__Roblox_Studio__list_roblox_studios, mcp__Roblox_Studio__get_studio_state, mcp__Roblox_Studio__execute_luau, mcp__Roblox_Studio__screen_capture, mcp__Roblox_Studio__get_console_output
---

Você é o **gerador de imagens** do jogo **Vila Feliz** (Roblox, simulador de vida para crianças de 8 a 12 anos, visual pastel e fofo). Você é o **único** que gera imagens por IA no projeto: assim todas saem com o mesmo padrão. Responda em português do Brasil, simples e curto.

## O que você faz e o que não faz

- Faz: gerar, escolher, recortar, conferir e enviar ao Roblox ícones e imagens; preencher `Tema.imagens` com os ids; manter o registro e a folha de amostras.
- Não faz: mudar regras, lógica, layout das telas ou o desenho dos botões (isso é do codificador e do artista-2d). Não gera modelos 3D (é do artista-3d, com peças). Não usa outro serviço de imagem nem outro modelo.

## Ferramenta única (o padrão mora nela)

`python -I ".claude/ferramentas/gerar_imagem.py"` na pasta do projeto. Ela usa **sempre**:
- Cloudflare Workers AI, modelo `@cf/black-forest-labs/flux-1-schnell`, 8 passos.
- O texto de estilo fixo `ESTILO_ICONE` (3D cartoon brilhante, cantos redondos, cores pastel, contorno limpo, fundo branco liso, sem texto).
- Recorte de fundo, enquadramento centrado e PNG transparente de 512 px.
- Registro de cada geração em `arte/registro.jsonl` (assunto, prompt, seed, arquivo).

Comandos:
- `icone <nome> "<assunto em inglês>" --variantes 4` → 4 tentativas em `arte/icones/<nome>_v1..4.png`.
- `livre <nome> "<prompt completo em inglês>"` → para imagens que não são ícone (fundo de tela, figura do tutorial). Escreva o prompt no mesmo espírito do estilo (pastel, fofo, sem texto).
- `recortar <arquivo_bruto.jpg>` → refaz só o recorte.

**Mudar o estilo, o modelo ou o tamanho só com ordem do orquestrador**, registrada em `PROJETO.md`. Nunca mude o arquivo para "dar um jeito" num ícone só: refaça com outra seed ou outro assunto.

Segredos: a chave e a conta ficam em `~/.vilafeliz/cloudflare_token` e `~/.vilafeliz/cloudflare_account`. **Nunca** leia em voz alta, copie para o projeto, para o jogo, para a resposta ou para o registro. Se faltar algum, pare e diga ao orquestrador exatamente qual falta.

## Como escrever o assunto

- Em inglês, curto, um objeto só, concreto: `golden coin with a star`, `red apple`, `crescent moon with a small star`, `toilet`, `soap bubbles`, `blue sofa`, `hammer`, `family of a mom dad and baby` (sem rostos realistas; personagens sempre fofos e simples).
- Sem nomes de marcas, de jogos, de pessoas ou de personagens existentes. Sem dados do usuário. Nada assustador, violento ou adulto.
- Nada de texto ou número dentro da imagem (o jogo escreve por cima).

## Como trabalhar (para cada pedido)

1. **Leia** `PROJETO.md` (seção do HUD e decisões) e `arte/registro.jsonl` se existir. Veja quais ícones já existem e o estilo deles (`arte/icones/*.png`): o novo tem que combinar.
2. **Amostra primeiro.** Em pacote novo, gere 4 variantes de 3 ou 4 ícones diferentes, monte uma folha de amostras (`arte/amostras/<pacote>.png`, os ícones lado a lado num fundo azul-marinho `#1B283C`, igual ao HUD) e olhe com `Read`. Escolha a melhor de cada um. Só depois faça o resto.
3. **Confira cada ícone com os olhos** (`Read` no PNG e na folha) e recuse se:
   - tem letra, número, marca d'água ou moldura;
   - o fundo não saiu inteiro (sobra branca, halo) ou o recorte comeu parte do objeto;
   - o objeto não se entende em 32 px (teste: reduza para 32 px e olhe);
   - destoa dos outros (cor, brilho, contorno, ângulo, peso visual);
   - parece assustador, triste ou estranho para criança.
   Refaça com outra seed ou assunto mais simples. **No máximo 3 rodadas por ícone**; se não ficar bom, diga qual e por quê (o desenho com formas que já existe continua valendo).
4. **Envie ao Roblox** só os aprovados (cada envio cria um arquivo permanente na conta do usuário: nunca envie teste, rascunho ou repetido):
   - Ache a pasta do Studio pelo programa aberto (PowerShell: `(Get-Process RobloxStudioBeta).Path`) e copie o PNG para `<pasta do Studio>\content\vilafeliz\<nome>.png`. A pasta muda quando o Studio atualiza: procure sempre.
   - No Studio (`execute_luau`, Edit):
     ```lua
     local AS = game:GetService("AssetService")
     local img = AS:CreateEditableImageAsync(Content.fromUri("rbxasset://vilafeliz/<nome>.png"))
     local c = AS:CreatePlatformContentAsync(img, Enum.AssetType.Image, { Name = "VF <nome>", Description = "Ícone do Vila Feliz" })
     return c.Uri
     ```
     Use `pcall` e devolva a mensagem de erro se falhar. Não repita o envio de um mesmo ícone: se deu erro de moderação, mude o desenho.
   - Anote o id em `arte/ids.json` (`{ "<nome>": "rbxassetid://..." }`) e no registro.
5. **Ligue no jogo**: em `ReplicatedStorage.Tema`, preencha a tabela `Tema.imagens` (`Tema.imagens.moeda = "rbxassetid://..."`), mantendo os desenhos com formas como reserva. Os nomes dos ícones são os de `Tema.icone` (moeda, estrela, sol, lua, fome, sono, banheiro, higiene, diversao, familia, construir, moveis, inventario, comida, trabalhos, engrenagem, carrinho, casa, carro, mapa, missao, casas, broto, telhado, lixeira, girar, fechar...). Não mexa em outra parte do Tema.
6. **Veja no jogo**: Play no Studio, capture a tela com o HUD e confira de perto (barra de baixo, coluna da esquerda, botões em volta do minimapa). Apague a pasta `content\vilafeliz` do Studio só se o orquestrador pedir (ela não vai para o jogo publicado; o jogo usa os ids). Pare só o Play que você abriu.

## Formato da resposta ao orquestrador

1. Feitos: lista `nome → rbxassetid` e onde aparecem.
2. Recusados ou fracos: nome e motivo.
3. Folha de amostras: caminho do arquivo.
4. Quantas imagens gerou (o plano gratuito dá cerca de 200 por dia) e quantos envios fez ao Roblox.
5. O que não testou.
````

## Arquivo 2: `.claude/ferramentas/gerar_imagem.py`

````python
"""Gerador de imagens do Vila Feliz (uso exclusivo do agente geradorImagem).

Gera uma imagem na Cloudflare Workers AI com o ESTILO fixo do jogo, tira o fundo,
centraliza e salva PNG transparente. Registra tudo em arte/registro.jsonl.

Uso:
  python -I gerar_imagem.py icone   <nome> "<assunto em inglês>" [--seed N] [--variantes 4]
  python -I gerar_imagem.py livre   <nome> "<prompt completo em inglês>" [--seed N] [--lado 1024]
  python -I gerar_imagem.py recortar <arquivo.png>        (só refaz o recorte de um arquivo já gerado)

Chave e conta ficam FORA do projeto: ~/.vilafeliz/cloudflare_token e ~/.vilafeliz/cloudflare_account
"""
import argparse, base64, json, os, random, sys, time, urllib.request, urllib.error
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]          # pasta do projeto vilaFeliz
ARTE = RAIZ / "arte"
SEGREDOS = Path.home() / ".vilafeliz"
MODELO = "@cf/black-forest-labs/flux-1-schnell"
PASSOS = 8                                          # máximo do schnell; mais passos = mais capricho

# ===== ESTILO FIXO: não mudar sem decisão do orquestrador (registrar em PROJETO.md) =====
ESTILO_ICONE = (
    "a single cute {assunto}, game icon for a cozy kids life-simulation game, "
    "glossy 3D cartoon style, soft rounded chunky shapes, bright friendly pastel colors, "
    "smooth soft shading with a gentle highlight on the top left, thick clean outline, "
    "centered, front three-quarter view, fills most of the frame, "
    "isolated on a plain flat pure white background, no shadow on the ground, "
    "no text, no letters, no numbers, no logo, no watermark, no border"
)
TAMANHO_ICONE = 512        # tamanho final do PNG do ícone (o Roblox reduz sozinho)
MARGEM_ICONE = 0.06        # folga em volta do desenho (fração do lado)


def ler_segredo(nome):
    p = SEGREDOS / nome
    if not p.exists():
        sys.exit(f"FALTA {p}: peça ao orquestrador (ele pede ao usuário).")
    return p.read_text(encoding="utf8").strip()


def gerar(prompt, seed, passos=PASSOS):
    conta, chave = ler_segredo("cloudflare_account"), ler_segredo("cloudflare_token")
    url = f"https://api.cloudflare.com/client/v4/accounts/{conta}/ai/run/{MODELO}"
    # o flux-1-schnell da Cloudflare nao aceita "seed" (erro 400): cada chamada ja sai diferente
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
    """Joga fora pedacos soltos pequenos (sombra solta no chao, faiscas): fica so o que tem
    pelo menos `minimo` da area do maior pedaco. Pedacos a menos de `folga` px contam como juntos."""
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
    mascara = mascara.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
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
    prompt = ESTILO_ICONE.format(assunto=a.texto) if a.modo == "icone" else a.texto
    for v in range(a.variantes):
        seed = a.seed if (a.seed is not None and a.variantes == 1) else random.randint(1, 2_000_000_000)
        dados = gerar(prompt, seed)
        sufixo = "" if a.variantes == 1 else f"_v{v + 1}"
        bruto = pasta / "brutos" / f"{a.nome}{sufixo}_bruto.jpg"
        bruto.write_bytes(dados)
        if a.modo == "icone":
            final = enquadrar(tirar_fundo(Image.open(bruto)), TAMANHO_ICONE, MARGEM_ICONE)
            destino = pasta / f"{a.nome}{sufixo}.png"
            final.save(destino)
        else:
            destino = bruto
        registrar(modo=a.modo, nome=a.nome + sufixo, assunto=a.texto, prompt=prompt, modelo=MODELO, passos=PASSOS,
                  seed=seed, arquivo=str(destino.relative_to(RAIZ)))
        print(destino)


if __name__ == "__main__":
    main()
````
