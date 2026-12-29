-- Peças do mapa e moldes de "veiculos". Quem chama é montar-mapa.luau (veja lá o que vem em `ctx`).
-- O carro e a bicicleta são os do Vila Feliz, com as medidas de lá: VehicleSeat "Volante_Assento", bancos "Carona1"...,
-- soldas "Eixo" (rodas), "Guidao", "Volante" e "Pedal", e o jeito de dirigir nos atributos (Cliente/Dirigir).
local roblox = require("@lune/roblox")
local P = require("../pecas")
local Vector3, CFrame, Enum, Instance = roblox.Vector3, roblox.CFrame, roblox.Enum, roblox.Instance
local v3, cf, M, C = Vector3.new, CFrame.new, Enum.Material, P.COR

local function convite(pai, nome, codigo, distancia, ctx)
	local p = Instance.new("ProximityPrompt")
	p.Name, p.ActionText, p.ObjectText = nome, ctx.texto(codigo), ""
	p.MaxActivationDistance, p.RequiresLineOfSight = distancia, false
	p:SetAttribute("Texto", codigo)
	p.Parent = pai
	return p
end

local function molde(ctx, id)
	local m = ctx.VEICULOS:FindFirstChild(id):Clone()
	m.Name = "veiculo_" .. id
	m:SetAttribute("Tipo", id)
	m:AddTag("Vehicle") -- é o que a barreira do lote reconhece
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanTouch = false -- encostar não senta: quem põe no banco é o servidor
		end
	end
	local chassi = m:FindFirstChild("Chassi")
	assert(chassi and chassi.Anchored and m:FindFirstChild("Volante_Assento"), "veículo sem chassi: " .. id)
	m.PrimaryPart = chassi
	convite(chassi, "Drive", "vehicles.drive", chassi.Size.Z / 2 + 6, ctx)
	if m:FindFirstChild("Carona1") then
		convite(chassi, "Ride", "vehicles.ride", chassi.Size.Z / 2 + 6, ctx)
	end
	m.Parent = ctx.moldes
end

return function(ctx)
	molde(ctx, "bicicleta")
	molde(ctx, "carro")

	-- o que se leva no pedido urgente: a caixinha do hambúrguer, com um selo laranja
	local m = P.modelo(ctx.itens, "urgente")
	local caixa = P.bloco(m, v3(1.4, 0.8, 1.4), CFrame.identity, C.creme, nil, "Caixa") -- o jogo empilha por ela
	caixa.Transparency, caixa.CastShadow = 1, false
	P.bloco(m, v3(1.3, 0.42, 1.3), cf(0, -0.19, 0), C.telha, nil, "Fundo")
	P.bloco(m, v3(1.4, 0.36, 1.4), cf(0, 0.2, 0), C.creme, nil, "Tampa")
	P.bloco(m, v3(0.3, 0.38, 1.42), cf(0, 0.2, 0), C.telha, nil, "Faixa")
	P.empe(m, 0.62, 0.05, cf(0, 0.4, 0), C.laranja, nil, "Selo")
	m.PrimaryPart = caixa
	m:SetAttribute("Largura", 1.3)
	m:SetAttribute("Passo", 0.78)

	-- em frente à porta da loja: um tapete redondo que chama e, ao lado de cada vitrine, a plaquinha do preço
	local Regras = ctx.modulo("RegrasVeiculos")
	local g = ctx.loja
	local loja = P.modelo(ctx.praca, "VehicleShop")
	local tapete = g * cf(0, 0, -7)
	assert((tapete.Position * v3(1, 0, 1) - Regras.LOJA).Magnitude < 0.1, "a loja saiu do lugar")
	P.empe(loja, 5.6, 0.12, tapete * cf(0, 0.47, 0), C.laranja, M.SmoothPlastic, "Mat")
	P.empe(loja, 4.8, 0.12, tapete * cf(0, 0.51, 0), C.creme, M.SmoothPlastic, "Mat")
	local ponto = P.bloco(loja, v3(1, 1, 1), tapete * cf(0, 3.5, 0), C.creme, nil, "Spot")
	ponto.Transparency, ponto.CastShadow = 1, false
	convite(ponto, "VehicleShop", "vehicles.open", 12, ctx)
	-- as marcas do pedido urgente: nenhuma peça em cima, e nenhum veículo do delivery passando por elas
	table.insert(ctx.conferir, function()
		local Entregas = ctx.modulo("RegrasEntregas")
		local partes = P.partes(ctx.mundo)
		for i, d in Regras.DESTINOS do
			for _, p in partes do
				local s, l = p.Size / 2, p.CFrame:PointToObjectSpace(d.onde + v3(0, 3, 0))
				local longe = v3(math.max(math.abs(l.X) - s.X, 0), math.max(math.abs(l.Y) - s.Y, 0), math.max(math.abs(l.Z) - s.Z, 0)).Magnitude
				assert(longe > 1.8 or p.Name == "VehicleWall", `marca {i} do pedido urgente em cima de {p.Name}`)
			end
			for _, q in Entregas.VEICULOS do
				for n = 1, ctx.Mapa.LOTES do
					for t = 0, q.viagem, 0.3 do
						local x, z, dx, dz = Entregas.onde(q.chave, n, 0, q.viagem, t)
						if x then
							local a, b = d.onde.X - x, d.onde.Z - z
							local fora = v3(math.max(math.abs(a * dz - b * dx) - q.larg / 2, 0), 0, math.max(math.abs(a * dx + b * dz) - q.comp / 2, 0)).Magnitude
							assert(fora > Regras.MARCA, `marca {i} do pedido urgente no caminho do delivery ({q.chave}, lote {n})`)
						end
					end
				end
			end
		end
	end)
	for id, x in { carro = -9.4, bicicleta = 9.6 } do
		local lugar = g * cf(x, 0.42, if id == "carro" then -11.8 else -9)
		P.empe(loja, 1.2, 0.15, lugar * cf(0, 0.07, 0), C.preto, M.Metal, "PriceSign")
		P.empe(loja, 0.22, 2.4, lugar * cf(0, 1.2, 0), C.preto, M.Metal, "PriceSign")
		local placa = P.bloco(loja, v3(3.4, 1.4, 0.2), lugar * cf(0, 2.9, 0), C.verdeEscuro, M.Wood, "PriceSign")
		P.escrever(placa, "Front", "$" .. tostring(Regras.tipo(id).preco):reverse():gsub("(%d%d%d)(%d)", "%1,%2"):reverse(), C.creme)
	end
end
