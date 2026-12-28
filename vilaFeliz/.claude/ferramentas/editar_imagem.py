"""Edita uma imagem pronta com IA (uso exclusivo do agente geradorImagem). Cloudflare, FLUX.2: mantem os personagens e muda so o pedido.

Uso:
  python -I editar_imagem.py <nome> <imagem.png> "<pedido em ingles>" [--variantes 4] [--modelo klein|dev] [--outra referencia.png]

Saida: arte/imagens/editadas/<nome>_vN.png (1024 x 1024). Registro em arte/registro.jsonl.
As imagens de entrada sao reduzidas para 504 px (limite do modelo). Chave e conta: as mesmas de gerar_imagem.py, fora do projeto.
"""
import argparse, base64, io, json, random, sys, time, urllib.error, urllib.request, uuid
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gerar_imagem import ARTE, RAIZ, ler_segredo, registrar
from PIL import Image

MODELOS = {"klein": "@cf/black-forest-labs/flux-2-klein-9b", "dev": "@cf/black-forest-labs/flux-2-dev"}


def editar(modelo, prompt, imagens, lado, seed):
    conta, chave = ler_segredo("cloudflare_account"), ler_segredo("cloudflare_token")
    campos = {"prompt": prompt, "width": lado, "height": lado, "seed": seed}
    if modelo == "dev":
        campos["steps"] = 25
    div = uuid.uuid4().hex
    corpo = io.BytesIO()
    for k, v in campos.items():
        corpo.write(f'--{div}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode())
    for i, p in enumerate(imagens):
        b = io.BytesIO()
        Image.open(p).convert("RGB").resize((504, 504), Image.LANCZOS).save(b, "PNG")
        corpo.write(f'--{div}\r\nContent-Disposition: form-data; name="input_image_{i}"; filename="{i}.png"\r\nContent-Type: image/png\r\n\r\n'.encode())
        corpo.write(b.getvalue() + b"\r\n")
    corpo.write(f"--{div}--\r\n".encode())
    url = f"https://api.cloudflare.com/client/v4/accounts/{conta}/ai/run/{MODELOS[modelo]}"
    for tentativa in range(3):
        req = urllib.request.Request(url, data=corpo.getvalue(), method="POST",
                                     headers={"Authorization": f"Bearer {chave}", "Content-Type": f"multipart/form-data; boundary={div}"})
        try:
            with urllib.request.urlopen(req, timeout=240) as r:
                return base64.b64decode(json.loads(r.read())["result"]["image"])
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:400]
            if e.code in (429, 500, 502, 503) and tentativa < 2:
                time.sleep(6 * (tentativa + 1))
                continue
            sys.exit(f"ERRO Cloudflare {e.code}: {msg}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("nome"); ap.add_argument("imagem"); ap.add_argument("prompt")
    ap.add_argument("--variantes", type=int, default=1)
    ap.add_argument("--modelo", choices=list(MODELOS), default="klein")
    ap.add_argument("--outra", action="append", default=[])
    ap.add_argument("--lado", type=int, default=1024)
    a = ap.parse_args()
    pasta = ARTE / "imagens" / "editadas"
    pasta.mkdir(parents=True, exist_ok=True)
    for v in range(a.variantes):
        seed = random.randint(1, 2_000_000_000)
        dados = editar(a.modelo, a.prompt, [a.imagem, *a.outra], a.lado, seed)
        destino = pasta / f"{a.nome}_v{v + 1}.png"
        Image.open(io.BytesIO(dados)).convert("RGB").save(destino)
        registrar(modo="editar", nome=destino.stem, prompt=a.prompt, modelo=MODELOS[a.modelo], seed=seed, entrada=a.imagem, arquivo=str(destino.relative_to(RAIZ)))
        print(destino)


if __name__ == "__main__":
    main()
