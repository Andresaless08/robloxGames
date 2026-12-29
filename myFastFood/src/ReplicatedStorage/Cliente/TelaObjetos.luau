-- O que se mexe nos objetos entre as famas, nos 6 lotes: peixes, telas, néon, fogos, rádio e a roupa da equipe.
-- Só enfeite, e só perto da câmera. O servidor copia os moldes; aqui se acha cada um pelo nome (o id do Catalogo).
-- O ventilador gira sozinho (etiqueta "Blades", em Cenario) e a água da fonte já vem no molde.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Construir = require(script.Parent:WaitForChild("Construir"))

local TelaObjetos = {}

local cf, v3, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local MUSICA = "rbxassetid://9043887091" -- "Lo-fi Chill A", da biblioteca livre da Roblox

-- [id] = { longe = até onde anima (studs), cada = segundos entre um passo e outro (0 = todo quadro),
--          montar = função(modelo, lote, ctx) que devolve passo(agora) e, se precisar, fim() }
local VIVOS: { [string]: any } = {}

local function rotulo(m: Instance, peca: string): TextLabel?
	local p = m:FindFirstChild(peca)
	return p and p:FindFirstChildWhichIsA("TextLabel", true)
end

VIVOS.aquarium = { longe = 70, cada = 0, montar = function(m: Model)
	local peixes = {}
	for _, d in m:GetChildren() do
		if d.Name == "Fish" then
			table.insert(peixes, d)
		end
	end
	return function(agora: number)
		local g = m:GetPivot()
		for i, f in peixes do -- cada um dá a volta no seu ritmo, de lados trocados
			local a = (agora * (0.35 + i * 0.09) + i * 1.7) * (if i % 2 == 0 then -1 else 1)
			local onde = v3(math.sin(a) * 2.5, 2.9 + i * 0.36 + math.sin(agora + i) * 0.1, 0.3 + math.cos(a) * 0.55)
			local rumo = v3(math.cos(a) * 2.5, 0, -math.sin(a) * 0.55) * (if i % 2 == 0 then -1 else 1)
			f:PivotTo(g * CFrame.lookAt(onde, onde + rumo))
		end
	end
end }

-- um joguinho: o hambúrguer foge das batatas que caem
VIVOS.arcade = { longe = 45, cada = 0.05, montar = function(m: Model)
	local heroi = rotulo(m, "Screen")
	if not heroi then
		return nil
	end
	local batata = heroi.Parent:FindFirstChild("Falling") :: TextLabel?
	if not batata then
		local nova = heroi:Clone()
		nova.Name, nova.Text, nova.Size = "Falling", "🍟", UDim2.fromScale(0.22, 0.26)
		nova.Parent = heroi.Parent
		batata = nova
	end
	heroi.Size = UDim2.fromScale(0.26, 0.32)
	return function(agora: number)
		local volta = agora / 1.4
		local k, n = volta % 1, volta // 1
		local alvo = (n * 0.37) % 1 -- onde a batata cai desta vez
		batata.Position = UDim2.fromScale(alvo * 0.76, k * 1.1 - 0.25)
		heroi.Position = UDim2.fromScale((0.5 + math.sin(agora * 1.7) * 0.48) * 0.72, 0.64 - math.abs(math.sin(agora * 5)) * 0.1)
	end
end }

local CENAS = {
	{ "🍔", "game.name", rgb(255, 176, 70) },
	{ "🍟", "sign.show1", rgb(206, 72, 62) },
	{ "🥤", "sign.show2", rgb(52, 150, 170) },
	{ "😋", "sign.show3", rgb(104, 168, 88) },
}
VIVOS.big_screen = { longe = 130, cada = 0.25, montar = function(m: Model, _lote: number, ctx: any)
	local tela, figura = m:FindFirstChild("Screen") :: BasePart?, nil
	local nome = tela and tela:FindFirstChild("game.name", true) :: TextLabel?
	for _, d in if tela then tela:GetDescendants() else {} do
		if d:IsA("TextLabel") and d ~= nome then
			figura = d
		end
	end
	if not tela or not nome or not figura then
		return nil
	end
	local antes = 0
	return function(agora: number)
		local n = agora // 5 % #CENAS + 1
		if n ~= antes then
			antes = n
			figura.Text, nome.Text, tela.Color = CENAS[n][1], ctx.t(CENAS[n][2]), CENAS[n][3]
		end
	end
end }

-- o hambúrguer apaga um instante, devagar: nada de pisca-pisca forte
VIVOS.neon_sign = { longe = 130, cada = 0.2, montar = function(m: Model)
	local antes: boolean? = nil
	return function(agora: number)
		local aceso = agora % 6 < 4.8
		if aceso ~= antes then
			antes = aceso
			for _, d in m:GetChildren() do
				if d.Name == "Tube2" then
					(d :: BasePart).Material = if aceso then Enum.Material.Neon else Enum.Material.SmoothPlastic
				end
			end
		end
	end
end }

-- os pedidos de verdade daquele restaurante
VIVOS.order_screen = { longe = 90, cada = 0.5, montar = function(m: Model, lote: number, ctx: any)
	local faltam, prontos = m:FindFirstChild("Waiting"), m:FindFirstChild("Ready")
	local a = faltam and faltam:FindFirstChild("Number", true) :: TextLabel?
	local b = prontos and prontos:FindFirstChild("Number", true) :: TextLabel?
	if not a or not b then
		return nil
	end
	return function()
		local e = ctx.cozinha(lote)
		a.Text = tostring(e and e.m and e.m.total or 0)
		b.Text = tostring(e and e.k and e.k.lanches or 0)
	end
end }

VIVOS.radio = { longe = 60, cada = 1, montar = function(m: Model)
	local caixa = m:FindFirstChild("Radio")
	if not caixa then
		return nil
	end
	local som = Instance.new("Sound")
	som.Name, som.SoundId, som.Looped, som.Volume = "Music", MUSICA, true, 0.22
	som.RollOffMode, som.RollOffMinDistance, som.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 7, 45
	som.Parent = caixa
	som:Play()
	return function() end, function()
		som:Destroy()
	end
end }

-- Um foguete a cada meio minuto, na mesma hora para todos os aparelhos. Sem som: ninguém leva susto.
local ENTRE = 32
local CORES = { rgb(255, 120, 110), rgb(255, 214, 100), rgb(120, 220, 150), rgb(120, 190, 255), rgb(214, 150, 255) }
local function foguete(de: Vector3, cor: Color3)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size = "Firework", Enum.PartType.Ball, Vector3.one * 0.6
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Position = Enum.Material.Neon, cor, de
	p.Parent = workspace
	Debris:AddItem(p, 5)
	TweenService:Create(p, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = de + v3(0, 30, 0) }):Play()
	task.wait(1.3)
	local flor = Instance.new("ParticleEmitter")
	flor.Enabled, flor.LightEmission, flor.LightInfluence = false, 1, 0
	flor.Color = ColorSequence.new(cor, Color3.new(1, 1, 1))
	flor.Size = NumberSequence.new(1.4, 0)
	flor.Lifetime, flor.Speed = NumberRange.new(1.1, 1.8), NumberRange.new(11, 14)
	flor.SpreadAngle, flor.Drag, flor.Acceleration = Vector2.new(180, 180), 1.6, v3(0, -5, 0)
	flor.Parent = p
	flor:Emit(45)
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness = cor, 40, 1.2
	luz.Parent = p
	TweenService:Create(luz, TweenInfo.new(1.4), { Brightness = 0 }):Play()
	p.Transparency = 1
end
VIVOS.fireworks = { longe = 220, cada = 0.5, montar = function(m: Model, lote: number)
	local boca = m:FindFirstChild("Muzzle") :: BasePart?
	if not boca then
		return nil
	end
	local vez: number? = nil
	return function(agora: number)
		local n = (agora + lote * 5) // ENTRE -- os lotes não soltam juntos
		if vez and n ~= vez then
			task.spawn(foguete, boca.Position, CORES[(n + lote) % #CORES + 1])
		end
		vez = n
	end
end }

-- em cima do telhado: some junto com ele; construindo, fica quase transparente
VIVOS.giant_burger = { longe = 260, cada = 0.2, montar = function(m: Model, lote: number, ctx: any)
	local antes = 0
	return function()
		local estado = ctx.estado()
		local raiz = m.Parent and m.Parent.Parent
		local telhado = raiz and raiz:FindFirstChild("Roof")
		local laje = telhado and telhado:FindFirstChild("Slab") :: BasePart?
		local some = if Construir.ativo and estado and estado.lote == lote then 0.75
			elseif laje then laje.LocalTransparencyModifier else 0
		if some ~= antes then
			antes = some
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = some
				end
			end
		end
	end
end }

-- Uniforme: enquanto a arara está no restaurante, a equipe usa o avental e o chapéu das cores dela.
local EQUIPE = { garcom = true }
for _, a in Progresso.AREAS do
	EQUIPE[a.area] = true
end
local function vestir(lote: number, avental: Color3?, chapeu: Color3?)
	local palco = workspace:FindFirstChild("Crowd")
	local gente = palco and palco:FindFirstChild("Lot" .. lote)
	for _, pessoa in if gente then gente:GetChildren() else {} do
		for _, p in if EQUIPE[pessoa.Name] then pessoa:GetChildren() else {} do
			local solda = p.Name == "Wear" and p:FindFirstChildOfClass("Weld")
			if solda and solda.Part0 then
				local cor = if solda.Part0.Name ~= "Head" then avental
					elseif solda.C0.Y >= 0.6 and solda.C0.Y < 0.8 then chapeu -- acima do cabelo, abaixo do topo
					else nil
				local original = p:GetAttribute("Original")
				if cor and not original then
					p:SetAttribute("Original", p.Color)
				end
				if cor or original then
					p.Color = cor or original
				end
			end
		end
	end
end
VIVOS.uniform = { longe = 200, cada = 1, montar = function(m: Model, lote: number)
	local avental, bolso = m:FindFirstChild("Apron") :: BasePart?, m:FindFirstChild("Pocket") :: BasePart?
	if not avental or not bolso then
		return nil
	end
	return function()
		vestir(lote, avental.Color, bolso.Color)
	end, function()
		vestir(lote, nil, nil)
	end
end }

------------------------------------------------------------------ achar os objetos e dar vida

function TelaObjetos.iniciar(ctx: any)
	local todos: { [Model]: any } = {}
	local function chegou(m: Instance, lote: number)
		if VIVOS[m.Name] and m:IsA("Model") then
			todos[m] = { tipo = VIVOS[m.Name], lote = lote, proximo = 0, cria = os.clock() + 0.5 } -- espera chegar inteiro
		end
	end
	local function largar(q: any)
		if q.fim then
			q.fim()
		end
		q.passo, q.fim, q.montado = nil, nil, false
	end
	local function cuidar(raiz: Instance)
		local lote = tonumber(string.match(raiz.Name, "%d+$"))
		local pecas = raiz:WaitForChild("Pieces", 60)
		if not lote or not pecas then
			return
		end
		pecas.ChildAdded:Connect(function(m)
			chegou(m, lote)
		end)
		pecas.ChildRemoved:Connect(function(m)
			local q = todos[m :: any]
			if q then
				todos[m :: any] = nil
				largar(q)
			end
		end)
		for _, m in pecas:GetChildren() do
			chegou(m, lote)
		end
	end
	local restaurantes = workspace:WaitForChild("Restaurants")
	restaurantes.ChildAdded:Connect(cuidar)
	-- o dono saiu: a pasta inteira vai embora de uma vez
	restaurantes.ChildRemoved:Connect(function(raiz)
		for m, q in todos do
			if q.lote == tonumber(string.match(raiz.Name, "%d+$")) then
				todos[m] = nil
				largar(q)
			end
		end
	end)
	for _, raiz in restaurantes:GetChildren() do
		task.spawn(cuidar, raiz)
	end

	RunService.Heartbeat:Connect(function()
		local relogio, agora = os.clock(), workspace:GetServerTimeNow()
		local camera = workspace.CurrentCamera.CFrame.Position
		for m, q in todos do
			if relogio >= q.proximo and relogio >= q.cria then
				local perto = (m:GetPivot().Position - camera).Magnitude < q.tipo.longe
				if perto and not q.montado then
					q.montado = true
					q.passo, q.fim = q.tipo.montar(m, q.lote, ctx)
				elseif not perto and q.montado then
					largar(q)
				end
				if q.passo then
					q.passo(agora)
				end
				q.proximo = relogio + (if perto then q.tipo.cada else 0.5)
			end
		end
	end)
end

return TelaObjetos
