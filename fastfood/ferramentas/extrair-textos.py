"""Lista os textos em português escritos no código (src/), um por linha, para traduzir.
Uso: python ferramentas/extrair-textos.py   -> ferramentas/textos-para-traduzir.csv
Colunas: pt;en;arquivo:linha (a coluna en fica vazia: é o que o dono preenche)."""
import re, csv, pathlib
raiz = pathlib.Path(__file__).resolve().parents[1]
ACENTO = re.compile(r"[À-ÿ]")
ESTR = re.compile(r'"((?:[^"\\\n]|\\.)*)"|`((?:[^`\\\n]|\\.)*)`')
achados = {}
for f in sorted((raiz / "src").rglob("*.luau")):
    if f.name in ("TextosEn.luau", "Textos.luau", "Traducao.luau"):
        continue
    for n, linha in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
        if linha.lstrip().startswith("--"):
            continue
        for m in ESTR.finditer(linha):
            s = m.group(1) if m.group(1) is not None else m.group(2)
            if len(s) < 3 or "rbxasset" in s or s.startswith(("http", ".", "_")):
                continue
            tem_espaco = " " in s.strip()
            if not (ACENTO.search(s) or (tem_espaco and re.search(r"[A-Za-zÀ-ÿ]{3,} [A-Za-zÀ-ÿ]{2,}", s))):
                continue
            if re.fullmatch(r"[\w./:]+", s) and not ACENTO.search(s):
                continue
            achados.setdefault(s, []).append(f"{f.relative_to(raiz / 'src').as_posix()}:{n}")
saida = raiz / "ferramentas" / "textos-para-traduzir.csv"
with open(saida, "w", encoding="utf-8-sig", newline="") as fp:
    w = csv.writer(fp, delimiter=";")
    w.writerow(["pt", "en", "onde"])
    for s, onde in achados.items():
        w.writerow([s, "", " ".join(onde[:3])])
print(len(achados), "textos em", saida)
