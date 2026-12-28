-- Confere o relógio do dia: lune run ferramentas/testar-relogio.luau
local fs, luau = require("@lune/fs"), require("@lune/luau")
local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."
local R = luau.load(fs.readFile(`{RAIZ}/src/ReplicatedStorage/Compartilhado/Relogio.luau`))()

local n = 0
local function confere(ok, o)
	n += 1
	assert(ok, o)
end
for h, texto in { [0] = "12:00am", [1] = "01:00am", [5] = "05:00am", [11] = "11:00am", [12] = "12:00pm", [13] = "01:00pm", [20] = "08:00pm", [23] = "11:00pm" } do
	confere(R.texto(h) == texto and R.texto(h + 0.99) == texto, `hora {h}: {R.texto(h)}`)
end
confere(math.abs((R.hora(1e9 + 120) - R.hora(1e9)) % 24 - 12) < 1e-6, "2 minutos não deram 12 horas")
local antes, voltas = nil, 0
for s = 0, 2400 do -- um dia inteiro, de décimo em décimo de segundo
	local h = R.hora(s / 10)
	confere(R.noite(h) == (h >= 20 or h < 5), "noite na hora errada")
	confere((R.escuridao(h) == 1) == (h >= 20 or h <= 5), `escuridão errada às {h}`)
	local sol = R.sol(h)
	-- das 8pm às 5am o sol fica escondido; das 7am às 7pm ele aparece
	confere(if R.noite(h) then sol > 18 or sol < 6 else h < 7 or h > 19 or (sol > 6 and sol < 18), `sol errado às {h}: {sol}`)
	if antes then
		local passo = (sol - antes) % 24
		confere(passo >= 0 and passo < 0.02, `o sol pulou às {h}: {passo}`)
	end
	antes = sol
end
print(`{n} conferências, 0 erros`)
