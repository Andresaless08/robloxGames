-- Os objetos entre as famas e a decoração (abas "extras" e "decor" do Catalogo). Quem chama é montar-mapa.luau.
-- Como em aparelhos.luau: frente em -Z, base em y 0, poucas peças. As plantas, os bancos, o guarda-sol, a fonte, o
-- parquinho e alguns móveis são malhas do Vila Feliz. O que se mexe tem nome próprio: quem anima é Cliente/TelaObjetos.
local roblox = require("@lune/roblox")
local P = require("../pecas")
local Predios = require("../predios")
local Instance, Vector3, CFrame, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad, giro = Vector3.new, CFrame.new, math.rad, CFrame.Angles
local M, C, rgb = Enum.Material, P.COR, P.rgb

local VINHO, ROSA, MENTA, OURO = rgb(186, 74, 60), rgb(244, 150, 178), rgb(150, 214, 190), rgb(226, 178, 74)
local ESCURO, FOLHA = rgb(34, 36, 46), rgb(78, 134, 60)
local COBERTO = 13.75 -- do pé do objeto (y 0.25) até o teto

local function b(m, sx, sy, sz, x, y, z, cor, mat, nome)
	return P.bloco(m, v3(sx, sy, sz), cf(x, y, z), cor, mat, nome)
end
local function cil(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z), cor, mat, nome)
end
-- cilindro deitado, virado para a frente
local function botao(m, d, h, x, y, z, cor, mat, nome)
	return P.empe(m, d, h, cf(x, y, z) * giro(rad(90), 0, 0), cor, mat, nome)
end
local function bola(m, d, x, y, z, cor, mat, nome)
	return P.bola(m, d, cf(x, y, z), cor, mat, nome)
end
local function colisor(m, sx, sy, sz, x, z)
	return P.colisor(m, v3(sx, sy, sz), cf(x or 0, sy / 2, z or 0))
end
-- peça que muda de cor com a paleta (Compartilhado/Cores)
local function tinta(m, parte, tom, p)
	p:SetAttribute("Pinta", parte)
	p:SetAttribute("Tom", tom)
	m:SetAttribute("Pinta_" .. parte, true)
	return p
end
-- sem colisão, mas dá para escolher no modo construir
local function escolhe(p)
	p.CanQuery = true
	return p
end
local function acesa(p, alcance, brilho, cor)
	P.luz(P.noturna(p), alcance, brilho, cor)
	return p
end
local function banco(m, sx, sz, x, y, z)
	local s = Instance.new("Seat")
	s.Name, s.Anchored, s.CanCollide, s.Transparency = "Seat", true, true, 1
	s.Size, s.CFrame = v3(sx, 0.2, sz), cf(x, y, z)
	s.TopSurface, s.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	s.Parent = m
end

return function(ctx)
	local texto = ctx.texto
	local KIT = ctx.vila:GetService("ServerStorage"):FindFirstChild("KitCidade")
	local PARQUE = ctx.vila:GetService("ServerStorage"):FindFirstChild("ParqueAcademiaPet")
	local MOVEIS = ctx.vila:GetService("ReplicatedStorage"):FindFirstChild("ModelosMoveis")

	-- Traz as malhas de um modelo do Vila Feliz, com o meio do pé dele em `lugar`. `k` = escala (número ou Vector3).
	-- `cores[n]` = o que fazer com a peça visível de número n: { cor, parte da pintura, tom }.
	local function trazer(m, origem, lugar, k, cores)
		assert(origem, "falta um modelo do Vila Feliz")
		local eixos = if type(k) == "number" then v3(k, k, k) else k
		local a, c = P.caixa(origem)
		local pe = v3((a.X + c.X) / 2, a.Y, (a.Z + c.Z) / 2)
		local lista = {}
		for _, d in P.partes(origem) do
			if d.Transparency < 1 and not (d.Name == "Desenho") then
				local p = d:Clone()
				p:ClearAllChildren()
				p:SetAttribute("Cor", nil)
				p:SetAttribute("Tom", nil)
				local rel = d.CFrame
				p.CFrame = lugar * cf((rel.Position - pe) * eixos) * (rel - rel.Position)
				p.Size = if k == 1 then d.Size elseif type(k) == "number" then d.Size * k else d.Size * eixos
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				p.Parent = m
				table.insert(lista, p)
				local q = cores and cores[#lista]
				if q then
					p.Color = q[1] or p.Color
					if q[2] then
						tinta(m, q[2], q[3], p)
					end
				end
			end
		end
		return lista
	end
	local function kit(m, nome, lugar, k, cores)
		return trazer(m, KIT:FindFirstChild(nome), lugar, k, cores)
	end
	local function movel(m, nome, lugar, k, cores)
		return trazer(m, MOVEIS:FindFirstChild(nome), lugar, k, cores)
	end
	local function escrito(p, face, codigo, cor)
		return P.escrever(p, face, texto(codigo), cor, codigo)
	end
	local VASO, FLOR = rgb(226, 122, 88), rgb(255, 132, 170)
	local D = {}

	------------------------------------------------------------------ máquinas de bebida e de doce

	function D.soda_machine(m)
		b(m, 3.4, 0.3, 2.4, 0, 0.15, 0.2, C.inoxEscuro, M.Metal, "Foot")
		tinta(m, "cor", 1, b(m, 3.2, 5.1, 2.2, 0, 2.85, 0.3, VINHO, nil, "Body"))
		b(m, 2.7, 2.6, 0.08, 0, 3.1, -0.83, C.preto, nil, "Nook")
		b(m, 2.9, 0.8, 0.8, 0, 4.75, -1.1, C.inox, M.Metal, "Head")
		b(m, 2.9, 0.25, 1, 0, 1.75, -1.2, C.inox, M.Metal, "Tray")
		b(m, 2.6, 0.06, 0.8, 0, 1.9, -1.2, C.inoxEscuro, M.DiamondPlate, "Grill")
		for i, cor in { rgb(150, 74, 40), C.laranja, rgb(120, 190, 80) } do
			local x = (i - 2) * 0.9
			cil(m, 0.28, 0.5, x, 4.15, -1.15, C.inoxEscuro, M.Metal, "Nozzle")
			b(m, 0.64, 0.5, 0.06, x, 4.78, -1.52, cor, nil, "Flavor")
		end
		for _, x in { -0.9, 0.9 } do
			cil(m, 0.5, 0.75, x, 2.3, -1.15, C.branco, nil, "Cup")
			cil(m, 0.54, 0.08, x, 2.7, -1.15, VINHO, nil, "Lid")
		end
		escrito(tinta(m, "detalhe", 1, b(m, 3.4, 1.1, 2.3, 0, 5.95, 0.25, C.creme, nil, "Sign")), "Front", "sign.soda", VINHO)
		colisor(m, 3.4, 6.5, 2.8, 0, -0.05)
	end

	function D.ice_cream_machine(m)
		b(m, 3, 0.3, 2.4, 0, 0.15, 0.2, C.inoxEscuro, M.Metal, "Foot")
		tinta(m, "cor", 1, b(m, 2.8, 4.4, 2.1, 0, 2.5, 0.35, ROSA, nil, "Body"))
		b(m, 2.4, 2, 0.08, 0, 3, -0.73, C.inox, M.Metal, "Panel")
		b(m, 2, 0.7, 0.7, 0, 3.7, -0.98, C.branco, nil, "Head")
		for i, x in { -0.6, 0, 0.6 } do
			cil(m, 0.24, 0.45, x, 3.2, -1.05, C.inoxEscuro, M.Metal, "Nozzle")
			b(m, 0.16, 0.5, 0.16, x, 4.1, -1.35, if i == 2 then VINHO else C.preto, nil, "Lever")
		end
		b(m, 2.4, 0.25, 0.9, 0, 1.75, -1.1, C.inox, M.Metal, "Tray")
		-- a casquinha gigante em cima
		tinta(m, "detalhe", 1, b(m, 3, 0.3, 2.3, 0, 4.85, 0.35, C.creme, nil, "Top"))
		for i = 0, 3 do
			cil(m, 0.7 + i * 0.35, 0.42, 0, 5.2 + i * 0.4, 0.35, if i % 2 == 0 then rgb(214, 152, 84) else rgb(228, 170, 100), nil, "Cone")
		end
		for i, d in { 2, 1.55, 1.05 } do
			P.cupula(m, d, 0.75, cf(0, 6.3 + i * 0.42, 0.35), if i == 2 then rgb(255, 214, 226) else C.creme, nil, "Cream")
		end
		bola(m, 0.45, 0, 8.4, 0.35, rgb(208, 40, 50), nil, "Cherry")
		escrito(b(m, 2.4, 0.6, 0.06, 0, 1.05, -0.73, C.creme, nil, "Label"), "Front", "sign.ice_cream", VINHO)
		colisor(m, 3, 5, 2.8, 0, -0.05)
	end

	function D.milkshake_machine(m)
		b(m, 3.4, 2.6, 2.4, 0, 1.3, 0.2, C.creme, nil, "Counter")
		tinta(m, "detalhe", 1, b(m, 3.42, 0.5, 2.42, 0, 0.9, 0.2, VINHO, nil, "Band"))
		b(m, 3.6, 0.25, 2.6, 0, 2.72, 0.2, C.inox, M.Metal, "Top")
		tinta(m, "cor", 1, b(m, 3, 2.4, 0.9, 0, 4.05, 0.85, MENTA, nil, "Body"))
		tinta(m, "cor", 0.85, b(m, 3, 0.7, 1.6, 0, 5.4, 0.45, MENTA, nil, "Head"))
		for i, cor in { rgb(255, 170, 196), rgb(150, 100, 70), rgb(255, 232, 170) } do
			local x = (i - 2) * 0.95
			cil(m, 0.16, 1.4, x, 4.5, -0.05, C.inox, M.Metal, "Spindle")
			cil(m, 0.62, 1, x, 3.35, -0.05, C.inox, M.Metal, "Mixer")
			-- copos prontos na frente
			cil(m, 0.5, 0.75, x, 3.22, -0.8, cor, nil, "Shake")
			P.cupula(m, 0.54, 0.3, cf(x, 3.6, -0.8), C.branco, nil, "Cream")
		end
		-- o copo gigante em cima
		cil(m, 1.2, 1.5, 0, 6.5, 0.45, rgb(255, 170, 196), nil, "BigShake")
		P.cupula(m, 1.4, 0.8, cf(0, 7.2, 0.45), C.branco, nil, "BigCream")
		bola(m, 0.4, 0.1, 8.05, 0.45, rgb(208, 40, 50), nil, "Cherry")
		P.empe(m, 0.16, 1.6, cf(-0.35, 7.8, 0.45) * giro(0, 0, rad(14)), VINHO, nil, "Straw")
		colisor(m, 3.6, 5.8, 2.6, 0, 0.2)
	end

	------------------------------------------------------------------ luzes, som e telas

	function D.string_lights(m)
		for _, s in { -1, 1 } do
			tinta(m, "cor", 0.8, cil(m, 1.8, 1.3, s * 4, 0.65, 0, C.madeira, M.WoodPlanks, "Barrel"))
			cil(m, 1.86, 0.2, s * 4, 1, 0, C.inoxEscuro, M.Metal, "Hoop")
			tinta(m, "cor", 1, cil(m, 0.35, 8.4, s * 4, 5.4, 0, C.madeira, M.Wood, "Post"))
			P.cupula(m, 1.7, 0.5, cf(s * 4, 1.25, 0), FOLHA, M.Grass, "Leaf")
			colisor(m, 1.8, 9.4, 1.8, s * 4)
		end
		local function altura(x) -- o fio faz uma barriga no meio
			return 8 + (x / 4) ^ 2 * 1.4
		end
		local CORES = { C.quente, rgb(255, 150, 130), rgb(150, 220, 255), rgb(255, 232, 120) }
		for i = 0, 5 do
			local x1, x2 = -4 + i * 8 / 6, -4 + (i + 1) * 8 / 6
			P.barra(m, CFrame.identity, v3(x1, altura(x1), 0), v3(x2, altura(x2), 0), 0.09, 0.09, C.preto, M.Fabric)
			local x = (x1 + x2) / 2
			local luz = bola(m, 0.6, x, altura(x) - 0.38, 0, CORES[i % 4 + 1], nil, "Bulb")
			if i == 1 or i == 4 then
				acesa(luz, 16, 0.6)
			else
				P.noturna(luz)
			end
		end
	end

	function D.radio(m)
		tinta(m, "cor", 1, b(m, 3, 0.25, 2, 0, 2.55, 0.4, C.madeira, M.Wood, "Top"))
		for _, x in { -1.25, 1.25 } do
			tinta(m, "cor", 0.75, b(m, 0.25, 2.45, 1.7, x, 1.22, 0.4, C.madeiraEscura, M.Wood, "Side"))
		end
		tinta(m, "cor", 0.75, b(m, 2.4, 0.2, 1.7, 0, 0.9, 0.4, C.madeiraEscura, M.Wood, "Shelf"))
		for i, cor in { VINHO, C.laranja, C.verde, C.creme, C.azul } do -- discos
			P.bloco(m, v3(0.12, 1.1, 1.1), cf(-0.8 + i * 0.27, 1.56, 0.35) * giro(0, 0, rad(-6)), cor, nil, "Record")
		end
		tinta(m, "detalhe", 1, b(m, 2.4, 1.35, 1, 0, 3.35, 0.4, VINHO, nil, "Radio"))
		b(m, 2.2, 1.1, 0.06, 0, 3.35, -0.12, C.creme, nil, "Face")
		botao(m, 0.9, 0.08, -0.55, 3.35, -0.18, C.marrom, M.Fabric, "Speaker")
		P.noturna(b(m, 0.95, 0.4, 0.06, 0.5, 3.57, -0.16, C.quente, nil, "Dial"))
		for _, x in { 0.25, 0.75 } do
			botao(m, 0.26, 0.14, x, 3.08, -0.2, C.latao, M.Metal, "Knob")
		end
		b(m, 1.5, 0.12, 0.2, 0, 4.08, 0.4, C.latao, M.Metal, "Handle")
		P.empe(m, 0.07, 1.6, cf(1, 4.7, 0.6) * giro(0, 0, rad(-20)), C.inox, M.Metal, "Antenna")
		colisor(m, 3, 4.1, 2, 0, 0.4)
	end

	function D.ceiling_fan(m)
		cil(m, 1.1, 0.25, 0, COBERTO - 0.12, 0, C.latao, M.Metal, "Mount")
		cil(m, 0.2, 1.3, 0, COBERTO - 0.8, 0, C.latao, M.Metal, "Rod")
		escolhe(tinta(m, "detalhe", 1, cil(m, 1.4, 0.55, 0, 12.2, 0, C.latao, nil, "Motor")))
		local pas = P.modelo(m, "Blades")
		local eixo = P.bloco(pas, v3(0.2, 0.2, 0.2), cf(0, 12, 0) * giro(rad(90), 0, 0), C.latao, M.Metal, "Axle")
		for i = 0, 3 do
			local g = cf(0, 12, 0) * giro(0, i * math.pi / 2, 0)
			tinta(m, "cor", 1, P.bloco(pas, v3(2.8, 0.1, 0.8), g * cf(2.1, 0, 0) * giro(rad(8), 0, 0), C.madeira, M.Wood, "Blade"))
		end
		pas.PrimaryPart = eixo
		pas:SetAttribute("Veloz", true)
		pas:AddTag("Blades")
		P.luz(bola(m, 0.9, 0, 11.7, 0, C.quente, M.Neon, "Bulb"), 20, 0.4)
		local poste = cil(m, 0.35, 11.3, 0, 5.65, 0, C.latao, M.Metal, "Support")
		poste.Transparency, poste.CastShadow = 1, false
	end

	function D.neon_sign(m)
		for _, x in { -2.8, 2.8 } do
			b(m, 1.2, 0.3, 2, x, 0.15, 0, C.preto, M.Metal, "Foot")
			b(m, 0.35, 7.4, 0.35, x, 3.9, 0.1, C.preto, M.Metal, "Post")
		end
		b(m, 7.2, 3.8, 0.3, 0, 5.6, 0, ESCURO, nil, "Board")
		for _, y in { 3.85, 7.35 } do
			tinta(m, "cor", 1, b(m, 6.9, 0.18, 0.2, 0, y, -0.2, rgb(255, 92, 120), M.Neon, "Tube1"))
		end
		for _, x in { -3.45, 3.45 } do
			tinta(m, "cor", 1, b(m, 0.18, 3.5, 0.2, x, 5.6, -0.2, rgb(255, 92, 120), M.Neon, "Tube1"))
		end
		-- um hambúrguer de néon e a palavra
		P.cupula(m, 1.9, 0.75, cf(-2.1, 5.85, -0.2), rgb(255, 178, 84), M.Neon, "Tube2").Size = v3(1.9, 1.5, 0.2)
		b(m, 2, 0.2, 0.2, -2.1, 5.62, -0.2, rgb(120, 230, 120), M.Neon, "Tube2")
		b(m, 1.8, 0.3, 0.2, -2.1, 5.28, -0.2, rgb(255, 120, 84), M.Neon, "Tube2")
		b(m, 1.8, 0.35, 0.2, -2.1, 4.85, -0.2, rgb(255, 178, 84), M.Neon, "Tube2")
		local quadro = b(m, 4, 2.2, 0.06, 1, 5.6, -0.16, ESCURO, nil, "Word")
		local r = escrito(quadro, "Front", "sign.open", rgb(130, 236, 255))
		r.Parent.LightInfluence = 0
		local brilho = P.bloco(m, v3(0.2, 0.2, 0.2), cf(0, 5.6, -0.6), ESCURO, nil, "Glow")
		brilho.Transparency = 1
		P.luz(brilho, 14, 0.7, rgb(255, 130, 150))
		colisor(m, 7.2, 7.5, 1.2)
	end

	-- o texto e os números da tela são de TelaObjetos
	function D.order_screen(m)
		for _, x in { -2.6, 2.6 } do
			b(m, 1.2, 0.3, 2, x, 0.15, 0.4, C.preto, M.Metal, "Foot")
			b(m, 0.4, 3.6, 0.4, x, 1.9, 0.4, C.preto, M.Metal, "Post")
		end
		tinta(m, "cor", 1, b(m, 7.4, 4.4, 0.5, 0, 5.6, 0.4, C.verde, nil, "Case"))
		b(m, 7.6, 0.25, 0.8, 0, 7.9, 0.3, C.latao, M.Metal, "Hood")
		escrito(tinta(m, "cor", 0.75, b(m, 6.9, 0.9, 0.08, 0, 7.2, 0.12, C.verdeEscuro, nil, "Header")), "Front", "sign.orders", C.creme)
		for i, x in { -1.75, 1.75 } do
			local tela = b(m, 3.3, 3, 0.08, x, 5.15, 0.12, ESCURO, nil, if i == 1 then "Waiting" else "Ready")
			local r = P.escrever(tela, "Front", "0", if i == 1 then C.laranja else rgb(140, 236, 140), nil, Enum.Font.FredokaOne)
			r.Name, r.Size, r.Position = "Number", roblox.UDim2.fromScale(0.9, 0.62), roblox.UDim2.fromScale(0.05, 0.3)
			r.Parent.LightInfluence = 0
			local nome = r:Clone()
			local codigo = if i == 1 then "sign.cooking" else "sign.ready"
			nome.Name, nome.Text, nome.TextColor3 = codigo, texto(codigo), C.creme
			nome:SetAttribute("Texto", codigo)
			nome.Size, nome.Position = roblox.UDim2.fromScale(0.9, 0.24), roblox.UDim2.fromScale(0.05, 0.06)
			nome.Parent = r.Parent
		end
		colisor(m, 7.4, 7.8, 1.2, 0, 0.4)
	end

	function D.arcade(m)
		tinta(m, "cor", 1, b(m, 2.8, 2.6, 2.2, 0, 1.3, 0.5, VINHO, nil, "Body"))
		tinta(m, "cor", 1, b(m, 2.8, 4.2, 1.4, 0, 4.7, 0.9, VINHO, nil, "Back"))
		for _, x in { -1.5, 1.5 } do
			tinta(m, "detalhe", 1, b(m, 0.2, 6.8, 2.4, x, 3.4, 0.5, C.azul, nil, "Side"))
		end
		P.bloco(m, v3(2.8, 0.2, 1.3), cf(0, 2.7, -0.75) * giro(rad(-10), 0, 0), C.preto, nil, "Panel")
		cil(m, 0.1, 0.5, -0.75, 3.05, -0.75, C.inox, M.Metal, "Stick")
		bola(m, 0.34, -0.75, 3.35, -0.75, rgb(230, 60, 60), nil, "Stick")
		for i, cor in { rgb(255, 210, 80), rgb(110, 210, 120), rgb(110, 180, 255) } do
			cil(m, 0.3, 0.12, -0.05 + i * 0.36, 2.86, -0.75 + (i % 2) * 0.15, cor, nil, "Button")
		end
		P.bloco(m, v3(2.6, 2.1, 0.1), cf(0, 4.2, 0.12) * giro(rad(-8), 0, 0), C.preto, nil, "Bezel")
		local tela = P.bloco(m, v3(2.2, 1.7, 0.06), cf(0, 4.2, 0.04) * giro(rad(-8), 0, 0), rgb(24, 28, 70), nil, "Screen")
		P.escrever(tela, "Front", "🍔", C.branco).Parent.LightInfluence = 0
		P.noturna(b(m, 2.7, 0.9, 1.9, 0, 6.3, 0.55, rgb(255, 214, 120), nil, "Marquee"))
		escrito(b(m, 2.6, 0.8, 0.06, 0, 6.3, -0.42, C.azul, nil, "Title"), "Front", "sign.arcade", C.creme)
		b(m, 0.9, 1.1, 0.06, 0, 1.3, -0.62, C.inoxEscuro, M.Metal, "CoinDoor")
		b(m, 0.12, 0.35, 0.04, 0, 1.45, -0.66, rgb(255, 90, 70), M.Neon, "CoinSlot")
		colisor(m, 3.2, 6.8, 2.6, 0, 0.4)
	end

	-- as imagens são de TelaObjetos
	function D.big_screen(m)
		for _, x in { -4.6, 4.6 } do
			b(m, 0.8, 8, 0.8, x, 4, 1, C.preto, M.Metal, "Post")
			b(m, 1.6, 0.4, 3, x, 0.2, 0.4, C.inoxEscuro, M.Metal, "Foot")
			b(m, 1.3, 2, 1.1, x, 1.4, -0.4, C.preto, nil, "Speaker")
			for _, q in { { 1.05, 0.9 }, { 0.6, 1.95 } } do
				botao(m, q[1] * 0.85, 0.1, x, q[2], -0.98, C.inoxEscuro, M.Fabric, "Cone")
			end
		end
		tinta(m, "cor", 1, b(m, 11.6, 6.6, 0.7, 0, 6, 0.6, ESCURO, nil, "Frame"))
		local tela = b(m, 11, 6, 0.08, 0, 6, 0.21, rgb(255, 190, 90), nil, "Screen")
		local r = P.escrever(tela, "Front", "🍔", C.branco)
		r.Parent.LightInfluence, r.Parent.PixelsPerStud = 0, 20
		r.Size, r.Position = roblox.UDim2.fromScale(0.9, 0.56), roblox.UDim2.fromScale(0.05, 0.06)
		local nome = r:Clone()
		nome.Name, nome.Text = "game.name", texto("game.name")
		nome:SetAttribute("Texto", "game.name")
		nome.Size, nome.Position = roblox.UDim2.fromScale(0.9, 0.26), roblox.UDim2.fromScale(0.05, 0.68)
		nome.Parent = r.Parent
		tinta(m, "detalhe", 1, b(m, 11.8, 0.3, 1, 0, 9.45, 0.55, C.laranja, nil, "Trim"))
		colisor(m, 11.6, 9.4, 2.4, 0, 0.3)
	end

	------------------------------------------------------------------ calçada e jardim

	function D.patio_umbrella(m)
		kit(m, "guardasol_1", cf(0, 0, 0), 1, { { VINHO, "cor", 1 }, { C.madeiraClara } })
		cil(m, 1.8, 0.3, 0, 0.15, 0, C.pedraEscura, M.Slate, "Foot")
		cil(m, 3.4, 0.2, 0, 2.7, 0, C.creme, nil, "Table")
		cil(m, 3.5, 0.1, 0, 2.6, 0, C.madeira, M.Wood, "Rim")
		cil(m, 0.7, 2.4, 0, 1.4, 0, C.madeira, M.Wood, "Column")
		for _, q in { { -2.8, 0 }, { 2.8, 0 }, { 0, -2.8 }, { 0, 2.8 } } do
			cil(m, 0.5, 1.4, q[1], 0.7, q[2], C.madeira, M.Wood, "Leg")
			tinta(m, "detalhe", 1, cil(m, 1.4, 0.3, q[1], 1.5, q[2], C.laranja, M.Fabric, "Stool"))
		end
		colisor(m, 3.4, 2.8, 3.4)
	end

	function D.potted_plants(m)
		kit(m, "vasopalma_1", cf(-2.4, 0, 0), 0.55, { { nil }, { VASO, "cor", 1 } })
		kit(m, "vasoflor_1", cf(0, 0, -0.3), 0.72, { { FLOR, "detalhe", 1 }, { nil }, { VASO, "cor", 1 } })
		kit(m, "vaso_1", cf(2.4, 0, 0), 0.74, { { nil }, { VASO, "cor", 1 } })
		colisor(m, 7, 3, 2)
	end

	function D.sidewalk_benches(m)
		for _, s in { -1, 1 } do
			kit(m, "banco_2", cf(s * 3.55, 0, 0.2), 0.78, { { C.madeiraClara, "cor", 1 }, { C.preto, "detalhe", 1 } })
			for _, x in { -1.15, 1.15 } do
				banco(m, 2, 1.3, s * 3.55 + x, 1.35, 0)
			end
			P.colisor(m, v3(4.7, 1.3, 0.3), cf(s * 3.55, 2, 1.1))
		end
		kit(m, "vasoflor_2", cf(0, 0, 0.2), 0.75, { { FLOR }, { nil }, { VASO } })
		colisor(m, 1.6, 2.6, 1.6, 0, 0.2)
	end

	function D.playground(m)
		local AMARELO, VERMELHO, AZUL = rgb(255, 206, 84), rgb(236, 92, 96), rgb(84, 170, 240)
		tinta(m, "detalhe", 1, b(m, 11.6, 0.24, 11.6, 0, 0.12, 0, rgb(126, 200, 140), M.Fabric, "Mat"))
		for i, q in { { 0, -1, 11.8, 0.3 }, { 0, 1, 11.8, 0.3 }, { -1, 0, 0.3, 11.8 }, { 1, 0, 0.3, 11.8 } } do
			b(m, q[3], 0.45, q[4], q[1] * 5.75, 0.22, q[2] * 5.75, if i % 2 == 0 then AMARELO else AZUL, nil, "Edge")
		end
		trazer(m, PARQUE:FindFirstChild("escorregador"), cf(-3.4, 0.24, 0), 0.62, { { AMARELO }, { VERMELHO, "cor", 1 }, { AZUL }, { rgb(110, 200, 130) } })
		trazer(m, PARQUE:FindFirstChild("gangorra"), cf(1.1, 0.24, -0.4) * giro(0, rad(90), 0), 0.62, { { AMARELO }, { VERMELHO, "cor", 1 } })
		-- caixa de areia, com balde e bola
		cil(m, 3.6, 0.5, 3.8, 0.4, 3.4, C.madeira, M.Wood, "SandBox")
		cil(m, 3.2, 0.1, 3.8, 0.68, 3.4, rgb(240, 214, 150), M.Sand, "Sand")
		cil(m, 0.7, 0.7, 3.3, 1, 3.9, AZUL, nil, "Bucket")
		P.cupula(m, 0.9, 0.55, cf(4.3, 0.7, 3), rgb(228, 198, 130), M.Sand, "Sand")
		bola(m, 1.1, 3.9, 0.8, -3.6, VERMELHO, nil, "Ball")
		colisor(m, 3.2, 6, 10, -3.4)
		colisor(m, 1, 1.5, 7.8, 1.1, -0.4)
		escolhe(m:FindFirstChild("Mat")).CanCollide = true
	end

	function D.fountain(m)
		local MARMORE = rgb(236, 232, 224)
		tinta(m, "cor", 0.85, cil(m, 11.8, 0.4, 0, 0.2, 0, C.pedra, M.Slate, "Step"))
		local fonte = ctx.vila:GetService("Workspace").Mapa.Praca.Fonte
		local copia = Instance.new("Model")
		for _, d in fonte:GetChildren() do
			if d:IsA("MeshPart") then
				d:Clone().Parent = copia
			end
		end
		-- a peça de vidro é a água de cima
		local pecas = trazer(m, copia, cf(0, 0.4, 0), v3(0.35, 0.55, 0.35), { { MARMORE, "cor", 1 }, { MARMORE, "cor", 0.94 }, { MARMORE } })
		for _, p in pecas do
			if p.Material == M.Glass then
				p.Color, p.Name = rgb(150, 214, 244), "Water"
			end
		end
		local agua = cil(m, 9.9, 0.12, 0, 1.55, 0, rgb(120, 196, 236), M.Glass, "Water")
		agua.Transparency = 0.25
		local bico = P.bloco(m, v3(0.3, 0.2, 0.3), cf(0, 5, 0), MARMORE, nil, "Spout")
		bico.Transparency = 1
		local jato = Instance.new("ParticleEmitter")
		jato.Name, jato.Rate, jato.LightInfluence = "Jet", 14, 1
		jato.Lifetime, jato.Speed = roblox.NumberRange.new(0.8, 1.1), roblox.NumberRange.new(6, 8)
		jato.Acceleration, jato.SpreadAngle = v3(0, -18, 0), roblox.Vector2.new(22, 22)
		jato.Color = roblox.ColorSequence.new(rgb(206, 238, 255))
		jato.Size = roblox.NumberSequence.new(0.35)
		jato.Transparency = roblox.NumberSequence.new(0.25)
		jato.Parent = bico
		colisor(m, 8.4, 5, 11.6)
		colisor(m, 11.6, 1.6, 8.4)
	end

	function D.red_carpet(m)
		escolhe(tinta(m, "cor", 1, b(m, 6, 0.4, 11.8, 0, 0, 0, rgb(178, 38, 46), M.Fabric, "Carpet")))
		for _, x in { -2.8, 2.8 } do
			tinta(m, "detalhe", 1, b(m, 0.3, 0.4, 11.8, x, 0.03, 0, OURO, M.Fabric, "Trim"))
			for _, z in { -5.5, 5.5 } do -- postes dourados nas pontas, sem corda: dá para entrar pelos lados
				local px = x * 1.25
				cil(m, 0.9, 0.2, px, 0.2, z, OURO, M.Metal, "PostFoot")
				cil(m, 0.22, 3, px, 1.7, z, OURO, M.Metal, "Post")
				bola(m, 0.5, px, 3.35, z, OURO, M.Metal, "PostTop")
			end
		end
	end

	function D.garden(m)
		tinta(m, "detalhe", 1, b(m, 11.8, 0.3, 11.8, 0, 0.1, 0, C.guia, M.Concrete, "Border"))
		b(m, 11.2, 0.3, 11.2, 0, 0.18, 0, rgb(92, 146, 60), M.Grass, "Lawn")
		for _, q in { { 11.4, 1.5 }, { 1.5, 11.4 } } do
			b(m, q[1], 0.1, q[2], 0, 0.36, 0, rgb(206, 190, 160), M.Cobblestone, "Path")
		end
		for i, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			local flor = if i % 2 == 1 then { FLOR, "cor", 1 } else { rgb(255, 206, 90) }
			kit(m, "canteiro_1", cf(q[1] * 3.2, 0.25, q[2] * 3.2), 0.78, { flor, { nil } })
		end
		cil(m, 4, 0.5, 0, 0.55, 0, C.guia, M.Concrete, "Bed")
		cil(m, 3.6, 0.1, 0, 0.82, 0, rgb(104, 74, 50), M.Ground, "Soil")
		kit(m, "arbustoflor_1", cf(0, 0.8, 0), 0.8, { { nil }, { rgb(255, 255, 250) } })
		colisor(m, 11.6, 1.6, 11.6)
	end

	-- origem = o meio da frente do lote; as vagas ficam em -Z
	function D.parking_roof(m)
		local ALTO, INICIO, FUNDO = 13, -6.6, 16
		local function barraZ(x, y, sx, sy)
			return P.bloco(m, v3(sx, sy, FUNDO + 1), cf(x, y + 0.75, INICIO - FUNDO / 2 + 0.5) * giro(rad(5.4), 0, 0), C.verdeEscuro, M.Metal, "Beam")
		end
		for i, x in { -37.7, -27, -16, -5.3, 5.3, 16, 26.7 } do
			escolhe(tinta(m, "cor", 0.75, b(m, 0.7, ALTO, 0.7, x, ALTO / 2, INICIO, C.verdeEscuro, M.Metal, "Post")))
			b(m, 1.2, 0.8, 1.2, x, 0.6, INICIO, C.guia, M.Concrete, "Foot")
			tinta(m, "cor", 0.75, barraZ(x, ALTO - 0.4, 0.45, 0.6))
			-- a mão-francesa que segura o balanço
			tinta(m, "cor", 0.75, P.barra(m, CFrame.identity, v3(x, ALTO - 4, INICIO), v3(x, ALTO + 0.1, INICIO - 5.5), 0.35, 0.35, C.verdeEscuro, M.Metal))
		end
		for i, v in ctx.Mapa.VAGAS do -- uma chapa para cada vaga
			local chapa = P.bloco(m, v3(10.9, 0.2, FUNDO + 1), cf(v.X, ALTO + 0.75, INICIO - FUNDO / 2 + 0.5) * giro(rad(5.4), 0, 0), if i % 2 == 0 then C.creme else C.verde, M.SmoothPlastic, "Panel")
			chapa.Transparency = 0.25
			escolhe(tinta(m, if i % 2 == 0 then "detalhe" else "cor", 1, chapa))
			acesa(b(m, 3, 0.2, 0.5, v.X, ALTO - 0.05, INICIO - 5, C.quente, nil, "Lamp"), 18, 0.5)
		end
	end

	-- origem = em cima da laje, no meio do maior salão
	function D.giant_burger(m)
		tinta(m, "cor", 1, cil(m, 10, 0.5, 0, 0.25, 0, VINHO, nil, "Plate"))
		tinta(m, "detalhe", 1, cil(m, 10.8, 0.25, 0, 0.12, 0, C.creme, nil, "PlateRim"))
		Predios.hamburguer(m, cf(0, 0.5, 0), 1.9)
		-- só o miolo se escolhe: o resto deixaria o dono sem alcançar os móveis de baixo, com o telhado escondido
		escolhe(b(m, 3, 5, 3, 0, 5, 0, VINHO, nil, "Pick")).Transparency = 1
		for i = 0, 3 do
			local a = rad(45 + i * 90)
			acesa(cil(m, 0.7, 0.3, math.cos(a) * 4.9, 0.6, math.sin(a) * 4.9, C.quente, nil, "Spot"), 12, 0.7)
		end
		local poste = cil(m, 1.4, 14.6, 0, -7.3, 0, C.preto, M.Metal, "Support")
		poste.Transparency, poste.CastShadow = 1, false
	end

	function D.fireworks(m)
		tinta(m, "cor", 1, b(m, 2.8, 1.5, 2, 0, 0.75, 0, C.madeira, M.WoodPlanks, "Crate"))
		for _, y in { 0.2, 1.4 } do
			tinta(m, "cor", 0.65, b(m, 2.9, 0.25, 2.1, 0, y, 0, C.madeiraEscura, M.Wood, "Band"))
		end
		for i, cor in { VINHO, C.laranja, C.azul, C.verde, rgb(136, 92, 190) } do
			local x, z = (i - 3) * 0.5, if i % 2 == 0 then 0.4 else -0.35
			cil(m, 0.44, 1.5, x, 2.1, z, cor, nil, "Tube")
			cil(m, 0.46, 0.14, x, 2.6, z, C.creme, nil, "Ring")
		end
		for _, s in { -1, 1 } do -- foguetes de enfeite, dos lados
			cil(m, 0.12, 2.6, s * 1.1, 2.3, 0.55, C.madeiraClara, M.Wood, "Stick")
			cil(m, 0.4, 1, s * 1.1, 3.4, 0.55, if s == 1 then VINHO else C.azul, nil, "Rocket")
			P.cupula(m, 0.5, 0.6, cf(s * 1.1, 3.9, 0.55), C.laranja, nil, "Nose")
		end
		escrito(b(m, 2, 0.8, 0.06, 0, 0.8, -1.06, C.creme, nil, "Label"), "Front", "sign.fireworks", VINHO)
		P.bloco(m, v3(0.2, 0.2, 0.2), cf(0, 3, 0), VINHO, nil, "Muzzle").Transparency = 1
		colisor(m, 2.9, 3, 2.1)
	end

	-- a figura de pedra é a reserva: ModuloObjetos põe o avatar do dono no lugar dela
	function D.owner_statue(m)
		tinta(m, "cor", 0.85, b(m, 7, 0.6, 7, 0, 0.3, 0, C.guia, M.Marble, "Step"))
		tinta(m, "cor", 0.95, b(m, 5.6, 0.6, 5.6, 0, 0.9, 0, C.guia, M.Marble, "Step"))
		tinta(m, "cor", 1, b(m, 4, 2.4, 4, 0, 2.4, 0, C.pedra, M.Marble, "Pedestal"))
		tinta(m, "cor", 0.85, b(m, 4.5, 0.4, 4.5, 0, 3.8, 0, C.guia, M.Marble, "Cap"))
		b(m, 3.4, 1.7, 0.12, 0, 2.4, -2.03, OURO, M.Metal, "PlaqueRim")
		escrito(b(m, 3.1, 1.4, 0.12, 0, 2.4, -2.08, C.marrom, nil, "Plaque"), "Front", "sign.boss", OURO)
		local f = P.modelo(m, "Figure")
		for _, x in { -0.55, 0.55 } do
			b(f, 1, 2, 1, x, 5, 0, OURO, M.Metal, "Leg")
		end
		b(f, 2.1, 2, 1, 0, 7, 0, OURO, M.Metal, "Torso")
		b(f, 1, 2, 1, -1.55, 7, 0, OURO, M.Metal, "Arm")
		P.bloco(f, v3(1, 2, 1), cf(1.55, 8.3, 0), OURO, M.Metal, "Arm")
		bola(f, 1.5, 0, 8.7, 0, OURO, M.Metal, "Head")
		cil(f, 1.3, 0.35, 1.55, 9.5, 0, OURO, M.Metal, "Burger")
		P.cupula(f, 1.3, 0.55, cf(1.55, 9.67, 0), OURO, M.Metal, "Burger")
		acesa(b(m, 0.9, 0.3, 0.5, 0, 1.35, -2.4, C.quente, nil, "Spot"), 12, 0.8)
		colisor(m, 5.6, 1.2, 5.6)
		colisor(m, 4.5, 4, 4.5)
	end

	------------------------------------------------------------------ dentro do restaurante

	function D.uniform(m)
		-- arara com três aventais e o chapéu; a cor escolhida é a da roupa da equipe
		for _, x in { -1.6, 1.6 } do
			b(m, 0.3, 0.2, 2, x, 0.1, 0.2, C.madeiraEscura, M.Wood, "Foot")
			cil(m, 0.2, 5.2, x, 2.7, 0.2, C.latao, M.Metal, "Post")
		end
		b(m, 3.4, 0.16, 0.16, 0, 5.2, 0.2, C.latao, M.Metal, "Rail")
		b(m, 3.4, 0.16, 1.2, 0, 0.9, 0.2, C.madeira, M.Wood, "Shelf")
		for i = -1, 1 do
			local g = cf(i, 4.25, 0.2) * giro(0, rad(24), 0)
			P.bloco(m, v3(0.7, 0.9, 0.16), g * cf(0, 0.5, 0), C.branco, M.Fabric, "Shirt")
			tinta(m, "cor", 1, P.bloco(m, v3(0.95, 1.9, 0.18), g * cf(0, -0.7, -0.03), rgb(46, 92, 138), M.Fabric, "Apron"))
			tinta(m, "detalhe", 1, P.bloco(m, v3(0.5, 0.45, 0.2), g * cf(0, -0.75, -0.05), C.laranja, M.Fabric, "Pocket"))
		end
		for i, x in { -0.9, 0.9 } do
			tinta(m, "detalhe", 1, cil(m, 1.1, 0.35, x, 1.15, 0.2, C.laranja, M.Fabric, "Hat"))
			P.cupula(m, 1.25, 0.5, cf(x, 1.3, 0.2), C.branco, nil, "HatTop")
		end
		colisor(m, 3.4, 5.3, 1.6, 0, 0.2)
	end

	function D.aquarium(m)
		tinta(m, "cor", 1, b(m, 7, 2.2, 2.6, 0, 1.1, 0.3, C.madeira, M.WoodPlanks, "Stand"))
		tinta(m, "cor", 0.65, b(m, 7.2, 0.25, 2.8, 0, 2.3, 0.3, C.madeiraEscura, M.Wood, "Top"))
		b(m, 6.7, 0.35, 2.3, 0, 2.6, 0.3, rgb(240, 214, 150), M.Sand, "Sand")
		local agua = b(m, 6.8, 2.7, 2.4, 0, 3.8, 0.3, rgb(110, 196, 236), nil, "Tank")
		agua.Transparency, agua.CastShadow = 0.72, false
		tinta(m, "cor", 0.65, b(m, 7, 0.35, 2.6, 0, 5.3, 0.3, C.madeiraEscura, M.Wood, "Hood"))
		local luz = b(m, 6.2, 0.1, 1.6, 0, 5.08, 0.3, rgb(214, 240, 255), M.Neon, "Light")
		P.luz(luz, 10, 0.5, rgb(170, 226, 255))
		for i, q in { { -2.8, 1.5 }, { -2.3, 1 }, { 2.7, 1.7 }, { 1.2, 0.9 } } do
			P.empe(m, 0.3, q[2], cf(q[1], 2.75 + q[2] / 2, 0.7) * giro(0, 0, rad(i * 5 - 12)), if i % 2 == 0 then rgb(120, 190, 90) else rgb(70, 150, 90), M.Grass, "Weed")
		end
		P.cupula(m, 1.5, 0.9, cf(-0.4, 2.75, 0.8), rgb(150, 140, 150), M.Slate, "Rock")
		-- os peixes nadam (TelaObjetos); o corpo aponta para -Z
		for i, cor in { rgb(255, 146, 50), rgb(255, 214, 80), rgb(90, 150, 255), rgb(255, 120, 150) } do
			local f = P.modelo(m, "Fish")
			local corpo = P.cupula(f, 0.62, 0.21, cf(-2.4 + i, 3.1 + i * 0.35, 0.1), cor, nil, "Body")
			corpo.Size = v3(0.2, 0.42, 0.66)
			local rabo = P.cunha(f, v3(0.08, 0.36, 0.3), corpo.CFrame * cf(0, 0, 0.42), cor, M.SmoothPlastic, "Tail")
			rabo.CastShadow = false
			f.PrimaryPart = corpo
		end
		colisor(m, 7.2, 5.4, 2.8, 0, 0.3)
	end

	local QUADROS = { { "🍔", rgb(255, 214, 120) }, { "🍟", rgb(214, 82, 70) }, { "🥤", rgb(126, 198, 214) }, { "🌽", rgb(120, 178, 96) }, { "🐮", rgb(240, 200, 210) } }
	function D.picture_wall(m)
		for _, x in { -3, 3 } do
			b(m, 0.6, 0.3, 1.6, x, 0.15, 1.1, C.madeiraEscura, M.Wood, "Foot")
		end
		tinta(m, "detalhe", 1, b(m, 7.6, 6.6, 0.3, 0, 3.5, 1.6, rgb(236, 224, 200), M.Plaster, "Panel"))
		tinta(m, "cor", 0.65, b(m, 7.8, 0.35, 0.5, 0, 6.9, 1.6, C.madeiraEscura, M.Wood, "Rail"))
		tinta(m, "cor", 0.65, b(m, 7.8, 1, 0.5, 0, 0.7, 1.6, C.madeiraEscura, M.Wood, "Rail"))
		for i, q in { { -2.35, 5.3, 2.3, 1.9 }, { 0.2, 5.4, 2.1, 2.1 }, { 2.55, 5.2, 1.9, 1.9 }, { -1.3, 2.9, 2.6, 2.2 }, { 1.7, 2.9, 2.6, 2.1 } } do
			tinta(m, "cor", 1, b(m, q[3], q[4], 0.16, q[1], q[2], 1.38, C.madeira, M.Wood, "Frame"))
			local tela = b(m, q[3] - 0.35, q[4] - 0.35, 0.06, q[1], q[2], 1.29, QUADROS[i][2], nil, "Canvas")
			P.escrever(tela, "Front", QUADROS[i][1], C.branco)
		end
		colisor(m, 7.8, 7, 0.8, 0, 1.5)
	end

	------------------------------------------------------------------ decoração

	function D.decor_plant(m)
		movel(m, "planta_moderna", cf(0, 0, 0), 1.25, { { C.verde, "cor", 1 } })
		colisor(m, 1.8, 4, 1.8)
	end
	function D.decor_bush(m)
		tinta(m, "detalhe", 1, b(m, 3, 1, 3, 0, 0.5, 0, C.madeira, M.WoodPlanks, "Box"))
		b(m, 2.7, 0.1, 2.7, 0, 1.02, 0, rgb(96, 66, 46), M.Ground, "Soil")
		kit(m, "arbustoflor_1", cf(0, 0.9, 0), 0.85, { { nil }, { rgb(255, 190, 216), "cor", 1 } })
		colisor(m, 3, 3.4, 3)
	end
	function D.decor_flower_box(m)
		kit(m, "floreira_1", cf(0, 0, 0), 0.9, { { FLOR, "cor", 1 }, { nil }, { C.madeira, "detalhe", 1 } })
		colisor(m, 3.6, 2, 1.9)
	end
	function D.decor_flower_pot(m)
		kit(m, "vasoflor_2", cf(0, 0, 0), 1.05, { { FLOR, "cor", 1 }, { nil }, { VASO, "detalhe", 1 } })
		colisor(m, 2.2, 3.6, 2.2)
	end
	function D.decor_palm(m)
		kit(m, "vasopalma_1", cf(0, 0, 0), v3(0.68, 0.98, 0.68), { { nil }, { VASO, "cor", 1 } })
		colisor(m, 1.6, 4.5, 1.6)
	end
	function D.decor_floor_lamp(m)
		movel(m, "luminaria_chao_moderna", cf(0, 0, 0), 1.05, { { C.creme, "detalhe", 1 }, { C.inox }, { C.verde, "cor", 1 } })
		acesa(bola(m, 0.8, 0, 5.1, 0, C.quente, nil, "Bulb"), 16, 0.7)
		colisor(m, 1.6, 6, 1.6)
	end
	function D.decor_side_table(m)
		movel(m, "comoda_madeira", cf(0, 0, 0.5), 0.8, { { C.madeiraClara, "cor", 1 }, { C.verdeEscuro, "detalhe", 1 }, { C.latao } })
		movel(m, "abajur_madeira", cf(-0.6, 2.72, 0.5), 0.9, { { C.madeira, "cor", 0.75 }, { C.creme } })
		acesa(bola(m, 0.5, -0.6, 4.35, 0.5, C.quente, nil, "Bulb"), 12, 0.6)
		-- livrinhos ao lado
		for i, cor in { VINHO, C.laranja } do
			P.bloco(m, v3(0.9, 0.18, 0.65), cf(0.85, 2.63 + i * 0.18, 0.45) * giro(0, rad(i * 14), 0), cor, nil, "Book")
		end
		colisor(m, 3.2, 2.8, 1.6, 0, 0.5)
	end
	function D.decor_bookshelf(m)
		movel(m, "estante_madeira", cf(0, 0, 1), 0.95, { { C.madeiraClara, "cor", 1 }, { nil }, { C.verdeEscuro, "detalhe", 1 } })
		colisor(m, 3.8, 6.6, 1.5, 0, 1)
	end
	function D.decor_sofa(m)
		movel(m, "sofa_2_fofa", cf(0, 0, 0.1), 1.15, { { C.creme, "cor", 1 }, { rgb(232, 110, 90), "detalhe", 1 }, { C.madeiraEscura } })
		for _, x in { -1.35, 1.35 } do
			banco(m, 2.3, 1.6, x, 1.9, -0.4)
		end
		colisor(m, 6.9, 1.7, 3.2, 0, 0.2)
		P.colisor(m, v3(6.6, 1.7, 0.7), cf(0, 2.55, 1.4))
	end
	function D.decor_mirror(m)
		local pecas = movel(m, "espelho_madeira", cf(0, 0, 0.8), 1.05, { { C.madeiraClara, "cor", 1 } })
		for i = 2, #pecas do
			pecas[i].Reflectance = 0.35
		end
		colisor(m, 2.4, 6, 1, 0, 0.8)
	end
	function D.decor_easel(m)
		for _, x in { -1, 1 } do
			P.barra(m, CFrame.identity, v3(x, 0, -0.5), v3(x * 0.25, 5.2, 0.35), 0.2, 0.2, C.madeira, M.Wood)
		end
		P.barra(m, CFrame.identity, v3(0, 0, 1.5), v3(0, 5, 0.4), 0.2, 0.2, C.madeira, M.Wood)
		b(m, 2.6, 0.2, 0.5, 0, 1.75, -0.3, C.madeira, M.Wood, "Ledge")
		local g = cf(0, 3.1, -0.12) * giro(rad(-9), 0, 0)
		tinta(m, "cor", 1, P.bloco(m, v3(3, 2.4, 0.16), g, C.madeiraEscura, M.Wood, "Frame"))
		tinta(m, "detalhe", 1, P.bloco(m, v3(2.6, 2, 0.06), g * cf(0, 0, -0.1), rgb(150, 206, 236), nil, "Canvas"))
		-- um campo com sol
		P.bloco(m, v3(2.6, 0.8, 0.04), g * cf(0, -0.6, -0.14), rgb(120, 178, 96), nil, "Paint")
		P.empe(m, 0.6, 0.05, g * cf(0.7, 0.45, -0.14) * giro(rad(90), 0, 0), rgb(255, 214, 90), nil, "Paint")
		P.bloco(m, v3(0.7, 0.55, 0.05), g * cf(-0.55, -0.1, -0.15), VINHO, nil, "Paint")
		P.bloco(m, v3(0.5, 0.5, 0.045), g * cf(-0.55, 0.17, -0.15) * giro(0, 0, rad(45)), C.creme, nil, "Paint")
		colisor(m, 2.8, 5, 1.6, 0, 0.4)
	end
	function D.decor_divider(m)
		for i = 0, 3 do -- biombo de quatro folhas em zigue-zague
			local g = cf(-2.75 + i * 1.83, 0, 0) * giro(0, rad(if i % 2 == 0 then 24 else -24), 0)
			tinta(m, "cor", 1, P.bloco(m, v3(2, 6.4, 0.2), g * cf(0, 3.4, 0), C.madeira, M.Wood, "Frame"))
			tinta(m, "detalhe", 1, P.bloco(m, v3(1.6, 5.2, 0.26), g * cf(0, 3.6, 0), C.creme, M.Fabric, "Cloth"))
			P.bloco(m, v3(0.8, 0.8, 0.3), g * cf(0, 4.4, 0) * giro(0, 0, rad(45)), if i % 2 == 0 then C.verde else C.laranja, M.Fabric, "Pattern")
			P.bloco(m, v3(1.9, 0.25, 0.3), g * cf(0, 0.13, 0), C.madeiraEscura, M.Wood, "Foot")
		end
		colisor(m, 7.5, 6.6, 1.2)
	end

	function D.decor_rug_striped(m)
		escolhe(tinta(m, "cor", 1, b(m, 7.6, 0.36, 7.2, 0, 0, 0, C.verdeEscuro, M.Fabric, "Rug")))
		for i = -3, 3 do
			tinta(m, "detalhe", if i % 2 == 0 then 1 else 0.86, b(m, 0.5, 0.36, 7.2, i * 1.05, 0.03, 0, C.creme, M.Fabric, "Stripe"))
		end
		for _, z in { -3.75, 3.75 } do
			b(m, 7.4, 0.34, 0.3, 0, 0, z, C.creme, M.Fabric, "Fringe")
		end
	end
	function D.decor_rug_modern(m)
		for i, q in { { 7.8, "cor", 1 }, { 7, "detalhe", 1 }, { 6.4, "cor", 0.8 }, { 3, "detalhe", 1 } } do
			local g = cf(0, (i - 1) * 0.03, 0) * giro(0, rad(if i == 4 then 45 else 0), 0)
			local p = tinta(m, q[2], q[3], P.bloco(m, v3(q[1], 0.36, q[1]), g, if q[2] == "cor" then C.verde else C.laranja, M.Fabric, "Rug"))
			p.CanQuery = i == 1
		end
	end
	function D.decor_rug_round(m)
		for i, d in { 7.8, 6.2, 4.4, 2.4 } do
			local p = tinta(m, if i % 2 == 1 then "cor" else "detalhe", 1, cil(m, d, 0.36, 0, (i - 1) * 0.03, 0, if i % 2 == 1 then rgb(232, 110, 90) else C.creme, M.Fabric, "Rug"))
			p.CanQuery = i == 1
		end
	end

	function D.decor_flower_arch(m)
		for _, s in { -1, 1 } do
			tinta(m, "detalhe", 0.8, b(m, 2, 1.3, 2, s * 4, 0.65, 0, C.madeira, M.WoodPlanks, "Box"))
			P.cupula(m, 2.2, 0.8, cf(s * 4, 1.2, 0), FOLHA, M.Grass, "Leaf")
			tinta(m, "detalhe", 1, b(m, 0.6, 5.2, 0.6, s * 4, 3.8, 0, C.madeira, M.Wood, "Post"))
			colisor(m, 2, 6.4, 2, s * 4)
		end
		local function ponto(k) -- meia volta de um poste ao outro
			local a = math.pi * (1 - k)
			return v3(math.cos(a) * 4, 6.2 + math.sin(a) * 3.2, 0)
		end
		for i = 0, 6 do
			local a, c = ponto(i / 7), ponto((i + 1) / 7)
			P.bloco(m, v3(1, 1, (c - a).Magnitude + 0.5), CFrame.lookAt((a + c) / 2, c), FOLHA, M.Grass, "Leaf")
			for j = 0, 1 do
				local q = ponto((i + 0.25 + j * 0.5) / 7)
				local flor = P.bola(m, 0.75, cf(q.X, q.Y, q.Z + (if j == 0 then -0.5 else 0.5)), if j == 0 then FLOR else C.creme, nil, "Flower")
				if j == 0 then
					tinta(m, "cor", 1, flor)
				end
			end
		end
	end

	for _, item in ctx.Catalogo.ITENS do
		if D[item.id] then
			ctx.guardar(item.id, D[item.id], item.largura, item.fundo)
		end
	end
	-- a cobertura das vagas é o único objeto fora da planta: fica no mapa só enquanto se confere o caminho do delivery
	-- e as marcas do pedido urgente
	local coberturas = P.pasta(ctx.mundo, "ParkingRoofs")
	for n = 1, ctx.Mapa.LOTES do
		local m = ctx.moldes:FindFirstChild("parking_roof"):Clone()
		P.levar(m, ctx.Mapa.lote(n) * cf(0, 0, -ctx.Mapa.LOTE / 2))
		m.Parent = coberturas
	end
	table.insert(ctx.conferir, function()
		coberturas:Destroy()
	end)
end
