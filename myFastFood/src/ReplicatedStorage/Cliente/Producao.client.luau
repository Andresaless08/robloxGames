-- Desenha a produção de todos os lotes: plantas crescendo, gado, máquinas trabalhando, hambúrgueres no
-- balcão, caixas de carne, o que cada um leva nas costas, e os sons. Quem decide é Servidor/Cozinha.
-- As peças que mudam já vêm no modelo de cada objeto, com nome e número (ferramentas/mapa/moldes.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Numeros = require(Compartilhado:WaitForChild("Numeros"))
local Tarefas = require(Compartilhado:WaitForChild("Tarefas"))
local Progresso = require(Compartilhado:WaitForChild("Progresso"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Carga = require(script.Parent:WaitForChild("Carga"))
local Ferramentas = require(script.Parent:WaitForChild("Ferramentas"))
local Gestos = require(script.Parent:WaitForChild("Gestos"))
local Sons = require(script.Parent:WaitForChild("Sons"))
local Itens = ReplicatedStorage:WaitForChild("Itens")
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local cf, v3, rgb = CFrame.new, Vector3.new, Color3.fromRGB
local PERTO, LONGE = 130, 320 -- do lote à câmera: movimento suave até PERTO; depois de LONGE nada muda
local BRANCO = Color3.new(1, 1, 1)

local cozinhas = Canal.cozinhas()
local palco = Instance.new("Folder")
palco.Name = "Production"
palco.Parent = workspace

type Peca = { m: Model, id: string, uid: string, cf: CFrame, visto: { [string]: any }, sons: { [string]: Sound } }
type Lote = { cf: CFrame, pecas: { [string]: Peca }, bois: { [string]: any }, lanches: { Model }, caixas: { Model }, pasta: Folder, rever: number, feitos: number?, voando: number, portao: number }
local lotes: { Lote } = {}
for n = 1, Mapa.LOTES do
	local pasta = Instance.new("Folder")
	pasta.Name = "Lot" .. n
	pasta.Parent = palco
	lotes[n] = { cf = Mapa.lote(n), pecas = {}, bois = {}, lanches = {}, caixas = {}, pasta = pasta, rever = 0, voando = 0, portao = 0 }
end

------------------------------------------------------------------ peças de cada objeto

-- Os modelos chegam e saem conforme a distância, e são trocados quando o dono os move.
local function verPecas(n: number, l: Lote)
	local todas = workspace:FindFirstChild("Restaurants")
	local obra = todas and todas:FindFirstChild("Lot" .. n)
	local pasta = obra and obra:FindFirstChild("Pieces")
	local agora = {}
	for _, m in if pasta then pasta:GetChildren() else {} do
		if m:GetAttribute("Tipo") == "objeto" and m:IsA("Model") and m.PrimaryPart then
			local uid = m:GetAttribute("Chave")
			local antes = l.pecas[uid]
			agora[uid] = if antes and antes.m == m then antes else { m = m, id = m.Name, uid = uid, cf = m.PrimaryPart.CFrame, visto = {}, sons = {} }
		end
	end
	l.pecas = agora
end

local function partes(m: Instance): { BasePart }
	local lista = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(lista, d)
		end
	end
	if m:IsA("BasePart") then
		table.insert(lista, m)
	end
	return lista
end

-- Mostra ou esconde uma peça do modelo. Só mexe quando muda.
local function ver(q: Peca, nome: string, aparece: boolean)
	if q.visto[nome] == aparece then
		return
	end
	q.visto[nome] = aparece
	for _, d in q.m:GetDescendants() do
		if d.Name == nome then
			for _, p in partes(d) do
				p.LocalTransparencyModifier = if aparece then 0 else 1
				p.CastShadow = aparece and p.Size.Magnitude > 3
			end
		end
	end
end
local function verLista(q: Peca, nome: string, ate: number, quantos: number)
	for i = 1, ate do
		ver(q, nome .. i, i <= quantos)
	end
end

local function som(q: Peca, nome: string, ligado: boolean)
	if not q.sons[nome] then
		if not ligado then
			return
		end
		q.sons[nome] = Sons.criar(q.m.PrimaryPart :: BasePart, nome)
	end
	if q.sons[nome].Playing ~= ligado then
		if ligado then
			q.sons[nome]:Play()
		else
			q.sons[nome]:Stop()
		end
	end
end

------------------------------------------------------------------ campos

-- fases da muda: a partir de que parte do tempo, tamanho e cor (as do Último Hambúrguer)
local MUDAS = {
	trigo = { { 0, 0.25, rgb(86, 156, 56) }, { 0.2, 0.45, rgb(108, 168, 60) }, { 0.45, 0.62, rgb(140, 172, 62) }, { 0.75, 0.8, rgb(176, 176, 70) } },
	milho = { { 0, 0.2, rgb(96, 170, 60) }, { 0.2, 0.38, rgb(84, 160, 54) }, { 0.45, 0.56, rgb(74, 150, 50) }, { 0.75, 0.74, rgb(68, 142, 48) } },
}
local PLANTA = { trigo = "Wheat", milho = "Corn" }

local function desenharPe(q: Peca, nome: string, tipo: string, fase: number, nivel: number)
	local p = q.m:FindFirstChild(nome, true)
	local molde = Moldes[q.id]
	local original = molde:FindFirstChild(nome, true)
	if not p or not p:IsA("MeshPart") or not original then
		return
	end
	local muda = MUDAS[tipo][fase]
	local k = (if muda then muda[2] else 1) * (1 + 0.07 * (nivel - 1))
	local onde = molde.PrimaryPart.CFrame:ToObjectSpace(original.CFrame)
	p.TextureID = if muda then "" else original.TextureID
	p.Color = if muda then muda[3] else BRANCO
	p.Size = original.Size * k
	p.CFrame = q.cf * cf(0, -original.Size.Y / 2 * (1 - k), 0) * onde -- encolhe até o chão
end

-- O campo melhorado rende mais com as mesmas plantas: cada uma passa a valer várias colheitas, e fica maior.
local function campo(q: Peca, e: any, agora: number, nivel: number)
	local pes = Numeros[e.t .. "Valores"][1] -- quantas o desenho tem
	local prontos = 0
	for _, quando in e.u do
		prontos += if quando == 0 then 1 else 0
	end
	for i = 1, pes do
		-- a colheita mais adiantada das que esta planta representa
		local quando = math.huge
		for j = (i - 1) * #e.u // pes + 1, i * #e.u // pes do
			quando = math.min(quando, e.u[j])
		end
		local fase = 0
		if quando > 0 then
			local idade = 1 - (quando - agora) / Numeros.segundosCrescer
			for f, muda in MUDAS[e.t] do
				if idade >= muda[1] or f == 1 then
					fase = f
				end
			end
		end
		local visto = nivel * 10 + fase
		if q.visto[i] ~= visto then
			q.visto[i] = visto
			-- cada colheita de trigo são dois pés
			for j = 1, if e.t == "trigo" then 2 else 1 do
				desenharPe(q, PLANTA[e.t] .. (if e.t == "trigo" then (i - 1) * 2 + j else i), e.t, fase, nivel)
			end
		end
	end
	if q.visto.prontos and prontos < q.visto.prontos then
		Sons.tocar(q.m.PrimaryPart :: BasePart, e.t)
	end
	q.visto.prontos = prontos
end

------------------------------------------------------------------ gado

local MOLDE_BOI = Itens:WaitForChild("boi")

local function boi(l: Lote, chave: string, tamanho: number): any
	local b = l.bois[chave]
	if not b then
		b = { p = MOLDE_BOI:WaitForChild("Malha"):Clone(), k = 0, giro = 0, muge = os.clock() + math.random(4, 20) }
		b.natural = b.p.Size
		b.p.Parent = l.pasta
		l.bois[chave] = b
	end
	if b.k ~= tamanho then
		b.k = tamanho
		b.p.Size = b.natural * tamanho
	end
	return b
end

local function pastar(l: Lote, q: Peca, e: any, agora: number, vivos: { [string]: boolean })
	for i = 1, 3 do
		ver(q, "Cow" .. i, false) -- os de enfeite, que aparecem no cartão da loja
	end
	ver(q, "Milho", e.milho > 0)
	for _, dados in e.bois do
		local chave = q.uid .. ":" .. dados.k
		vivos[chave] = true
		local cresceu = (dados.comeu + (if dados.ate then math.clamp(1 - (dados.ate - agora) * Numeros.milhoPorBoi / Numeros.segundosBoi, 0, 1) else 0)) / Numeros.milhoPorBoi
		local novo = l.bois[chave] == nil
		local b = boi(l, chave, 0.45 + 0.5 * math.floor(cresceu * 25) / 25)
		local lugar = Tarefas.LUGARES_BOI[dados.k]
		b.base = q.cf * cf(lugar[1], 0.27, lugar[2]) * CFrame.Angles(0, math.rad(lugar[3]), 0)
		b.come = dados.ate ~= nil
		if novo and q.visto.bois then
			Sons.tocar(b.p, "comprarVaca")
		end
	end
	q.visto.bois = true
end

-- a cada quadro: quem pasta balança; quem vai ao frigorífico anda
local function moverBois(l: Lote, e: any, agora: number): number
	local perto = 0
	for chave, v in e do
		if type(v) == "table" and v.vel then
			local b = boi(l, chave, 0.95)
			local x, z, dx, dz = Caminho.em(v.p, (agora - v.t) * v.vel)
			local certo = math.atan2(-dx, -dz)
			b.giro += (((certo - b.giro + math.pi) % (2 * math.pi)) - math.pi) * 0.12
			local passo = agora * 7
			b.p.CFrame = l.cf * cf(x, 0.1 + b.p.Size.Y / 2 + math.abs(math.sin(passo)) * 0.14, z) * CFrame.Angles(0, b.giro, 0) * CFrame.Angles(math.sin(passo) * 0.02, 0, math.sin(passo) * 0.035)
			if z > 57 then
				perto = 1
			end
		end
	end
	for chave, b in l.bois do
		if b.base then
			local t = agora + #chave * 1.7 + (string.byte(chave, -1) or 0)
			-- comendo, abaixa a cabeça de tempo em tempo
			local baixa = if b.come then math.max(0, math.sin(t * 0.8)) * 0.07 else 0
			b.p.CFrame = b.base * cf(0, b.p.Size.Y / 2, 0) * CFrame.Angles(-baixa, math.sin(t * 0.35) * 0.18, 0)
		end
	end
	return perto
end

------------------------------------------------------------------ portão do frigorífico

local function portao(n: number, l: Lote, abre: number, dt: number)
	if l.portao == abre then
		return
	end
	l.portao = if abre > l.portao then math.min(abre, l.portao + dt * 1.2) else math.max(abre, l.portao - dt * 0.8)
	local lote = workspace.Map:FindFirstChild("Lot" .. n)
	for _, g in if lote then lote:GetDescendants() else {} do
		if g.Name == "Gate" and g:IsA("Model") then
			for _, ripa in g:GetChildren() do
				local ponto = l.cf:PointToObjectSpace(ripa.Position)
				if ponto.X < 0 then
					ripa:SetAttribute("Y", ripa:GetAttribute("Y") or ponto.Y)
					local y = ripa:GetAttribute("Y") + l.portao * 8.4
					ripa.CFrame += Vector3.yAxis * (math.min(y, 9.4) - ponto.Y)
					ripa.LocalTransparencyModifier = if y > 9.3 then 1 else 0
				end
			end
		end
	end
end

------------------------------------------------------------------ hambúrgueres e caixas

local ESCALA_LANCHE = 0.68
local function novoLanche(l: Lote): Model
	local m = Itens:WaitForChild("lanche"):Clone()
	m:ScaleTo(ESCALA_LANCHE)
	m.Parent = l.pasta
	return m
end

-- quatro em cada balcão, começando pelo mais perto da montagem
local VAGAS = { -0.5, 0.5, -1.4, 1.4 }
local function lugarDoLanche(l: Lote, k: any, i: number): CFrame?
	local q = l.pecas[k.balcoes[(i - 1) // 4 + 1] or ""]
	return if q then q.cf * cf(VAGAS[(i - 1) % 4 + 1], 3.38 + 0.55 * ESCALA_LANCHE, 0) else nil
end

local function voar(l: Lote, de: CFrame, para: CFrame)
	l.voando += 1
	task.spawn(function()
		local m, comeco = novoLanche(l), os.clock()
		while os.clock() - comeco < 0.55 do
			local t = (os.clock() - comeco) / 0.55
			m:PivotTo(cf(de.Position:Lerp(para.Position, t) + v3(0, math.sin(t * math.pi) * 3, 0)) * CFrame.Angles(0, t * 6, 0))
			RunService.RenderStepped:Wait()
		end
		m:Destroy()
		l.voando -= 1
	end)
end

local function pilha(lista: { Model }, quantos: number, criar: () -> Model, onde: (number) -> CFrame?)
	for i = #lista, quantos + 1, -1 do
		lista[i]:Destroy()
		lista[i] = nil
	end
	for i = 1, quantos do
		local lugar = onde(i)
		if not lista[i] then
			if not lugar then
				break
			end
			lista[i] = criar()
		end
		if lugar and (lista[i]:GetPivot().Position - lugar.Position).Magnitude > 0.05 then
			lista[i]:PivotTo(lugar)
		end
	end
end

------------------------------------------------------------------ máquinas

-- peças que só aparecem quando o funcionário do aparelho evolui
local function melhorado(q: Peca, nivel: number)
	for n = 2, 4 do
		ver(q, "Level" .. n, nivel >= n)
	end
end

-- uma luzinha: acesa na cor pedida, ou apagada
local function acender(q: Peca, nome: string, cor: Color3?)
	local chave = nome .. "Cor"
	local agora = if cor then cor:ToHex() else ""
	local p = q.visto[chave] ~= agora and q.m:FindFirstChild(nome, true)
	if p and p:IsA("BasePart") then
		q.visto[chave] = agora
		p.Color = cor or rgb(70, 62, 60)
		p.Material = if cor then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end
local function visor(q: Peca, trabalhando: boolean, pronto: boolean)
	acender(q, "Digits", if trabalhando then rgb(255, 90, 60) else rgb(90, 255, 140))
	acender(q, "Lamp", if trabalhando then rgb(255, 60, 40) elseif pronto then rgb(90, 255, 140) else nil)
end

-- o vapor do óleo, igual ao do Último Hambúrguer
local function vapor(oleo: BasePart): ParticleEmitter
	local v = oleo:FindFirstChildOfClass("ParticleEmitter")
	if not v then
		v = Instance.new("ParticleEmitter")
		v.Texture = "rbxasset://textures/particles/smoke_main.dds"
		v.Color = ColorSequence.new(rgb(255, 244, 214))
		v.Size = NumberSequence.new(0.25, 0.9)
		v.Transparency = NumberSequence.new(0.65, 1)
		v.Lifetime = NumberRange.new(0.5, 1.1)
		v.Speed = NumberRange.new(0.8, 1.8)
		v.Rate = 14
		v.Parent = oleo
	end
	return v
end

local MAQUINA: { [string]: (Lote, Peca, any, number, string) -> () } = {
	mill = function(_, q, k, dentro)
		local moendo = dentro > 0
		som(q, "moinho", moendo)
		verLista(q, "Sheaf", 3, math.ceil((k.trigo + k.moe) / 4))
		verLista(q, "Bag", 3, math.ceil(k.farinha / 3))
		if q.visto.moendo ~= moendo then
			q.visto.moendo = moendo
			local pas = q.m:FindFirstChild("Blades", true)
			if pas then
				pas:SetAttribute("Veloz", moendo) -- quem gira é Cliente/Cenario
			end
		end
	end,
	dough = function(_, q, k)
		verLista(q, "Sack", 2, math.ceil(k.massa / 4))
		verLista(q, "Dough", 3, k.massa + k.sova + k.pronta)
	end,
	oven = function(_, q, k, dentro, lugar)
		local aceso = dentro > 0
		som(q, "forno", aceso)
		verLista(q, "Baked", 6, if k.assado > 0 then k.assado else dentro)
		melhorado(q, Progresso.aparencia(k.equipe[lugar]))
		visor(q, aceso, k.assado > 0)
		if q.visto.aceso ~= aceso then
			q.visto.aceso = aceso
			local fogo = q.m:FindFirstChild("Fire", true)
			if fogo and fogo:IsA("BasePart") then
				fogo.Color = if aceso then rgb(255, 140, 50) else rgb(70, 40, 30)
				fogo.Material = if aceso then Enum.Material.Neon else Enum.Material.SmoothPlastic
				local luz = fogo:FindFirstChildWhichIsA("Light")
				if luz then
					luz.Enabled = aceso
				end
			end
		end
	end,
	rack = function(_, q, k)
		verLista(q, "Bun", 18, k.pao)
	end,
	grinder = function(_, q, k, dentro, lugar)
		ver(q, "Meat1", k.cru + dentro > 0)
		melhorado(q, Progresso.aparencia(k.equipe[lugar]))
		acender(q, "Light", if dentro > 0 then rgb(255, 170, 60) else nil)
	end,
	fridge = function(_, q, k)
		verLista(q, "Box", 6, math.ceil(k.moida / 2))
	end,
	fryer = function(_, q, k, dentro, lugar)
		local frita = dentro > 0
		som(q, "fritadeira", frita)
		verLista(q, "Patty", 8, dentro)
		melhorado(q, Progresso.aparencia(k.equipe[lugar]))
		visor(q, frita, false)
		if q.visto.frita ~= frita then
			q.visto.frita = frita
			for _, d in q.m:GetChildren() do
				if d.Name == "Oil" and d:IsA("BasePart") then
					vapor(d).Enabled = frita
				end
			end
		end
	end,
	assembly = function(_, q, k)
		verLista(q, "Bun", 4, k.pao)
		verLista(q, "Cooked", 4, k.fritas)
		ver(q, "Burger", #k.balcoes == 0 and k.lanches > 0)
	end,
}

local function atualizar(l: Lote, e: any, agora: number)
	local k = e.k
	local vivos = {}
	local montagem
	for uid, q in l.pecas do
		if e["f" .. uid] then
			campo(q, e["f" .. uid], agora, Progresso.nivel(k.niv, e["f" .. uid].t))
		elseif e["p" .. uid] then
			pastar(l, q, e["p" .. uid], agora, vivos)
		elseif MAQUINA[q.id] then
			local lugar = if k.tem[q.id .. "2"] == uid then q.id .. "2" else q.id
			MAQUINA[q.id](l, q, k, if Tarefas.DENTRO[q.id] then Tarefas.dentro(k, lugar) else 0, lugar)
		end
		montagem = if q.id == "assembly" then q else montagem
	end
	for chave in e do
		if string.sub(chave, 1, 1) == "v" then
			vivos[chave] = true
		end
	end
	for chave, b in l.bois do
		if not vivos[chave] then
			b.p:Destroy()
			l.bois[chave] = nil
		elseif os.clock() > b.muge then
			b.muge = os.clock() + math.random(16, 40)
			Sons.tocar(b.p, "vaca")
		end
	end
	-- acabou de ser montado: voa até o balcão
	if l.feitos and k.feitos > l.feitos and montagem then
		local para = lugarDoLanche(l, k, math.max(1, k.lanches))
		if para then
			voar(l, montagem.cf * cf(0, 4, -0.5), para)
		end
	end
	l.feitos = k.feitos
	pilha(l.lanches, math.clamp(k.lanches - l.voando, 0, 24), function()
		return novoLanche(l)
	end, function(i)
		return lugarDoLanche(l, k, i)
	end)
	pilha(l.caixas, math.min(k.doca, 12), function()
		local m = Ferramentas.criar("caixa_carne") :: Model
		m.Parent = l.pasta
		return m
	end, function(i)
		local c = (i - 1) % 4
		return l.cf * cf(Tarefas.DOCA.x + (c % 2 - 0.5) * 1.75, 0.8 + (i - 1) // 4 * 1, Tarefas.DOCA.z + (c // 2 - 0.5) * 1.25)
	end)
end

local function esvaziar(l: Lote)
	for _, b in l.bois do
		b.p:Destroy()
	end
	table.clear(l.bois)
	for _, lista in { l.lanches, l.caixas } do
		for _, m in lista do
			m:Destroy()
		end
		table.clear(lista)
	end
	l.feitos = nil
end

------------------------------------------------------------------ o que cada um leva nas costas

local function costas(jogador: Player)
	if jogador.Character then
		Carga.por(jogador.Character, jogador:GetAttribute("Item") or "", jogador:GetAttribute("Quantidade") or 0)
	end
end

------------------------------------------------------------------ o relógio

Gestos.iniciar()

local proxima = 0
RunService.RenderStepped:Connect(function(dt)
	local agora, relogio = workspace:GetServerTimeNow(), os.clock()
	local camera = workspace.CurrentCamera.CFrame.Position
	local vez = relogio >= proxima
	if vez then
		proxima = relogio + 0.15
		for _, jogador in Players:GetPlayers() do
			costas(jogador)
		end
	end
	for n, l in lotes do
		local e = cozinhas[n]
		local ponto = l.cf:PointToObjectSpace(camera)
		local longe = v3(math.max(0, math.abs(ponto.X) - 60), ponto.Y, math.max(0, math.abs(ponto.Z) - 60)).Magnitude
		if not e or not e.k or not e.m or longe > LONGE then
			if next(l.bois) or l.feitos then
				esvaziar(l)
			end
			continue
		end
		if vez then
			if relogio > l.rever then
				l.rever = relogio + 0.5
				verPecas(n, l)
			end
			atualizar(l, e, agora)
		end
		if longe < PERTO or vez then
			portao(n, l, moverBois(l, e, agora), dt)
		end
	end
end)
