-- Desenha o delivery dos seis lotes: quadro, prateleira e veículos, parados ou na rua. O servidor só conta as horas
-- (e.entregas); o caminho sai de RegrasEntregas.onde, igual em todos os aparelhos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Regras = require(Compartilhado:WaitForChild("RegrasEntregas"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")
local People = ReplicatedStorage:WaitForChild("People")

local cf, v3 = CFrame.new, Vector3.new
local SOME = 340 -- distância até a câmera
local CALCADA = 0.55
local RODA = 1.2 -- raio da roda da bicicleta
local SENTAR = "rbxassetid://2506281703"

local Frota = {}
local cozinhas = Canal.cozinhas()
local palco = Instance.new("Folder")
palco.Name = "Delivery"

type Veiculo = { q: any, n: number, m: Model, raiz: BasePart, corpo: BasePart, visivel: boolean, v: any, frente: number?, atras: number?, pecas: { any }, gui: any, carga: TextLabel, dono: any }
local lotes: { any } = {}
for n = 1, Mapa.LOTES do
	lotes[n] = { cf = Mapa.lote(n), veiculos = {} :: { [string]: Veiculo } }
end

------------------------------------------------------------------ entregador na bicicleta

local function membro(e: any, raiz: BasePart, de: string, ate: string, dobra: Attachment?): Attachment?
	local comeco, fim = e.m:FindFirstChild(de), e.m:FindFirstChild(ate)
	if not comeco or not fim then
		return nil
	end
	local alvo = Instance.new("Attachment") -- preso à bicicleta
	alvo.Parent = raiz
	local ik = Instance.new("IKControl")
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot, ik.EndEffector, ik.Target, ik.SmoothTime = comeco, fim, alvo, 0
	ik.Pole = dobra -- para onde o joelho aponta
	ik.Parent = e.m:FindFirstChildOfClass("Humanoid")
	return alvo
end

local function novoEntregador(raiz: BasePart): any
	local molde = People:FindFirstChild("garcom")
	if not molde or not molde:FindFirstChild("HumanoidRootPart") or not molde:FindFirstChildOfClass("Humanoid") then
		return nil -- ainda chegando do servidor
	end
	local m = molde:Clone()
	local e: any = { m = m, raiz = m:FindFirstChild("HumanoidRootPart") }
	m.Name = "Rider"
	m.Parent = palco
	e.assento = cf(0, 3.55 + e.raiz.Size.Y / 2 + 0.35, 0.85) * CFrame.Angles(math.rad(-10), 0, 0)
	local joelho = Instance.new("Attachment")
	joelho.Position = v3(0, 4.1, -4)
	joelho.Parent = raiz
	for _, q in { { "Left", -1 }, { "Right", 1 } } do
		local mao = membro(e, raiz, q[1] .. "UpperArm", q[1] .. "Hand")
		if mao then
			mao.Position = v3(q[2] :: number * 0.95, 4.43, -0.82)
		end
		e[q[1]] = membro(e, raiz, q[1] .. "UpperLeg", q[1] .. "Foot", joelho)
	end
	local humanoide = m:FindFirstChildOfClass("Humanoid")
	local animator = humanoide:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoide)
	local a = Instance.new("Animation")
	a.AnimationId = molde:GetAttribute("AnimSentar") or SENTAR
	local ok, trilha = pcall(animator.LoadAnimation, animator, a)
	if ok then
		trilha.Looped = true
		trilha:Play(0)
	end
	return e
end

local function pedalar(e: any, lugar: CFrame, giro: number)
	e.raiz.CFrame = lugar * e.assento
	for _, q in { { e.Right, 0.74, 0 }, { e.Left, -0.74, math.pi } } do
		if q[1] then
			local a = giro + q[3]
			q[1].Position = v3(q[2], 1.72 + math.cos(a) * 0.36, 0.15 + math.sin(a) * 0.36)
		end
	end
end

------------------------------------------------------------------ veículos

local function novoVeiculo(n: number, q: any): Veiculo
	local m = Moldes:WaitForChild(q.molde):Clone()
	local raiz = m.PrimaryPart :: BasePart
	local o: any = { q = q, n = n, m = m, raiz = raiz, corpo = m:FindFirstChild("Colisao"), visivel = false, pecas = {} }
	-- só a raiz anda; o resto vai soldado nela
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p ~= raiz then
			local s = Instance.new("Weld")
			s.Part0, s.Part1, s.C0 = raiz, p, raiz.CFrame:ToObjectSpace(p.CFrame)
			s.Parent = p
			p.Anchored, p.Massless = false, true
			if p.Name == "RodaD" or p.Name == "RodaT" or p.Name == "Pedivela" then
				table.insert(o.pecas, { s = s, c = s.C0, k = if p.Name == "Pedivela" then 0.5 else 1 })
			end
		end
	end
	o.gui = Ui.criar("BillboardGui", { Name = "Load", Size = UDim2.fromScale(4.4, 1.25), StudsOffsetWorldSpace = v3(0, q.alto + 0.3, 0), Adornee = raiz, MaxDistance = 70, LightInfluence = 0 }, m)
	local fundo = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.COR.vidro, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, o.gui)
	Ui.criar("UICorner", { CornerRadius = UDim.new(0.35, 0) }, fundo)
	Ui.icone("hamburguer", { Position = UDim2.fromScale(0.04, 0.08), Size = UDim2.fromScale(0.26, 0.84) }, fundo)
	o.carga = Ui.texto({ Position = UDim2.fromScale(0.32, 0.14), Size = UDim2.fromScale(0.62, 0.72) }, fundo)
	return o
end

local function mostrar(o: Veiculo, sim: boolean)
	if o.visivel ~= sim then
		o.visivel = sim
		o.m.Parent = if sim then palco else nil
		o.frente, o.atras = nil, nil -- volta a aparecer já na altura certa
	end
end

local function semEntregador(o: any)
	if o.dono then
		o.dono.m:Destroy()
		o.raiz:ClearAllChildren() -- os pontos das mãos e dos pés
		o.dono = nil
	end
end

-- Põe o veículo no lugar da hora `agora`. As duas rodas sobem as guias uma de cada vez, sem degrau.
local function por(o: any, agora: number, camera: Vector3, dt: number)
	local v, q = o.v, o.q
	local naRua = v.s ~= nil
	local x, z, dx, dz, andou
	if naRua then
		x, z, dx, dz, andou = Regras.onde(q.chave, o.n, v.s, v.f, agora)
	else
		x, z, dx, dz = Regras.vaga(q.chave, o.n)
	end
	if not x or (v3(x, 0, z) - camera).Magnitude > SOME then
		mostrar(o, false)
		semEntregador(o)
		return
	end
	mostrar(o, true)
	local meio = q.meio
	local frente, atras = Regras.chao(x + dx * meio, z + dz * meio), Regras.chao(x - dx * meio, z - dz * meio)
	local rapido = 1 - math.exp(-9 * dt)
	o.frente = if o.frente then o.frente + (frente - o.frente) * rapido else frente
	o.atras = if o.atras then o.atras + (atras - o.atras) * rapido else atras
	local lugar = CFrame.lookAt(v3(x, (o.frente + o.atras) / 2, z), v3(x + dx * meio, o.frente, z + dz * meio))
	o.raiz.CFrame = lugar
	if q.chave == "bike" then
		local giro = -(andou or 0) / RODA
		for _, p in o.pecas do
			p.s.C0 = p.c * CFrame.Angles(giro * p.k, 0, 0)
		end
		if naRua then
			o.dono = o.dono or novoEntregador(o.raiz)
			if o.dono then
				pedalar(o.dono, lugar, giro * 0.5)
			end
		else
			semEntregador(o)
		end
	end
end

------------------------------------------------------------------ quadro e prateleira

local function novaParada(l: any, id: string, x: number): Model
	local m = Moldes:WaitForChild(id):Clone()
	m:PivotTo(l.cf * cf(x, CALCADA, -61.2))
	m.Parent = palco
	return m
end

-- mostra as peças `nome`1 até `nome`n
local function ate(m: Model, nome: string, n: number)
	for _, p in m:GetChildren() do
		local i = string.match(p.Name, "^" .. nome .. "(%d+)$")
		if i then
			(p :: BasePart).Transparency = if tonumber(i) :: number <= n then 0 else 1
		end
	end
end

-- Burger Factory completa: as faixas e os frisos dos caminhões ficam de ouro.
local VERDE, FRISO, OURO = Color3.fromRGB(31, 138, 132), Color3.fromRGB(176, 182, 190), Color3.fromRGB(226, 178, 74)
local function dourar(o: any)
	if not o.dourado and string.sub(o.q.chave, 1, 5) == "truck" then
		o.dourado = true
		for _, p in o.m:GetDescendants() do
			if p:IsA("BasePart") and (p.Color == VERDE or p.Color == FRISO) then
				p.Color = OURO
			end
		end
	end
end

local function atualizarLote(n: number, s: any)
	local l = lotes[n]
	local robos = cozinhas[n] and cozinhas[n].robos
	if not s then
		if l.quadro then
			l.quadro:Destroy()
			l.prateleira:Destroy()
			l.quadro, l.ped, l.pac = nil, nil, nil
		end
	else
		if not l.quadro then
			l.quadro = novaParada(l, "delivery_board", 29)
			l.prateleira = novaParada(l, "delivery_shelf", 36.6)
		end
		if l.ped ~= s.ped then
			l.ped = s.ped
			ate(l.quadro, "Note", s.ped)
			l.quadro.Count.SurfaceGui.Texto.Text = tostring(s.ped)
		end
		if l.pac ~= s.pac then
			l.pac = s.pac
			ate(l.prateleira, "Box", math.ceil(s.pac / Regras.CAIXA))
		end
	end
	for _, q in Regras.VEICULOS do
		local v, o = s and s.v[q.chave], l.veiculos[q.chave]
		if v and not o then
			o = novoVeiculo(n, q)
			l.veiculos[q.chave] = o
		elseif o and not v then
			semEntregador(o)
			o.m:Destroy()
			l.veiculos[q.chave] = nil
		end
		if v then
			o.v = v
			o.carga.Text = `{v.n}/{q.leva}`
			o.carga.TextColor3 = if v.n >= q.leva then Ui.COR.verde else Ui.COR.texto
			o.gui.Enabled = v.s == nil
			o.corpo.CanCollide = v.s == nil
			if robos and robos.dourado then
				dourar(o)
			end
		end
	end
end

------------------------------------------------------------------

function Frota.iniciar()
	palco.Parent = workspace
	RunService.RenderStepped:Connect(function(dt)
		local agora, camera = workspace:GetServerTimeNow(), workspace.CurrentCamera.CFrame.Position
		for _, l in lotes do
			for _, o in l.veiculos do
				por(o, agora, camera, dt)
			end
		end
	end)
	task.spawn(function()
		while true do
			for n in lotes do
				atualizarLote(n, cozinhas[n] and cozinhas[n].entregas)
			end
			task.wait(0.2)
		end
	end)
end

return Frota
