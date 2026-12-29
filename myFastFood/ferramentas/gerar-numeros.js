// Leva os numeros do simulador para o jogo. Rodar sempre que o simulador mudar:
//   node ferramentas/gerar-numeros.js [meus-numeros.json]
// O JSON opcional e o texto do botao "Copiar meus numeros" da pagina.
const fs = require("fs"), path = require("path");
const S = require("./simulador-nucleo.js");
const extra = process.argv[2] ? JSON.parse(fs.readFileSync(process.argv[2], "utf8")) : {};
const p = { ...S.PADRAO, ...extra };
const desconhecidas = Object.keys(extra).filter((k) => !(k in S.PADRAO));
if (desconhecidas.length) throw new Error("Numeros que o simulador nao conhece: " + desconhecidas.join(", "));
const r = S.simular(p);
if (r.erro) throw new Error(r.erro);
p.extras = S.lerExtras(p.extras);
p.decoracao = S.lerExtras(p.decoracao);
p.projeto = S.lerProjeto(p.projeto);
const lua = (v, t = "\t") => Array.isArray(v)
  ? (typeof v[0] === "object" ? "{\n" + v.map((x) => t + "\t" + lua(x, t + "\t") + ",\n").join("") + t + "}" : "{ " + v.join(", ") + " }")
  : typeof v === "object" ? "{ " + Object.entries(v).map(([k, x]) => k + " = " + lua(x)).join(", ") + " }"
  : typeof v === "string" ? JSON.stringify(v) : String(v);
const texto = "-- GERADO por ferramentas/gerar-numeros.js. Nao edite aqui: mude no simulador e gere de novo.\n"
  + "-- Tempo ate a fama 5.0 no simulador: " + r.horas.toFixed(1) + " h\nreturn table.freeze({\n"
  + Object.entries(p).map(([k, v]) => "\t" + k + " = " + lua(v) + ",\n").join("") + "})\n";
const destino = path.join(__dirname, "../src/ReplicatedStorage/Compartilhado/Numeros.luau");
fs.writeFileSync(destino, texto);
console.log("ok:", Object.keys(p).length, "numeros;", r.horas.toFixed(1), "h");
