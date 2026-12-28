// Gera o código Luau que compara TODOS os scripts de src/ com os do Studio (mostra só as diferenças).
// Uso: node ferramentas/conferir-tudo.js > /tmp/c.luau  (cole o resultado em execute_luau, modo Edit)
//      node ferramentas/conferir-tudo.js arquivo1 arquivo2   (só estes)
const fs = require("fs"), path = require("path");
const raiz = path.join(__dirname, "..", "src");
const hash = f => { const s = fs.readFileSync(f, "utf8").replace(/^\uFEFF/, "").replace(/\r\n/g, "\n").replace(/\s+$/, ""); let h = 0; for (const b of Buffer.from(s, "utf8")) h = (h * 31 + b) % 1000000007; return [h, Buffer.byteLength(s)]; };
const andar = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? andar(path.join(d, e.name)) : [path.join(d, e.name)]);
let arq = process.argv.slice(2).map(a => path.resolve(a));
if (!arq.length) arq = andar(raiz).filter(f => f.endsWith(".luau"));
const linhas = arq.map(f => { const r = path.relative(raiz, f).replace(/\\/g, "/").replace(/\.(client|server)?\.?luau$/, "").replace(/\.luau$/, ""); const [h, n] = hash(f); return `\t{"${r}", ${h}, ${n}},`; });
console.log(`local esperado = {\n${linhas.join("\n")}\n}
local function achar(caminho)
	local no = game
	for parte in string.gmatch(caminho, "[^/]+") do
		no = no and (no:FindFirstChild(parte) or (no == game and game:GetService(parte) or nil))
	end
	return no
end
local ruim = {}
for _, e in esperado do
	local s = achar(e[1])
	if not s or not s:IsA("LuaSourceContainer") then
		table.insert(ruim, e[1] .. " FALTA")
	else
		local t = s.Source:gsub("\\r\\n", "\\n"):gsub("%s+$", "")
		local h = 0
		for i = 1, #t do h = (h * 31 + string.byte(t, i)) % 1000000007 end
		if h ~= e[2] or #t ~= e[3] then table.insert(ruim, e[1] .. " " .. h .. "/" .. e[2]) end
	end
end
return #ruim == 0 and "tudo igual" or table.concat(ruim, "\\n")`);
