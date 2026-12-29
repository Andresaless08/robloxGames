-- Simula o salão em várias plantas, sem abrir o Studio:  lune run ferramentas/testar-salao.luau
-- Para ir mais rápido, dá para rodar uma parte só: ... testar-salao.luau 3  (1 a 6 = plantas; 7 = obras)
-- Confere que ninguém atravessa parede nem móvel, que o dinheiro bate e que nada trava.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local AQUI = debug.info(1, "s"):gsub("\\", "/"):gsub('^%[string "', ""):gsub('"%]$', "")
local RAIZ = AQUI:match("^(.*)/ferramentas/[^/]*$") or "."
local prontos, pasta = {}, {}
function pasta:WaitForChild(nome)
	return if nome == "Compartilhado" then pasta else nome
end
local jogo = {}
function jogo:GetService()
	return pasta
end
local function carregar(nome)
	if not prontos[nome] then
		local onde = if nome == "Salao" then "ServerScriptService/Servidor" else "ReplicatedStorage/Compartilhado"
		prontos[nome] = luau.load(fs.readFile(`{RAIZ}/src/{onde}/{nome}.luau`), { debugName = nome, environment = {
			Vector3 = roblox.Vector3, CFrame = roblox.CFrame, warn = warn, game = jogo,
			script = { Parent = pasta }, require = carregar,
		} })()
	end
	return prontos[nome]
end
local Planta, Caminho, Salao, Numeros = carregar("Planta"), carregar("Caminho"), carregar("Salao"), carregar("Numeros")

local feitos, erros = 0, 0
local function confere(nome, certo, detalhe)
	feitos += 1
	if not certo then
		erros += 1
		if erros < 25 then
			print(`ERRO {nome}: {detalhe}`)
		end
	end
end

-- dentro de uma parede, ou de um móvel que não seja a mesa de quem senta
local function batendo(p, x, z): string?
	for chave, id in p.paredes do
		if not id:find("^door") then
			local a, b, giro = Planta.ondeParede(chave)
			local l, f = 2, 0.4
			if giro == 90 then
				l, f = f, l
			end
			if math.abs(x - a) < l + 0.3 and math.abs(z - b) < f + 0.3 then
				return "parede " .. chave
			end
		end
	end
	for uid, o in p.objetos do
		local x1, x2, z1, z2 = Planta.areaObjeto(o)
		local f = if o.id == "table" then -4.6 else 0.3 -- em volta do tampo estão as cadeiras
		if x > x1 - f and x < x2 + f and z > z1 - f and z < z2 + f then
			return `{o.id} {uid}`
		end
	end
	return nil
end

local function rodar(nome, p, minutos, fama, semente, mexer)
	local sorte = semente
	local function sorteio()
		sorte = (sorte * 16807) % 2147483647
		return sorte / 2147483647
	end
	local cenas, ganho, agora, maisGente = {}, 0, 1000, 0
	local naMao = 0 -- saiu do balcão e não voltou
	local xpTotal, saidas = 0, { feliz = 0, triste = 0, furioso = 0 }
	local s
	s = Salao.novo(p, Planta.semCaminho(p), fama, agora, {
		sorteio = sorteio,
		boneco = function()
			return 1
		end,
		pagar = function(v, _, _, xp)
			ganho += v
			xpTotal += xp
		end,
		-- aqui o balcão nunca acaba; a produção é testada em testar-cozinha.luau
		lanches = function()
			return 99
		end,
		pegar = function(n)
			naMao += n
			return n
		end,
		devolver = function(n)
			naMao -= n
		end,
		emitir = function(uid, cena)
			local antes = cenas[uid]
			if cena and saidas[cena.balao] and not (antes and antes.balao == cena.balao) then
				saidas[cena.balao] += 1
			end
			cenas[uid] = cena
		end,
	}, 1)
	local gasto, pior = os.clock(), 0
	for k = 1, minutos * 600 do
		agora += 0.1
		if mexer then
			mexer(k, p, s, agora)
		end
		local t = os.clock()
		s:passo(agora)
		pior = math.max(pior, os.clock() - t)
		local gente = 0
		for uid, cena in cenas do
			do
				gente += 1
				local x, z, _, _, andando = Caminho.em(cena.p, (agora - cena.t) * cena.vel)
				if x ~= x or z ~= z then
					confere(nome, false, "posição ruim de " .. uid)
				end
				if k % 3 == 0 and z > -60 and (andando or uid == "g") then
					local bate = batendo(p, x, z)
					confere(`{nome}: ninguém atravessa`, bate == nil, `{uid} em {math.floor(x * 10) / 10}, {math.floor(z * 10) / 10} dentro de {bate}`)
				end
			end
		end
		maisGente = math.max(maisGente, gente)
		-- cada mesa com um grupo só, e cada grupo com no máximo 4
		local mesas = {}
		for _, g in s.grupos do
			if g.mesa then
				confere(nome, not mesas[g.mesa], "dois grupos na mesa " .. g.mesa)
				mesas[g.mesa] = true
			end
			if g.estado == "pedindo" and g.espera then
				for _, q in g.pessoas do
					confere(`{nome}: todos mostram o humor`, q.cena.espera or q.cena.humor, q.uid)
				end
				confere(nome, agora - g.espera[1] < 420, "grupo esquecido na mesa")
			end
			for i, q in g.pessoas do -- só um do grupo vai ao caixa
				confere(`{nome}: amigos não entram na fila`, i == 1 or q.cena.balao == nil, q.uid)
			end
		end
		-- quem está parado na fila não fica em cima de outro
		for i = 2, #s.fila do
			local a, c = s.fila[i - 1].pessoas[1], s.fila[i].pessoas[1]
			if not a.chega and not c.chega and s.linha and i < 8 then
				local p1, p2 = a.cena.p[#a.cena.p], c.cena.p[#c.cena.p]
				confere(`{nome}: fila espaçada`, (p1[1] - p2[1]) ^ 2 + (p1[2] - p2[2]) ^ 2 > 1, `{i}: {p1[1]}, {p1[2]}`)
			end
		end
		confere(`{nome}: um por vez no caixa`, not s.fila[1] or not s.fila[2] or not s.fila[2].noCaixa, "dois no caixa")
	end
	-- ninguém vai embora por demora, e a fama combina com o humor
	if not mexer then
		confere(`{nome}: ninguém desiste`, s.semServir == 0, `{s.semServir} saíram sem comer`)
	end
	local cheio = s.servidos * s:xp("feliz")
	if saidas.furioso + saidas.triste == 0 then
		confere(`{nome}: todos felizes, fama inteira`, xpTotal == cheio, `{xpTotal} de {cheio}`)
	else
		confere(`{nome}: demora dá menos fama`, xpTotal < cheio, `{xpTotal} de {cheio}`)
	end
	confere(`{nome}: nenhum hambúrguer se perde`, naMao == s.servidos + s:nasBandejas(), `{naMao} saíram, {s.servidos} pagos, {s:nasBandejas()} na bandeja`)
	confere(`{nome}: dinheiro bate`, ganho == s.servidos * s:valor(), `{ganho} por {s.servidos} hambúrgueres`)
	local cenasDeGente = 0
	for uid in cenas do
		cenasDeGente += if uid:sub(1, 1) == "c" then 1 else 0
	end
	local pessoas = 0
	for _, g in s.grupos do
		for _, q in g.pessoas do
			pessoas += if s.pessoas[q.uid] then 1 else 0
		end
	end
	confere(`{nome}: ninguém ficou para trás`, cenasDeGente == pessoas, `{cenasDeGente} desenhados, {pessoas} no salão`)
	s:limpar()
	confere(`{nome}: limpou tudo`, next(cenas) == nil, "sobrou alguém")
	print(string.format("%-30s %3d servidos  %3d sem lugar  %d/%d/%d grupos feliz/triste/furioso  fama %d de %d  $%-5d até %2d pessoas  pior passo %.1f ms  total %.1f s", nome, s.servidos, s.semLugar, saidas.feliz, saidas.triste, saidas.furioso, xpTotal, cheio, ganho, maisGente, pior * 1000, os.clock() - gasto))
	return s
end

local function sala(p, i1, i2, j1, j2, porta)
	for i = i1, i2 do
		p.paredes[`h:{i}:{j1}`] = if i == porta then "door_brick" else "wall_brick"
		p.paredes[`h:{i}:{j2 + 1}`] = "wall_brick"
	end
	for j = j1, j2 do
		p.paredes[`v:{i1}:{j}`], p.paredes[`v:{i2 + 1}:{j}`] = "wall_brick", "wall_brick"
	end
end
local function mesas(p, lista)
	for _, q in lista do
		local o = { id = "table", x = q[1], z = q[2], giro = q[3] or 0 }
		assert(Planta.problemaObjeto(p, o) == nil, `mesa do teste em lugar ruim: {q[1]}, {q[2]} {Planta.problemaObjeto(p, o)}`)
		Planta.por(p, "table", o.x, o.z, o.giro)
	end
end

local plantas = {
	function() -- 1. a lanchonete do começo
		return Planta.inicial()
	end,
	function() -- 2. com mais mesas do lado de fora
		local p = Planta.inicial()
		mesas(p, { { -42, -10 }, { -30, 2, 90 } })
		return p
	end,
	function() -- 3. duas salas; as mesas ficam na segunda, e a cozinha no fundo
		local p = Planta.nova()
		sala(p, 8, 14, 3, 9, 11)
		sala(p, 15, 22, 3, 12, nil)
		for j = 3, 9 do
			p.paredes[`v:15:{j}`] = if j == 6 then "door_cream" else "wall_cream"
		end
		mesas(p, { { 10, -42 }, { 22, -42 }, { 10, -26, 90 }, { 22, -26 } })
		Planta.por(p, "assembly", -20, -22, 180)
		Planta.por(p, "checkout", -18, -34, 0)
		return p
	end,
	function() -- 4. sem parede nenhuma, tudo solto
		local p = Planta.nova()
		Planta.por(p, "assembly", 0, 42, 0)
		Planta.por(p, "checkout", -10, -30, 0)
		mesas(p, { { -50, -50 }, { 50, -50 }, { -50, 50 }, { 50, 50 }, { 2, 2 } })
		return p
	end,
	function() -- 5. labirinto: corredores em zigue-zague até as mesas
		local p = Planta.nova()
		for i = 0, 29 do
			if i > 2 then
				p.paredes[`h:{i}:4`] = "wall_brick"
			end
			if i < 27 then
				p.paredes[`h:{i}:8`] = "wall_brick"
			end
			if i > 2 then
				p.paredes[`h:{i}:12`] = "wall_brick"
			end
		end
		Planta.por(p, "assembly", 20, 6, 0)
		Planta.por(p, "checkout", -42, -2, 0)
		mesas(p, { { 2, 6 }, { -18, 6 }, { 2, 22 } })
		return p
	end,
	function() -- 6. salão cheio: 10 mesas apertadas
		local p = Planta.nova()
		sala(p, 5, 24, 2, 14, 14)
		for a = 0, 4 do
			mesas(p, { { -34 + a * 16, -42 }, { -34 + a * 16, -26 } })
		end
		Planta.por(p, "assembly", 0, -10, 0)
		Planta.por(p, "checkout", -10, -10, 0)
		return p
	end,
}
local process = require("@lune/process")
local parte = tonumber(process.args[1])
for k, faz in plantas do
	if parte and parte ~= k then
		continue
	end
	local s = rodar(`planta {k}`, faz(), 10, if k == 6 then 2 else 0.1, 77 + k)
	confere(`planta {k}: atende`, s.servidos >= 8, `só {s.servidos} servidos`)
end

-- o dono constrói com o salão cheio: muda mesa, fecha e abre porta, tira a montagem
local function mudar(p, s, agora)
	s:mudou(Planta.semCaminho(p), agora)
end
if not parte or parte == 7 then
do
	local p = Planta.inicial()
	mesas(p, { { -42, -10 }, { -30, 2, 90 } })
	local s = rodar("mexendo sem parar", p, 12, 1.5, 5, function(k, planta, salao, agora)
		if k % 170 == 0 then
			local volta = k // 170 % 9
			if volta == 0 then
				Planta.porParede(planta, "h:14:2", "wall2_brick")
			elseif volta == 1 then
				Planta.porParede(planta, "h:14:2", "door2_brick")
			elseif volta == 2 then
				for _, o in planta.objetos do
					if o.id == "table" and o.x < -25 then
						o.z = if o.z > 5 then -10 else 14
						break
					end
				end
			elseif volta == 3 then
				planta.paredes["h:8:12"] = if planta.paredes["h:8:12"] then nil else "wall_cream"
				planta.paredes["h:7:12"] = planta.paredes["h:8:12"]
			elseif volta == 4 then
				for uid, o in planta.objetos do
					if o.id == "assembly" then
						planta.objetos[uid] = nil
						planta.guardada = o
					end
				end
			elseif volta == 6 or volta == 8 then -- o caixa anda de um lado para o outro
				for _, o in planta.objetos do
					if o.id == "checkout" then
						o.x, o.z, o.giro = if volta == 6 then -26 else 6, if volta == 6 then -18 else -42, if volta == 6 then 180 else 90
					end
				end
			elseif volta == 7 then -- some com gente na fila, e volta depois
				planta.caixas = (planta.caixas or 0) + 1
				local tem = nil
				for uid, o in planta.objetos do
					tem = if o.id == "checkout" then uid else tem
				end
				if planta.caixas % 2 == 1 then
					planta.objetos[tem].id = "counter"
					planta.eraCaixa = tem
				end
			elseif planta.guardada then
				local o = planta.guardada
				Planta.por(planta, "assembly", o.x, o.z, o.giro)
			end
			if volta ~= 7 and planta.eraCaixa then
				planta.objetos[planta.eraCaixa].id = "checkout"
				planta.eraCaixa = nil
			end
			mudar(planta, salao, agora)
		end
	end)
	confere("mexendo: ainda atende", s.servidos > 0, "ninguém")
end
do
	local p = Planta.nova()
	local s = rodar("lote sem nada", p, 2, 0.1, 9)
	confere("sem montagem avisa", s:dica() == "salon.no_station", tostring(s:dica()))
	confere("sem nada: ninguém vem", s.servidos + s.semLugar == 0, "veio gente")
	Planta.por(p, "assembly", 0, 0, 0)
	s:mudou({}, 5000)
	confere("sem caixa avisa", s:dica() == "salon.no_checkout", tostring(s:dica()))
	Planta.por(p, "checkout", 2, -18, 0)
	s:mudou({}, 5000)
	confere("sem mesa avisa", s:dica() == "salon.no_table", tostring(s:dica()))
end
do -- o humor muda na hora certa, e a paciência é maior no começo
	local function humor(fama, segundos)
		local s = setmetatable({ fama = fama }, Salao)
		local g = { pessoas = {} }
		s:_esperar(g, 100)
		local h = Salao.humor(g.espera, 100 + segundos)
		return `{h} {s:xp(h)}`
	end
	for _, q in {
		{ 0.1, 119, "feliz 10" }, { 0.9, 119, "feliz 10" }, { 0.9, 121, "triste 5" }, { 0.9, 239, "triste 5" }, { 0.9, 241, "furioso 0" },
		{ 1, 74, "feliz 12" }, { 1, 76, "triste 6" }, { 1, 151, "furioso 0" }, { 5, 39, "feliz 25" }, { 5, 41, "triste 12.5" }, { 5, 81, "furioso 0" },
	} do
		confere(`humor com fama {q[1]} e {q[2]} s`, humor(q[1], q[2]) == q[3], `{humor(q[1], q[2])}, esperava {q[3]}`)
	end
end
do -- tiram a montagem e não devolvem: quem espera vai embora depois de um tempo, e ninguém fica preso
	local p = Planta.inicial()
	local s = rodar("tiram a montagem de vez", p, 5, 1.5, 33, function(k, planta, salao, agora)
		if k == 900 then
			for uid, o in planta.objetos do
				if o.id == "assembly" then
					planta.objetos[uid] = nil
				end
			end
			mudar(planta, salao, agora)
		end
	end)
	confere("sem montagem: esvaziou", #s.grupos == 0, `sobraram {#s.grupos} grupos`)
end
do -- frente toda fechada: some quem estava dentro, sem atravessar
	local p = Planta.inicial()
	rodar("fecham a loja com gente dentro", p, 6, 1.5, 21, function(k, planta, salao, agora)
		if k == 900 then
			Planta.porParede(planta, "h:14:2", "wall2_brick")
			Planta.porParede(planta, "h:14:8", "wall2_brick")
			mudar(planta, salao, agora)
		end
	end)
end

end
print(`{feitos} conferências, {erros} erros`)
