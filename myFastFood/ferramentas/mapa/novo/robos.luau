-- Os quatro robôs da Burger Factory, a bateria, o carregador, os móveis de luxo e o letreiro dourado.
-- Quem chama é montar-mapa.luau (veja lá o que vem em `ctx`). Frente em -Z, pé em y 0. O que se mexe tem nome próprio:
-- quem anima é Cliente/Robos. Peça com o atributo "Ouro" fica dourada para quem completa as cinco partes.
local roblox = require("@lune/roblox")
local P = require("../pecas")
local Predios = require("../predios")
local Aparelhos = require("../aparelhos")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad, giro = Vector3.new, CFrame.new, math.rad, CFrame.Angles
local M, C, rgb = Enum.Material, P.COR, P.rgb

local OURO, OURO_CLARO, VINHO, TELA, LUZ = rgb(226, 178, 74), rgb(255, 214, 120), rgb(186, 74, 60), rgb(34, 42, 50), rgb(120, 255, 226)

local function b(m, sx, sy, sz, x, y, z, cor, mat, nome)
	return P.bloco(m, v3(sx, sy, sz), cf(x, y, z), cor, mat, nome)
end
local function cil(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z), cor, mat, nome)
end
-- cilindro deitado: virado para a frente, ou de lado a lado
local function frente(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z) * giro(rad(90), 0, 0), cor, mat, nome)
end
local function lado(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z) * giro(0, 0, rad(90)), cor, mat, nome)
end
local function bola(m, d, x, y, z, cor, mat, nome)
	return P.bola(m, d, cf(x, y, z), cor, mat, nome)
end
local function escondida(p)
	p.Transparency, p.CastShadow = 1, false
	return p
end
local function ouro(p)
	p:SetAttribute("Ouro", true)
	return p
end
-- parte que gira em volta de "Pivot"
local function junta(m, nome, x, y)
	local j = P.modelo(m, nome)
	j.PrimaryPart = escondida(b(j, 0.1, 0.1, 0.1, x, y, 0, C.creme, nil, "Pivot"))
	return j
end

------------------------------------------------------------------ robôs

-- O corpo igual para todos; `cor` é a de cada um. Devolve a cabeça e os braços, para pôr o que é só dele.
local function corpo(m, cor, rodas)
	m.PrimaryPart = escondida(b(m, 0.2, 0.2, 0.2, 0, 0.1, 0, C.creme, nil, "Base"))
	escondida(b(m, 1.6, 1.6, 1.2, 0, 2.1, 0, C.creme, nil, "UpperTorso")) -- onde Carga prende o que ele leva
	if rodas then
		for _, x in { -0.72, 0.72 } do
			lado(m, 1.1, 0.4, x, 0.55, 0, C.preto, nil, "Wheel")
			lado(m, 0.5, 0.46, x, 0.55, 0, cor, nil, "Wheel")
		end
		b(m, 1.1, 0.5, 0.9, 0, 0.85, 0, C.inoxEscuro, M.Metal)
	else
		cil(m, 1.7, 0.4, 0, 0.2, 0, C.inoxEscuro, M.Metal)
		cil(m, 0.7, 0.8, 0, 0.75, 0, C.inox, M.Metal)
	end
	ouro(cil(m, 1.8, 1.5, 0, 1.85, 0, C.creme))
	ouro(cil(m, 1.88, 0.3, 0, 1.3, 0, cor))
	ouro(P.cupula(m, 1.8, 0.4, cf(0, 2.6, 0), cor))
	frente(m, 0.5, 0.1, 0, 2.05, -0.88, TELA)
	frente(m, 0.34, 0.12, 0, 2.05, -0.91, C.verde, M.Neon, "Lamp")

	local cabeca = junta(m, "Head", 0, 3.1)
	cil(cabeca, 0.5, 0.4, 0, 3.1, 0, C.inox, M.Metal)
	ouro(b(cabeca, 1.7, 1.2, 1.3, 0, 3.85, 0, C.creme))
	b(cabeca, 1.46, 0.92, 0.1, 0, 3.86, -0.66, TELA)
	for _, x in { -1, 1 } do
		b(cabeca, 0.24, 0.38, 0.06, x * 0.36, 3.98, -0.72, LUZ, M.Neon, "Eye")
		ouro(lado(cabeca, 0.55, 0.22, x * 0.94, 3.85, 0, cor))
	end

	local bracos = {}
	for nome, s in { ArmL = -1, ArmR = 1 } do
		local braco = junta(m, nome, s * 1.12, 2.35)
		bola(braco, 0.55, s * 1.12, 2.35, 0, cor)
		b(braco, 0.3, 0.95, 0.3, s * 1.14, 1.85, 0, C.inox, M.Metal)
		bola(braco, 0.46, s * 1.14, 1.3, 0, C.preto)
		bracos[nome] = braco
	end
	return cabeca, bracos.ArmR
end
local function sorriso(cabeca)
	b(cabeca, 0.44, 0.09, 0.06, 0, 3.58, -0.72, LUZ, M.Neon, "Mouth")
	for _, x in { -0.26, 0.26 } do
		b(cabeca, 0.09, 0.16, 0.06, x, 3.63, -0.72, LUZ, M.Neon, "Mouth")
	end
end

local ROBOS = {
	field = function(m) -- chapéu de palha e ancinho
		local cabeca, mao = corpo(m, C.verde, true)
		sorriso(cabeca)
		cil(cabeca, 2.5, 0.12, 0, 4.5, 0, C.palha, M.Fabric)
		cil(cabeca, 1.35, 0.5, 0, 4.78, 0, C.palha, M.Fabric)
		cil(cabeca, 1.4, 0.14, 0, 4.62, 0, C.laranja, M.Fabric)
		b(mao, 0.14, 3.6, 0.14, 1.14, 2, -0.24, C.madeira, M.Wood)
		b(mao, 1, 0.14, 0.14, 1.14, 3.8, -0.24, C.inoxEscuro, M.Metal)
		for _, x in { -0.42, 0, 0.42 } do
			b(mao, 0.1, 0.5, 0.1, 1.14 + x, 4.08, -0.24, C.inoxEscuro, M.Metal)
		end
	end,
	cattle = function(m) -- orelhas, chifres, focinho, sino e balde
		local cabeca, mao = corpo(m, C.laranja, true)
		b(cabeca, 0.95, 0.42, 0.24, 0, 3.52, -0.76, rgb(244, 176, 168), nil, "Mouth")
		for _, x in { -1, 1 } do
			b(cabeca, 0.12, 0.14, 0.05, x * 0.2, 3.54, -0.89, C.marrom)
			P.bloco(cabeca, v3(0.7, 0.34, 0.16), cf(x * 1.22, 4.2, 0) * giro(0, 0, rad(-20 * x)), C.marrom, M.Fabric)
			P.bloco(cabeca, v3(0.24, 0.6, 0.24), cf(x * 0.6, 4.68, 0) * giro(0, 0, rad(-22 * x)), rgb(250, 240, 214))
		end
		cil(m, 1.1, 0.14, 0, 2.95, 0, VINHO, M.Fabric)
		bola(m, 0.4, 0, 2.72, -0.72, C.latao, M.Metal)
		cil(mao, 0.8, 0.7, 1.14, 0.78, 0, C.inox, M.Metal)
		cil(mao, 0.7, 0.05, 1.14, 1.14, 0, rgb(250, 248, 240))
	end,
	kitchen = function(m) -- chapéu de cozinheiro, lenço e espátula
		local cabeca, mao = corpo(m, C.verde, false)
		sorriso(cabeca)
		cil(cabeca, 1.3, 0.5, 0, 4.68, 0, C.branco, M.Fabric)
		P.cupula(cabeca, 1.75, 0.6, cf(0, 4.85, 0), C.branco, M.Fabric)
		cil(m, 1.15, 0.2, 0, 2.95, 0, VINHO, M.Fabric)
		b(mao, 0.12, 0.12, 1.1, 1.14, 1.3, -0.7, C.marrom, M.Wood)
		b(mao, 0.6, 0.08, 0.7, 1.14, 1.27, -1.55, C.inox, M.Metal)
	end,
	salon = function(m) -- gravata-borboleta, boné e bandeja com hambúrguer
		local cabeca, mao = corpo(m, C.preto, false)
		sorriso(cabeca)
		b(cabeca, 1.74, 0.34, 1.34, 0, 4.6, 0, C.laranja, M.Fabric)
		b(cabeca, 1.4, 0.1, 0.6, 0, 4.48, -0.92, C.laranja, M.Fabric)
		for _, x in { -1, 1 } do
			P.bloco(m, v3(0.36, 0.36, 0.14), cf(x * 0.26, 2.6, -0.84) * giro(0, 0, rad(45)), VINHO, M.Fabric)
		end
		b(m, 0.18, 0.2, 0.18, 0, 2.6, -0.88, VINHO, M.Fabric)
		cil(mao, 1.4, 0.08, 1.14, 1.55, -0.6, C.inox, M.Metal)
		cil(mao, 0.7, 0.2, 1.14, 1.69, -0.6, C.pao)
		cil(mao, 0.76, 0.16, 1.14, 1.86, -0.6, rgb(112, 60, 32))
		P.cupula(mao, 0.72, 0.3, cf(1.14, 1.93, -0.6), C.pao)
	end,
}

------------------------------------------------------------------ bateria, carregador e móveis de luxo

local function bateria(m, x, y, z, nome)
	b(m, 0.9, 1, 0.6, x, y, z, C.verde, nil, nome)
	b(m, 0.92, 0.22, 0.62, x, y + 0.2, z, C.laranja, nil, nome)
	b(m, 0.5, 0.16, 0.36, x, y + 0.58, z, C.latao, M.Metal, nome)
end

local D = {}

function D.robot_charger(m)
	b(m, 7.6, 0.4, 3.2, 0, 0.2, 0.1, C.preto)
	b(m, 7.6, 4.2, 0.7, 0, 2.5, 1.3, C.creme)
	b(m, 7.8, 0.5, 1.3, 0, 4.8, 1, C.verde)
	b(m, 7.8, 0.14, 1.36, 0, 4.5, 1, C.laranja)
	b(m, 7.2, 0.9, 1.5, 0, 0.85, 0.3, C.inoxEscuro, M.Metal) -- a mesa em que elas se apoiam
	for i = 1, 4 do
		local x = -2.7 + (i - 1) * 1.8
		b(m, 1.3, 1.9, 0.1, x, 2.45, 0.92, TELA)
		bateria(m, x, 1.8, 0.3, "Battery")
		b(m, 0.8, 0.22, 0.08, x, 3.15, 0.86, C.verde, M.Neon, "Led" .. i)
	end
	-- raio desenhado no alto
	for _, s in { -1, 1 } do
		P.bloco(m, v3(0.24, 0.7, 0.12), cf(s * 0.12, 4.8 + s * 0.16, 0.3) * giro(0, 0, rad(-28)), OURO_CLARO, M.Neon, "Bolt")
	end
	P.colisor(m, v3(7.6, 4.6, 3.2), cf(0, 2.3, 0.1))
end

-- os mesmos móveis de sempre, com outras cores e enfeites: assim cadeiras, tampo e hambúrgueres ficam nas mesmas alturas
local function trocar(m, trocas)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			for _, q in trocas do
				if p.Color == q[1] then
					p.Color, p.Material = q[2], q[3]
					if q[4] then
						p:SetAttribute("Pinta", q[4])
						p:SetAttribute("Tom", 1)
						m:SetAttribute("Pinta_" .. q[4], true)
					end
					break
				end
			end
		end
	end
end

function D.table_gold(m)
	Aparelhos.table(m)
	for _, p in m:GetChildren() do
		if p.Name == "Napkins" or p.Name == "Vase" or p.Name == "Stem" or p.Name == "Flower" then
			p:Destroy()
		end
	end
	trocar(m, {
		{ rgb(31, 138, 132), rgb(150, 34, 52), M.Fabric, "cor" }, -- estofado
		{ rgb(176, 122, 72), rgb(250, 246, 238), M.Marble, "detalhe" }, -- tampo
		{ C.madeiraEscura, OURO, M.Metal },
		{ rgb(58, 56, 58), OURO, M.Metal },
	})
	-- castiçal de três velas
	cil(m, 0.6, 0.1, 0, 2.65, 0, OURO, M.Metal)
	cil(m, 0.12, 0.7, 0, 3, 0, OURO, M.Metal)
	b(m, 0.9, 0.1, 0.1, 0, 3.2, 0, OURO, M.Metal)
	for _, x in { -0.4, 0, 0.4 } do
		cil(m, 0.14, 0.4, x, 3.45, 0, C.creme)
		P.noturna(bola(m, 0.18, x, 3.72, 0, C.quente, nil, "Flame"))
	end
end

function D.counter_gold(m)
	Aparelhos.counter(m)
	trocar(m, {
		{ C.verde, OURO, M.Metal },
		{ C.verdeEscuro, OURO, M.Metal },
		{ C.madeira, rgb(150, 34, 52), M.SmoothPlastic, "cor" },
		{ C.madeiraClara, OURO, M.Metal },
		{ rgb(112, 78, 50), rgb(76, 22, 32), M.SmoothPlastic },
		{ C.pedra, rgb(250, 246, 238), M.Marble, "detalhe" },
	})
	-- brasão na frente
	frente(m, 0.9, 0.08, 0, 1.72, -0.98, OURO, M.Metal)
	frente(m, 0.6, 0.1, 0, 1.72, -1, OURO_CLARO, M.Metal)
end

------------------------------------------------------------------ letreiro do prêmio: um hambúrguer de ouro que gira no alto

local function letreiro(m, texto)
	m.PrimaryPart = escondida(b(m, 0.2, 0.2, 0.2, 0, 0, 0, OURO, nil, "Base"))
	cil(m, 4.4, 0.8, 0, 0.4, 0, C.preto, M.Metal)
	cil(m, 1.5, 28, 0, 14.5, 0, C.verde, M.Metal)
	for _, y in { 8, 18, 28 } do
		cil(m, 1.9, 0.6, 0, y, 0, OURO, M.Metal)
	end
	local gira = junta(m, "Spin", 0, 28.5)
	Predios.hamburguer(gira, cf(0, 33.4, 0), 2.1)
	for _, p in gira:GetChildren() do
		if p.Name ~= "Pivot" then
			p.Color, p.Material = p.Color:Lerp(OURO_CLARO, 0.72), M.SmoothPlastic
		end
	end
	local placa = b(gira, 13, 3.4, 0.8, 0, 31, 0, C.verde, nil, "Board")
	for _, y in { -1.8, 1.8 } do
		b(gira, 13.4, 0.3, 1, 0, 31 + y, 0, OURO, M.Metal)
	end
	for _, face in { "Front", "Back" } do
		P.escrever(placa, face, texto("robots.title"), C.creme, "robots.title")
	end
end

------------------------------------------------------------------

return function(ctx)
	for nome, faz in ROBOS do
		local m = P.modelo(ctx.moldes, "robot_" .. nome)
		faz(m)
		P.levar(m, CFrame.identity, 0.94)
		for _, p in P.partes(m) do
			p.CastShadow = false
		end
		-- pisa no chão, cabe entre os móveis e não passa da altura de uma porta
		local a, c = P.caixa(m)
		assert(math.abs(a.Y) < 0.05 and c.Y < 5.4 and a.X > -1.6 and c.X < 1.75, `robô {nome}: {a} a {c}`)
		assert(#P.partes(m) <= 50, `robô {nome} com {#P.partes(m)} peças`)
	end
	for _, item in ctx.Catalogo.ITENS do
		if D[item.id] then
			ctx.guardar(item.id, D[item.id], item.largura, item.fundo)
			local a, c = P.caixa(ctx.moldes:FindFirstChild(item.id))
			assert(a.Y > -0.06 and math.max(-a.X, c.X) <= item.largura / 2 + 0.05 and math.max(-a.Z, c.Z) <= item.fundo / 2 + 0.05, `{item.id}: {a} a {c}`)
		end
	end
	local item = P.modelo(ctx.itens, "bateria")
	item.PrimaryPart = escondida(b(item, 0.95, 1.2, 0.65, 0, 0, 0, C.creme, nil, "Caixa"))
	bateria(item, 0, -0.08, 0, "Battery")
	item:SetAttribute("Largura", 1.1)
	item:SetAttribute("Passo", 1.3)

	letreiro(P.modelo(ctx.moldes, "BurgerSign"), ctx.texto)
	for _, p in P.partes(ctx.moldes:FindFirstChild("BurgerSign")) do
		p.CastShadow = false
	end
	-- em pé em cima do frigorífico, sem encostar em nada: o mesmo lugar que Cliente/Robos usa
	table.insert(ctx.conferir, function()
		local onde = ctx.modulo("RegrasRobos").LETREIRO
		for n = 1, ctx.Mapa.LOTES do
			local g = ctx.Mapa.lote(n)
			local topo = 0
			for _, p in P.partes(ctx.mundo) do
				local q = g:PointToObjectSpace(p.CFrame.Position)
				if math.abs(q.X - onde[1]) < 30 and math.abs(q.Z - onde[3]) < 30 and p.Transparency < 1 then
					local o = g:ToObjectSpace(p.CFrame)
					local s = p.Size / 2
					local ex = math.abs(o.RightVector.X) * s.X + math.abs(o.UpVector.X) * s.Y + math.abs(o.LookVector.X) * s.Z
					local ey = math.abs(o.RightVector.Y) * s.X + math.abs(o.UpVector.Y) * s.Y + math.abs(o.LookVector.Y) * s.Z
					local ez = math.abs(o.RightVector.Z) * s.X + math.abs(o.UpVector.Z) * s.Y + math.abs(o.LookVector.Z) * s.Z
					local alto = o.Y + ey
					if math.abs(o.X - onde[1]) < ex + 2.2 and math.abs(o.Z - onde[3]) < ez + 2.2 then
						topo = math.max(topo, alto) -- o que está embaixo do pé
					end
					assert(alto < onde[2] + 26 or math.abs(o.X - onde[1]) > ex + 7 or math.abs(o.Z - onde[3]) > ez + 7, `{p:GetFullName()} no caminho do letreiro`)
				end
			end
			assert(math.abs(topo - onde[2]) < 0.1, `o pé do letreiro está em {onde[2]}, e o telhado em {topo}`)
		end
	end)
end
