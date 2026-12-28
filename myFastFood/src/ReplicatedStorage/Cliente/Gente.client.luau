-- Desenha os clientes e os funcionários de todos os lotes. O servidor só conta o que cada um faz
-- (as "cenas" de Servidor/Salao e Servidor/Equipe); aqui se cria o boneco, se anda com ele e se anima.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Carga = require(script.Parent:WaitForChild("Carga"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")
local People = ReplicatedStorage:WaitForChild("People")

local cf, v3 = CFrame.new, Vector3.new
local LONGE, SOME = 130, 320 -- distância do lote à câmera: anima menos, depois some
local ANIMS = { AnimAndar = "rbxassetid://507777826", AnimParado = "rbxassetid://507766388", AnimSentar = "rbxassetid://2506281703" }
local PASSADA = 7 -- studs por segundo da animação de andar em velocidade normal
local ASSENTO, TAMPO = 2.125, 3.0 -- alturas da cadeira e da mesa
local TRABALHA = { garcom = true, field = true, cattle = true, kitchen = true } -- usam as duas mãos
local EMOJI = { calmo = "", fila = "⏳", feliz = "😋", furioso = "😡", triste = "😢" }

local palco = Instance.new("Folder")
palco.Name = "Crowd"
palco.Parent = workspace

type Lote = { cf: CFrame, gente: { [string]: any }, pasta: Folder, pisos: { [number]: boolean }, vePisos: number, perto: number }
local lotes: { Lote } = {}
for n = 1, Mapa.LOTES do
	local pasta = Instance.new("Folder")
	pasta.Name = "Lot" .. n
	pasta.Parent = palco
	lotes[n] = { cf = Mapa.lote(n), gente = {}, pasta = pasta, pisos = {}, vePisos = 0, perto = math.huge }
end

------------------------------------------------------------------ peças

local function bloco(pai: Instance?, tamanho: Vector3, cor: Color3, forma: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = tamanho, cor, Enum.Material.SmoothPlastic
	p.Shape = forma or Enum.PartType.Block
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

local function soldar(a: BasePart, b: BasePart)
	local s = Instance.new("Weld")
	s.Part0, s.Part1, s.C0 = a, b, a.CFrame:ToObjectSpace(b.CFrame)
	s.Parent = b
end

-- o mesmo hambúrguer da mesa de montagem, preso a uma peça invisível no centro da base
local function fazerLanche(): Model
	local m = Moldes:WaitForChild("assembly"):WaitForChild("Burger"):Clone()
	local meio, tamanho = m:GetBoundingBox()
	local centro = bloco(nil, Vector3.one * 0.1, Color3.new())
	centro.Name, centro.Transparency, centro.CastShadow = "Center", 1, false
	centro.CFrame = cf(meio.Position - v3(0, tamanho.Y / 2, 0))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
			soldar(centro, p)
		end
	end
	centro.Parent = m
	m.PrimaryPart = centro
	m:ScaleTo(0.62)
	return m
end
local LANCHE = fazerLanche()

local function prato(pai: Instance, lugar: CFrame): Part
	local p = bloco(pai, v3(0.08, 1.1, 1.1), Color3.fromRGB(250, 248, 242), Enum.PartType.Cylinder)
	p.CFrame = lugar * CFrame.Angles(0, 0, math.rad(90))
	return p
end

------------------------------------------------------------------ balão em cima da cabeça

local function balao(p: any)
	local c = p.cena
	if not c.balao then
		if p.balao then
			p.balao.gui:Destroy()
			p.balao = nil
		end
		return
	end
	if not p.balao then
		local gui = Ui.criar("BillboardGui", {
			Size = UDim2.fromScale(2.6, 1.7), StudsOffsetWorldSpace = v3(0, 2.1, 0), Adornee = p.cabeca, MaxDistance = 110, LightInfluence = 0,
		}, p.modelo)
		local fundo = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 252, 244), BorderSizePixel = 0 }, gui)
		Ui.criar("UICorner", { CornerRadius = UDim.new(0.3, 0) }, fundo)
		local rotulo = Ui.texto({ Position = UDim2.fromScale(0.06, 0.06), Size = UDim2.fromScale(0.88, 0.64), TextColor3 = Color3.fromRGB(52, 44, 40) }, fundo)
		local lanche = Ui.icone("hamburguer", { Position = UDim2.fromScale(0.08, 0.06), Size = UDim2.fromScale(0.4, 0.64) }, fundo)
		local trilho = Ui.criar("Frame", { Position = UDim2.fromScale(0.12, 0.76), Size = UDim2.fromScale(0.76, 0.12), BackgroundColor3 = Color3.fromRGB(214, 206, 192), BorderSizePixel = 0 }, fundo)
		Ui.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, trilho)
		local barra = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, trilho)
		Ui.criar("UICorner", { CornerRadius = UDim.new(1, 0) }, barra)
		p.balao = { gui = gui, rotulo = rotulo, lanche = lanche, trilho = trilho, barra = barra }
	end
	p.balao.humor = nil
	p.balao.rotulo.Text = EMOJI[c.balao] or ""
	p.balao.trilho.Visible = c.espera ~= nil
	-- pedido: o desenho do hambúrguer de um lado, a quantidade (ou o humor) do outro
	local pedido = c.balao == "pedido"
	p.balao.lanche.Visible = pedido
	p.balao.rotulo.Position = UDim2.fromScale(if pedido then 0.5 else 0.06, 0.06)
	p.balao.rotulo.Size = UDim2.fromScale(if pedido then 0.44 else 0.88, if c.espera then 0.64 else 0.88)
end

-- "+$56" subindo da mesa
local function pagamento(l: Lote, valor: number, x: number, z: number)
	if l.perto > LONGE then
		return
	end
	local ponto = bloco(l.pasta, Vector3.one * 0.1, Color3.new())
	ponto.Transparency, ponto.CFrame = 1, l.cf * cf(x, 5, z)
	local gui = Ui.criar("BillboardGui", { Size = UDim2.fromScale(5, 1.7), Adornee = ponto, LightInfluence = 0, AlwaysOnTop = true, MaxDistance = 120 }, ponto)
	local t = Ui.texto({ Text = "+" .. Ui.dinheiro(valor), Size = UDim2.fromScale(1, 1), TextColor3 = Ui.COR.verde }, gui)
	Ui.criar("UIStroke", { Color = Ui.COR.vidro, Thickness = 2 }, t)
	task.spawn(function()
		local comeco = os.clock()
		while os.clock() - comeco < 1.8 do
			local k = (os.clock() - comeco) / 1.8
			gui.StudsOffsetWorldSpace = v3(0, k * 3, 0)
			t.TextTransparency = math.max(0, k * 2.5 - 1.5)
			RunService.RenderStepped:Wait()
		end
		ponto:Destroy()
	end)
end

------------------------------------------------------------------ boneco

local function braco(p: any, lado: string)
	local alto, mao = p.modelo:FindFirstChild(lado .. "UpperArm"), p.modelo:FindFirstChild(lado .. "Hand")
	if not alto or not mao then
		return nil
	end
	local alvo = Instance.new("Attachment") -- a posição da mão, em relação ao corpo
	alvo.Parent = p.raiz
	local ik = Instance.new("IKControl")
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot, ik.EndEffector, ik.Target = alto, mao, alvo
	ik.SmoothTime = 0.08
	ik.Enabled = false
	ik.Parent = p.humanoide
	return { ik = ik, alvo = alvo }
end

local function transparencia(p: any, valor: number)
	for _, d in p.modelo:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = valor
		end
	end
	p.sumido = valor
end

local function criarBoneco(l: Lote, p: any): boolean
	local molde = People:FindFirstChild(tostring(p.cena.v)) or People:FindFirstChild("p1")
	if not molde then
		return false -- ainda chegando do servidor: tenta de novo
	end
	local m = molde:Clone()
	p.modelo, p.raiz = m, m:FindFirstChild("HumanoidRootPart")
	p.cabeca = m:FindFirstChild("Head") or p.raiz
	p.humanoide = m:FindFirstChildOfClass("Humanoid")
	p.altura = molde:GetAttribute("Altura") or 3
	p.raiz.CFrame = l.cf * cf(0, -20, 0)
	m.Parent = l.pasta
	local animator = p.humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", p.humanoide)
	p.trilhas = {}
	for nome, reserva in ANIMS do
		local a = Instance.new("Animation")
		a.AnimationId = molde:GetAttribute(nome) or reserva
		local ok, trilha = pcall(animator.LoadAnimation, animator, a)
		if ok then
			trilha.Looped = true
			p.trilhas[nome] = trilha
		end
	end
	p.direito = braco(p, "Right")
	p.esquerdo = if TRABALHA[p.cena.v] then braco(p, "Left") else nil
	p.nasceu = os.clock()
	transparencia(p, 1)
	return true
end

-- Furioso: o rosto vai ficando vermelho e sai fumaça dos ouvidos.
local VERMELHO = Color3.fromRGB(226, 44, 34)
local function raiva(l: Lote, p: any, furioso: boolean, passo: number)
	if not furioso and not p.raiva then
		return
	end
	if not p.raiva then
		local r = { quanto = 0, cor = p.cabeca.Color, corpo = p.modelo:FindFirstChildOfClass("BodyColors"), peles = {}, fumaca = {} }
		for _, d in p.cabeca:GetChildren() do
			if d:IsA("SurfaceAppearance") then -- cabeças com pele própria
				table.insert(r.peles, { d, d.Color })
			end
		end
		for _, lado in { -1, 1 } do
			local ouvido = Instance.new("Attachment")
			ouvido.CFrame = cf(lado * (p.cabeca.Size.X / 2 + 0.15), 0.15, 0) * CFrame.Angles(0, 0, math.rad(-55 * lado))
			ouvido.Parent = p.cabeca
			table.insert(r.fumaca, Ui.criar("ParticleEmitter", {
				Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(245, 243, 240)),
				Size = NumberSequence.new(0.25, 0.8), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) }),
				Lifetime = NumberRange.new(0.5, 0.7), Rate = 9, Speed = NumberRange.new(2, 2.6), Acceleration = v3(0, 2, 0),
				SpreadAngle = Vector2.new(10, 10), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), LightInfluence = 0.6,
			}, ouvido))
		end
		p.raiva = r
	end
	local r = p.raiva
	for _, f in r.fumaca do
		f.Enabled = furioso and l.perto < LONGE and not p.morreu
	end
	local alvo = if furioso then 1 else 0
	if math.abs(alvo - r.quanto) > 0.01 then
		r.quanto += (alvo - r.quanto) * math.min(1, passo * 0.25)
		local cor = r.cor:Lerp(VERMELHO, r.quanto * 0.85)
		if r.corpo then
			r.corpo.HeadColor3 = cor
		end
		p.cabeca.Color = cor
		for _, q in r.peles do
			q[1].Color = q[2]:Lerp(VERMELHO, r.quanto * 0.7)
		end
	end
end

local function tocar(p: any, nome: string, velocidade: number?)
	if p.tocando ~= nome then
		for outro, trilha in p.trilhas do
			if outro ~= nome then
				trilha:Stop(0.2)
			end
		end
		if p.trilhas[nome] then
			p.trilhas[nome]:Play(0.2)
		end
		p.tocando = nome
	end
	if velocidade and p.trilhas[nome] then
		p.trilhas[nome]:AdjustSpeed(velocidade)
	end
end

local function largar(p: any)
	if p.bandeja then
		p.bandeja:Destroy()
		p.bandeja = nil
	end
end

local function pegarBandeja(p: any, n: number)
	largar(p)
	local m = Instance.new("Model")
	m.Name = "Tray"
	local base = bloco(m, v3(2.2, 0.12, 1.5), Color3.fromRGB(146, 96, 58))
	base.Material = Enum.Material.Wood
	base.CFrame = p.raiz.CFrame * cf(0, 0.25, -1.75)
	base.Anchored = false
	for k = 1, n do
		local h = LANCHE:Clone()
		h:PivotTo(base.CFrame * cf((k - (n + 1) / 2) * 0.72, 0.06, 0))
		h.PrimaryPart.Anchored = false
		soldar(base, h.PrimaryPart)
		h.Parent = m
	end
	soldar(p.raiz, base)
	m.Parent = p.modelo
	p.bandeja = m
end

local function parar(p: any)
	if p.lanche then
		p.lanche:Destroy()
		p.prato:Destroy()
		p.lanche, p.prato = nil, nil
	end
end

local function apagar(p: any)
	if p.modelo then
		p.modelo:Destroy()
	end
	if p.pratos then
		p.pratos:Destroy()
	end
	parar(p)
end

-- pratos sujos, um em cada lugar de quem comeu (a mesma ordem de cadeiras do servidor)
local LUGARES = { 0, 2, 1, 3 }
local function sujar(l: Lote, p: any)
	local c = p.cena
	local m = Instance.new("Model")
	m.Name = "Dirty"
	for k = 1, math.min(c.sujo, 4) do
		local lugar = l.cf * cf(c.p[1][1], TAMPO, c.p[1][2]) * CFrame.Angles(0, math.rad(c.giro + 90 * LUGARES[k]), 0) * cf(0.15, 0.04, 1.5)
		prato(m, lugar)
		for q = 1, 3 do
			local farelo = bloco(m, v3(0.22, 0.06, 0.16), if q == 1 then Color3.fromRGB(196, 70, 50) else Color3.fromRGB(196, 140, 78))
			farelo.CFrame = lugar * CFrame.Angles(0, q * 2.1 + k, 0) * cf(0.25, 0.06, 0)
		end
	end
	m.Parent = l.pasta
	p.pratos = m
end

------------------------------------------------------------------ o que o servidor conta

local function receber(n: number, uid: string, cena: any)
	local l = lotes[n]
	local p = l.gente[uid]
	if not cena then
		if p then
			l.gente[uid] = nil
			if p.modelo and l.perto < LONGE then
				p.morreu = os.clock()
				l.gente["fim" .. uid] = p -- some aos poucos
			else
				apagar(p)
			end
		end
		return
	end
	if not p then
		p = { cena = cena }
		l.gente[uid] = p
	end
	p.cena = cena
	p.mudou = true
	if cena.sujo and not p.pratos then
		sujar(l, p)
	end
end

------------------------------------------------------------------ a cada quadro

-- altura do chão, em medidas do lote
local function chao(l: Lote, x: number, z: number): number
	if z >= -Mapa.LOTE / 2 then
		local a, b = math.floor((x + Mapa.LOTE / 2) / 4), math.floor((z + Mapa.LOTE / 2) / 4)
		return if l.pisos[b * 100 + a] then 0.35 else 0
	elseif z > -Mapa.LOTE / 2 - Mapa.CALCADA then
		return 0.55
	elseif z < -Mapa.LOTE / 2 - Mapa.ESTACIONAMENTO.Z and math.abs(x) > Mapa.RUA / 2 then
		return 0.55
	end
	return 0.32
end

local function verPisos(n: number, l: Lote)
	table.clear(l.pisos)
	local raiz = workspace:FindFirstChild("Restaurants")
	local obra = raiz and raiz:FindFirstChild("Lot" .. n)
	local pecas = obra and obra:FindFirstChild("Pieces")
	for _, m in if pecas then pecas:GetChildren() else {} do
		if m:GetAttribute("Tipo") == "piso" then
			local i, j = string.match(m:GetAttribute("Chave") or "", "^(%d+):(%d+)$")
			if i then
				l.pisos[tonumber(j) :: number * 100 + tonumber(i) :: number] = true
			end
		end
	end
end

local function suave(k: number): number
	return k * k * (3 - 2 * k)
end

-- mão e hambúrguer: do prato à boca, três mordidas
local function comer(l: Lote, p: any, agora: number)
	local c = p.cena.come
	local k = c and (agora - c[1]) / c[2]
	if not k or k < 0 or k >= 1 then
		parar(p)
		return false
	end
	if not p.lanche then
		p.lanche = LANCHE:Clone()
		p.lanche.Parent = l.pasta
		p.prato = prato(l.pasta, l.cf)
		p.mordidas = 0
	end
	local alturaDaRaiz = l.cf:PointToObjectSpace(p.raiz.Position).Y
	local naMesa = p.raiz.CFrame * cf(0.15, TAMPO + 0.04 - alturaDaRaiz, -1.9)
	local boca = p.raiz.CFrame:PointToObjectSpace(p.cabeca.Position) + v3(0.05, -0.62, -p.cabeca.Size.Z / 2 - 0.35)
	local ciclo = k * 4 % 1
	local sobe = suave(math.clamp(if ciclo < 0.55 then (ciclo - 0.25) / 0.2 else 1 - (ciclo - 0.75) / 0.2, 0, 1))
	local mordidas = math.floor(k * 4 + 0.4)
	if mordidas ~= p.mordidas then
		p.mordidas = mordidas
		p.lanche:ScaleTo(0.62 * math.max(0.4, 1 - mordidas * 0.17))
	end
	p.prato.CFrame = naMesa * CFrame.Angles(0, 0, math.rad(90))
	local lanche = naMesa:Lerp(p.raiz.CFrame * cf(boca), sobe) * cf(0, 0.05, 0)
	p.lanche:PivotTo(lanche)
	if p.direito then
		p.direito.alvo.WorldPosition = (lanche * cf(0.35, 0.15, 0.25)).Position
	end
	return true
end

local function atualizar(l: Lote, p: any, agora: number, dt: number)
	if p.pratos then
		return
	end
	if not p.modelo and not criarBoneco(l, p) then
		return
	end
	local c = p.cena
	local x, z, dx, dz, andando = Caminho.em(c.p, (agora - c.t) * c.vel)
	local novo = p.y == nil
	local sentado = not andando and c.senta
	if not andando and c.olhar then
		dx, dz = c.olhar[1] - x, c.olhar[2] - z
	end
	local alturaCerta = (if sentado then ASSENTO + p.raiz.Size.Y / 2 + 0.5 else chao(l, x, z) + p.altura)
	local rapido = if novo then 1 else 1 - math.exp(-12 * dt)
	p.y = if novo then alturaCerta else p.y + (alturaCerta - p.y) * rapido
	if dx * dx + dz * dz > 1e-6 then
		local certo = math.atan2(-dx, -dz)
		local falta = ((certo - (p.giro or certo) + math.pi) % (2 * math.pi)) - math.pi
		p.giro = (p.giro or certo) + falta * rapido
	end
	p.raiz.CFrame = l.cf * cf(x, p.y, z) * CFrame.Angles(0, p.giro or 0, 0)
	if sentado then
		tocar(p, "AnimSentar")
	elseif andando then
		tocar(p, "AnimAndar", c.vel / PASSADA)
	else
		tocar(p, "AnimParado")
	end

	if p.mudou then
		p.mudou = false
		balao(p)
		Carga.por(p.modelo, if c.carga then c.carga[1] else "", if c.carga then c.carga[2] else 0)
		local leva = c.leva or 0
		if leva ~= (p.leva or 0) then
			p.leva = leva
			if leva > 0 then
				pegarBandeja(p, leva)
			else
				largar(p)
			end
		end
	end
	local humor = c.humor or "calmo"
	if c.espera then
		local passou = agora - c.espera[1]
		humor = if passou >= c.espera[3] then "furioso" elseif passou >= c.espera[2] then "triste" else "calmo"
	end
	raiva(l, p, (c.humor or humor) == "furioso", rapido) -- quem já foi servido se acalmou ou não naquela hora
	if p.balao and c.espera then
		-- a barra esvazia até ficar furioso; a cara muda no caminho
		p.balao.barra.Size = UDim2.fromScale(math.clamp(1 - (agora - c.espera[1]) / c.espera[3], 0.04, 1), 1)
		if humor ~= p.balao.humor then
			p.balao.humor = humor
			p.balao.barra.BackgroundColor3 = if humor == "calmo" then Ui.COR.verde elseif humor == "triste" then Ui.COR.laranja else Ui.COR.perigo
			local quer = if c.balao == "pedido" then "x" .. (c.n or 1) else EMOJI[c.balao]
			p.balao.rotulo.Text = if humor == "calmo" then quer elseif c.balao == "pedido" then EMOJI[humor] .. (c.n or 1) else EMOJI[humor] .. " " .. quer
		end
	end

	-- mãos
	local direita, esquerda = comer(l, p, agora), false
	if p.leva and p.leva > 0 and p.direito and p.esquerdo then
		p.direito.alvo.Position, p.esquerdo.alvo.Position = v3(1, 0.15, -1.6), v3(-1, 0.15, -1.6)
		direita, esquerda = true, true
	elseif c.faz and p.direito then
		local s = agora * 9
		p.direito.alvo.Position = v3(0.5 + math.sin(s) * 0.45, 0.2 + (if c.faz == "limpa" then 0 else math.abs(math.cos(s)) * 0.4), -1.7)
		direita = true
		if c.faz == "pega" and p.esquerdo then
			p.esquerdo.alvo.Position = v3(-0.5 - math.sin(s + 1) * 0.4, 0.2 + math.abs(math.sin(s)) * 0.4, -1.6)
			esquerda = true
		end
	end
	if p.direito and p.direito.ik.Enabled ~= direita then
		p.direito.ik.Enabled = direita
	end
	if p.esquerdo and p.esquerdo.ik.Enabled ~= esquerda then
		p.esquerdo.ik.Enabled = esquerda
	end
end

local quadro = 0
RunService.RenderStepped:Connect(function(dt)
	quadro += 1
	local agora, relogio = workspace:GetServerTimeNow(), os.clock()
	local camera = workspace.CurrentCamera.CFrame.Position
	for n, l in lotes do
		local ponto = l.cf:PointToObjectSpace(camera)
		-- até a borda do lote, já contando o caminho dos clientes na frente dele
		local fora = v3(math.max(0, math.abs(ponto.X) - 60), ponto.Y, math.max(0, ponto.Z - 60, -174 - ponto.Z))
		l.perto = fora.Magnitude
		local visivel = l.perto < SOME
		if (l.pasta.Parent ~= nil) ~= visivel then
			l.pasta.Parent = if visivel then palco else nil
		end
		-- longe, cada lote anda um quadro a cada quatro
		local pula = l.perto > LONGE and (quadro + n) % 4 ~= 0
		if visivel and not pula and next(l.gente) then
			if relogio > l.vePisos then
				l.vePisos = relogio + 1
				verPisos(n, l)
			end
			local passou = if l.perto > LONGE then dt * 4 else dt
			for uid, p in l.gente do
				atualizar(l, p, agora, passou)
				if p.morreu then
					local k = (relogio - p.morreu) / 0.4
					if k >= 1 then
						apagar(p)
						l.gente[uid] = nil
					elseif p.modelo then
						transparencia(p, k)
					end
				elseif p.modelo and p.sumido > 0 then
					transparencia(p, math.clamp(1 - (relogio - p.nasceu) / 0.4, 0, 1))
				end
			end
		end
	end
end)

------------------------------------------------------------------ ligar ao servidor

Canal.ouvir("Gente", function(n, uid, cena)
	if uid == "$" then
		pagamento(lotes[n], cena[1], cena[2], cena[3])
	else
		receber(n, uid, cena)
	end
end)
