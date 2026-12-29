-- Delivery no mapa: as portas da Central, os moldes dos veículos, do quadro e da prateleira, e o que se carrega.
-- Quem chama é montar-mapa.luau (veja lá o que vem em `ctx`). Medidas e caminhos vêm de RegrasEntregas.
local roblox = require("@lune/roblox")
local P = require("../pecas")
local Predios = require("../predios")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, C, rgb = Enum.Material, P.COR, P.rgb
local O = CFrame.identity
local ALU, VIDRO, PAPEL = rgb(176, 182, 190), rgb(52, 66, 78), rgb(196, 152, 104)

------------------------------------------------------------------ Central: porta de garagem dos dois lados

local function centralDeEntregas(ctx, Regras)
	local c, g = Regras.CENTRAL, ctx.central
	local m = P.modelo(ctx.praca, "DeliveryGates")
	local z = c.raio - 63 -- a frente do prédio fica a 63 do centro da praça
	local asfalto, alto = C.asfalto, c.alto
	for _, s in { -1, 1 } do
		local p = g * cf(s * c.porta, 0, z) * CFrame.Angles(0, rad(-90 * s), 0) -- frente (-Z) para fora da parede
		P.bloco(m, v3(8.6, 9, 0.2), p * cf(0, 4.9, -0.1), rgb(26, 24, 26), nil, "GateDark")
		for _, x in { -4.6, 4.6 } do
			P.bloco(m, v3(0.8, 9.6, 0.8), p * cf(x, 5, -0.3), C.guia, M.Concrete, "GateFrame")
			P.bloco(m, v3(0.84, 1.6, 0.84), p * cf(x, 1.4, -0.32), C.laranja, nil, "GateFrame")
		end
		P.bloco(m, v3(10, 0.8, 0.8), p * cf(0, 10, -0.3), C.guia, M.Concrete, "GateFrame")
		P.bloco(m, v3(8.4, 0.5, 0.3), p * cf(0, 9.35, -0.3), ALU, M.DiamondPlate, "GateShutter")
		local comp = c.acesso - c.porta
		P.bloco(m, v3(comp, alto, c.larg), g * cf(s * (c.porta + comp / 2), alto / 2, z), asfalto, M.Asphalt, "Asphalt", true)
	end
	-- a boca: por cima da guia e da calçada da estrada, com rampa
	local b = c.boca
	for n, s in Regras.ESTRADAS do
		local e = ctx.emVolta((n - 1) * 60, 0) -- +Z para fora
		local x = if (e * cf(1, 0, 70)).Position:Dot((ctx.central * cf(0, 0, 0)).Position) > (e * cf(-1, 0, 70)).Position:Dot((ctx.central * cf(0, 0, 0)).Position) then 1 else -1
		assert(x == s, "a Central está do outro lado da estrada")
		P.bloco(m, v3(b[2] - b[1], alto, b[4] - b[3]), e * cf(s * (b[1] + b[2]) / 2, alto / 2, (b[3] + b[4]) / 2), asfalto, M.Asphalt, "Asphalt", true)
		local rampa = P.cunha(m, v3(b[4] - b[3], alto - 0.32, 1.6), e * cf(s * (b[1] - 0.8), (alto + 0.32) / 2, (b[3] + b[4]) / 2) * CFrame.Angles(0, rad(90 * s), 0), asfalto, M.Asphalt, "Ramp")
		rampa.CanCollide = true
		-- o que estava no caminho vai para mais longe
		for _, d in ctx.mundo:FindFirstChild("Road" .. n):GetChildren() do
			if d:IsA("Model") then
				local de, ate = P.caixa(d)
				local q = e:PointToObjectSpace((de + ate) / 2)
				local fica = if d.Name == "Lamp" then 3 else 5
				if q.X * s > 0 and q.X * s < b[2] + fica and q.Z > b[3] - fica and q.Z < b[4] + fica then
					local anda = (e - e.Position):VectorToWorldSpace(v3(0, 0, (if q.Z < 66 then b[3] - fica else b[4] + fica) - q.Z))
					for _, p in P.partes(d) do
						p.CFrame += anda
					end
				end
			end
		end
	end
end

------------------------------------------------------------------ veículos

-- Põe a peça invisível "Raiz" no chão: é ela que o aparelho move. Frente em -Z, o meio na origem.
local function fechar(m, nome, q)
	local de, ate = P.caixa(m)
	if q then
		local x, z = math.max(-de.X, ate.X) * 2, math.max(-de.Z, ate.Z) * 2
		assert(x < q.larg + 0.2 and z < q.comp + 0.2 and ate.Y < q.alto + 0.2 and math.abs(de.Y) < 0.1, `{nome}: {x} x {ate.Y} x {z}, pé {de.Y}`)
	end
	for _, p in P.partes(m) do
		p.CanCollide, p.CanQuery = false, false
	end
	-- parado, dá para encostar nele sem atravessar (Cliente/Frota liga)
	local corpo = P.colisor(m, v3(ate.X - de.X, ate.Y, ate.Z - de.Z), cf((de.X + ate.X) / 2, ate.Y / 2, (de.Z + ate.Z) / 2))
	corpo.CanCollide = false
	local raiz = P.bloco(m, v3(0.2, 0.2, 0.2), O, C.pedra, nil, "Raiz")
	raiz.Transparency, raiz.CastShadow = 1, false
	m.Name, m.PrimaryPart = nome, raiz
	return m
end

local function caminhao(pai, q)
	local m = Predios.caminhao(pai, O, C.verde)
	P.levar(m, O, 0.85)
	local cabine = m:FindFirstChild("Cabine")
	cabine.Parent = nil -- a malha dela é torta: a caixa sai maior do que o que se vê
	P.levar(m, cf(0, 0, 0.06)) -- o meio entre os eixos
	fechar(m, q.molde, q)
	cabine.CFrame += v3(0, 0, 0.06)
	cabine.CanCollide, cabine.CanQuery = false, false
	cabine.Parent = m
	return m
end

local function van(pai, q, texto)
	local m = P.modelo(pai, q.molde)
	local function b(tam, pos, cor, mat)
		return P.bloco(m, tam, cf(pos), cor, mat)
	end
	b(v3(5, 4.4, 8.6), v3(0, 3.4, 1.8), C.creme)
	b(v3(4.7, 0.4, 8.2), v3(0, 5.75, 1.8), C.branco)
	b(v3(5, 2.2, 3.7), v3(0, 2.3, -4.3), C.creme) -- frente
	P.cunha(m, v3(4.8, 2.3, 2.6), cf(0, 4.55, -3.75), VIDRO, M.Glass) -- para-brisa
	b(v3(5.1, 0.6, 0.4), v3(0, 1.25, -6.1), C.preto)
	b(v3(5.1, 0.6, 0.4), v3(0, 1.25, 6.1), C.preto)
	b(v3(2.2, 0.7, 0.1), v3(0, 2.4, -6.18), C.preto, M.Metal) -- grade
	b(v3(0.08, 3.8, 0.1), v3(0, 3.5, 6.12), C.preto) -- as duas portas de trás
	b(v3(0.9, 0.16, 0.16), v3(0, 3.3, 6.16), ALU, M.Metal)
	for _, s in { -1, 1 } do
		b(v3(0.1, 0.9, 12.2), v3(s * 2.51, 2.1, 0), C.verde)
		b(v3(0.1, 1.7, 2), v3(s * 2.51, 4.5, -1.3), VIDRO, M.Glass)
		P.escrever(b(v3(0.1, 1.9, 5.6), v3(s * 2.52, 4.2, 2.9), C.creme), if s < 0 then "Left" else "Right", texto("game.name"), C.telha, "game.name")
		b(v3(0.9, 0.6, 0.1), v3(s * 1.8, 2.5, -6.18), rgb(255, 244, 214), M.Neon)
		b(v3(0.4, 0.9, 0.1), v3(s * 2.2, 3.1, 6.12), rgb(214, 50, 40), M.Neon)
		for _, z in { -q.meio, q.meio } do
			for k, t in { { 2.8, 0.14, C.preto, M.SmoothPlastic, 2.5 }, { 2.2, 0.6, C.preto, M.Rubber, 2.34 }, { 1.1, 0.64, ALU, M.Metal, 2.35 } } do
				local roda = P.bloco(m, v3(t[2], t[1], t[1]), cf(s * t[5], if k == 1 then 1.35 else 1.1, z), t[3], t[4], if k == 2 then "Pneu" else "Roda")
				roda.Shape = Enum.PartType.Cylinder
			end
		end
	end
	-- hambúrguer no teto
	P.empe(m, 1.9, 0.3, cf(0, 6.1, 0.4), C.pao)
	P.empe(m, 2, 0.24, cf(0, 6.35, 0.4), rgb(98, 164, 54))
	P.empe(m, 1.95, 0.26, cf(0, 6.58, 0.4), rgb(92, 48, 26))
	P.cupula(m, 1.95, 0.6, cf(0, 6.7, 0.4), rgb(208, 126, 48))
	return fechar(m, q.molde, q)
end

local function bicicleta(pai, q, VEICULOS, texto)
	local m = P.copiar(VEICULOS:FindFirstChild("bicicleta"), pai, O, 1)
	m:FindFirstChild("Chassi"):Destroy()
	m:FindFirstChild("Volante_Assento"):Destroy()
	for _, p in P.partes(m) do
		if p.Name == "Quadro" or p.Name:find("Paralama") then
			p.Color = C.verde
		end
	end
	local d, t = m:FindFirstChild("RodaD").CFrame.Position, m:FindFirstChild("RodaT").CFrame.Position
	P.levar(m, cf(0, 0, -(d.Z + t.Z) / 2)) -- o meio é entre as rodas: é por elas que a curva é feita
	-- baú atrás do banco
	P.bloco(m, v3(1.5, 0.12, 2), cf(0, 2.62, 2.6), C.preto, M.Metal)
	local bau = P.bloco(m, v3(2, 1.8, 1.9), cf(0, 3.58, 2.6), C.verde)
	P.bloco(m, v3(2.12, 0.24, 2), cf(0, 4.6, 2.6), C.creme)
	for _, face in { "Left", "Right", "Back" } do
		P.escrever(bau, face, texto("game.name"), C.creme, "game.name")
	end
	return fechar(m, q.molde, q)
end

------------------------------------------------------------------ na calçada: o quadro e a prateleira

local function parada(pai, nome, monta)
	local m = P.modelo(pai, nome)
	monta(m, function(tam, pos, cor, mat, n)
		return P.bloco(m, tam, cf(pos), cor, mat, n)
	end)
	local corpo = fechar(m, nome):FindFirstChild("Colisao")
	corpo.CanCollide = true
end

local function quadro(m, b, texto)
	for _, x in { -2.5, 2.5 } do
		b(v3(0.4, 6.2, 0.4), v3(x, 3.1, 0.1), C.madeiraEscura, M.Wood)
	end
	b(v3(5.2, 4.2, 0.3), v3(0, 3.6, 0), C.madeiraClara, M.Wood)
	b(v3(5.4, 0.24, 0.5), v3(0, 1.5, 0), C.madeira, M.Wood)
	for s = -1, 1, 2 do -- telhadinho
		P.bloco(m, v3(6, 0.2, 1.1), cf(0, 6.3, s * 0.42) * CFrame.Angles(rad(s * 24), 0, 0), C.telha, M.Slate)
	end
	P.escrever(b(v3(3.7, 0.8, 0.1), v3(-0.65, 5.15, -0.2), C.verdeEscuro, M.Wood), "Front", texto("delivery.board"), C.creme, "delivery.board")
	-- quantos pedidos há, escrito pelo aparelho
	P.escrever(b(v3(1.3, 1.1, 0.12), v3(1.95, 5.15, -0.24), C.laranja, nil, "Count"), "Front", "0", C.marrom)
	-- um bilhete por pedido, até 12
	for i = 0, 11 do
		local x, y = -1.8 + i % 4 * 1.2, 4.2 - i // 4 * 0.98
		P.bloco(m, v3(0.95, 0.8, 0.06), cf(x, y, -0.19) * CFrame.Angles(0, 0, rad((i * 7 % 5 - 2) * 2)), if i % 3 == 1 then rgb(255, 226, 150) else C.creme, nil, "Note" .. (i + 1))
	end
end

local function prateleira(m, b, texto)
	for _, x in { -2.1, 2.1 } do
		for _, z in { -0.7, 0.7 } do
			b(v3(0.22, 5, 0.22), v3(x, 2.5, z), C.preto, M.Metal)
		end
	end
	for _, y in { 0.7, 2.6 } do
		b(v3(4.4, 0.16, 1.7), v3(0, y, 0), C.madeiraClara, M.Wood)
	end
	b(v3(4.8, 0.2, 2.1), v3(0, 5.05, 0), C.verde)
	P.escrever(b(v3(3.6, 0.8, 0.14), v3(0, 5.55, -0.8), C.verdeEscuro, M.Wood), "Front", texto("hud.delivery"), C.creme, "hud.delivery")
	-- cada caixa vale 10 hambúrgueres; a primeira aparece já com um
	for i = 0, 5 do
		local x, y = (i % 3 - 1) * 1.35, if i < 3 then 0.78 else 2.68
		b(v3(1.15, 1.1, 1.3), v3(x, y + 0.55, 0), PAPEL, nil, "Box" .. (i + 1))
		b(v3(0.3, 1.12, 1.32), v3(x, y + 0.56, 0), C.telha, nil, "Box" .. (i + 1))
	end
end

------------------------------------------------------------------ o que se carrega

local function item(pai, nome, tam, largura, passo, monta)
	local m = P.modelo(pai, nome)
	local caixa = P.bloco(m, tam, O, C.branco, nil, "Caixa")
	caixa.Transparency, caixa.CastShadow = 1, false
	monta(function(t, pos, cor, mat)
		return P.bloco(m, t, cf(pos), cor, mat)
	end, m)
	m.PrimaryPart = caixa
	m:SetAttribute("Largura", largura)
	m:SetAttribute("Passo", passo)
end

------------------------------------------------------------------ nada no caminho

-- Passa a caixa de cada veículo pelo caminho inteiro, nos seis lotes, e avisa em que peça ela bateria.
local function conferir(ctx, Regras)
	local LADO = 8
	local grade = {}
	for _, p in P.partes(ctx.mundo) do
		local c, s = p.CFrame, p.Size / 2
		local r, u, l = c.RightVector, c.UpVector, c.LookVector
		local ey = math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z
		local raio = c.Position.Magnitude
		if raio < 200 and c.Position.Y + ey > 0.8 and c.Position.Y - ey < 8.6 and p.Name ~= "VehicleWall" and p.Name ~= "Corpo" and p.Parent.Name ~= "DeliveryGates" then
			local ex = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z
			local ez = math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
			for i = (c.X - ex) // LADO, (c.X + ex) // LADO do
				for j = (c.Z - ez) // LADO, (c.Z + ez) // LADO do
					local k = i * 1000 + j
					grade[k] = grade[k] or {}
					table.insert(grade[k], p)
				end
			end
		end
	end
	local batidas, pontos = {}, 0
	local function ver(q, n, x, z, dx, dz)
		pontos += 1
		local lugar = CFrame.lookAt(v3(x, 0, z), v3(x + dx, 0, z + dz))
		local meia = v3(q.larg / 2, 0, q.comp / 2)
		local alcance = q.comp / 2
		for i = (x - alcance) // LADO, (x + alcance) // LADO do
			for j = (z - alcance) // LADO, (z + alcance) // LADO do
				for _, p in grade[i * 1000 + j] or {} do
					local d, s = lugar:ToObjectSpace(p.CFrame), p.Size / 2
					local r, u, l = d.RightVector, d.UpVector, d.LookVector
					local ex = math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z
					local ey = math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z
					local ez = math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
					local bate = math.abs(d.X) < meia.X + ex and math.abs(d.Z) < meia.Z + ez and d.Y - ey < q.alto + 0.6
					if bate then -- e do ponto de vista da peça, para as que estão tortas
						local w = p.CFrame:ToObjectSpace(lugar)
						local a, b = w.RightVector, w.LookVector
						bate = math.abs(w.X) < s.X + math.abs(a.X) * meia.X + math.abs(b.X) * meia.Z and math.abs(w.Z) < s.Z + math.abs(a.Z) * meia.X + math.abs(b.Z) * meia.Z
							or math.abs(p.CFrame.UpVector.Y) < 0.9
					end
					if bate and string.sub(p.Name, 1, 4) == "Tree" then -- a copa é redonda: só conta se a carroceria entra nela
						local perto = v3(math.clamp(d.X, -meia.X, meia.X), math.min(d.Y, q.alto + 0.6), math.clamp(d.Z, -meia.Z, meia.Z))
						local k = p.CFrame:PointToObjectSpace(lugar * perto)
						bate = (k.X / s.X) ^ 2 + (k.Y / s.Y) ^ 2 + (k.Z / s.Z) ^ 2 < 1
					end
					if bate then
						local lote = ctx.Mapa.noLote(n, v3(x, 0, z))
						batidas[`{q.chave}: {p.Name} ({p.Parent.Name})`] = `lote {n}, x {math.floor(lote.X)}, z {math.floor(lote.Z)}; mundo {math.floor(p.CFrame.X)}, {math.floor(p.CFrame.Z)}`
					end
				end
			end
		end
	end
	for _, q in Regras.VEICULOS do
		for n = 1, ctx.Mapa.LOTES do
			ver(q, n, Regras.vaga(q.chave, n))
			for t = 0, q.viagem, 0.15 do
				local x, z, dx, dz = Regras.onde(q.chave, n, 0, q.viagem, t)
				if x then
					ver(q, n, x, z, dx, dz)
				end
			end
		end
	end
	local quantas = 0
	for oque, onde in batidas do
		quantas += 1
		print(`  delivery bate em {oque}: {onde}`)
	end
	assert(quantas == 0, "há peças no caminho do delivery")
	print(`caminho do delivery livre: {pontos} posições`)
end

return function(ctx)
	local Regras = ctx.modulo("RegrasEntregas")
	centralDeEntregas(ctx, Regras)
	local por = Regras.porChave
	bicicleta(ctx.moldes, por.bike, ctx.VEICULOS, ctx.texto)
	van(ctx.moldes, por.van, ctx.texto)
	caminhao(ctx.moldes, por.truck)
	parada(ctx.moldes, "delivery_board", function(m, b)
		quadro(m, b, ctx.texto)
	end)
	parada(ctx.moldes, "delivery_shelf", function(m, b)
		prateleira(m, b, ctx.texto)
	end)
	-- saquinho de papel, com a boca dobrada
	item(ctx.itens, "pacote", v3(1, 1.3, 0.75), 1.05, 0.95, function(b)
		b(v3(0.95, 1.05, 0.7), v3(0, -0.12, 0), PAPEL)
		b(v3(0.95, 0.24, 0.3), v3(0, 0.52, 0), rgb(176, 134, 90))
		for _, s in { -1, 1 } do
			b(v3(0.5, 0.42, 0.03), v3(0, -0.1, s * 0.36), C.telha)
			b(v3(0.34, 0.16, 0.03), v3(0, -0.08, s * 0.375), C.pao)
		end
	end)
	item(ctx.itens, "caixa_lanches", v3(1.8, 1.1, 1.3), 1.8, 1.08, function(b)
		b(v3(1.76, 1.04, 1.26), v3(0, 0, 0), PAPEL)
		b(v3(0.34, 1.07, 1.29), v3(0, 0, 0), C.telha)
		for _, s in { -1, 1 } do
			b(v3(0.62, 0.5, 0.04), v3(-0.52, 0, s * 0.645), C.creme)
		end
	end)
	table.insert(ctx.conferir, function()
		conferir(ctx, Regras)
	end)
end
