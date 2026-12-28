"""Lê ferramentas/textos-para-traduzir.csv (colunas pt;en;onde) e gera
src/ReplicatedStorage/Compartilhado/TextosEn.luau com as linhas que têm inglês.
Uso: python ferramentas/gerar-textos.py"""
import csv, pathlib, re
raiz = pathlib.Path(__file__).resolve().parents[1]
entrada = raiz / "ferramentas" / "textos-para-traduzir.csv"
saida = raiz / "src" / "ReplicatedStorage" / "Compartilhado" / "TextosEn.luau"

def aspas(s: str) -> str:
    # o texto vem como está escrito no código (com \n e \" já escapados)
    s = s.replace("\r", "").replace("\n", "\\n")
    return '"' + re.sub(r'(?<!\\)"', r'\\"', s) + '"'

linhas, faltam = [], 0
with open(entrada, encoding="utf-8-sig", newline="") as fp:
    for r in csv.DictReader(fp, delimiter=";"):
        pt, en = r["pt"], (r["en"] or "")
        if not en.strip():
            faltam += 1
            continue
        linhas.append(f"\t[{aspas(pt)}] = {aspas(en)},")
saida.write_text(
    "-- GERADO por ferramentas/gerar-textos.py a partir de ferramentas/textos-para-traduzir.csv. Não editar aqui.\n"
    "return {\n" + "\n".join(linhas) + "\n}\n", encoding="utf-8")
print(f"{len(linhas)} traduzidos, {faltam} sem inglês ainda -> {saida}")
