-- Desenha a Burger Factory dos seis lotes: os robôs, o letreiro dourado e o título de quem completou. O servidor só conta
-- o que cada robô faz (ver RegrasRobos); aqui se anda, se pisca e se mexe os braços.
-- Só uma peça de cada robô fica presa ao mundo; o resto vai soldado nela.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Caminho = require(Compartilhado:WaitForChild("Caminho"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Regras = require(Compartilhado:WaitForChild("RegrasRobos"))
local Canal = require(script.Parent:WaitForChild("Canal"))
local Carga = require(script.Parent:WaitForChild("Carga"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local cf, v3, giro = CFrame.new, Vector3.new, CFrame.Angles
local LONGE, SOME = 130, 320 -- do lote à câmera, como em Gente: anima menos, depois some
local GIRA_ATE = 480 -- o letreiro se vê da praça
local OURO = Color3.fromRGB(226, 178, 74)
local VERDE, LARANJA, VERMELHO, APAGADO = Color3.fromRGB(31, 138, 132), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 70, 50), Color3.fromRGB(70, 80, 88)
local OLHO = Color3.fromRGB(120, 255, 226)

local Robos = {}
local cozinhas = Canal.cozinhas()
local palco = Instance.new("Folder")
palco.Name = "Robots"

local lotes: { any } = {}
for n = 1, Mapa.LOTES do
	lotes[n] = { cf = Mapa.lote(n), robos = {} }
end

------------------------------------------------------------------ montar

local function soldar(a: BasePart, b: BasePart): Weld
	local s = Instance.new("Weld")
	s.Part0, s.Part1, s.C0 = a, b, a.CFrame:ToObjectSpace(b.CFrame)
	s.Parent = b
	return s
end

-- Solda tudo na peça principal. Os grupos com "Pivot" ficam presos por ele: devolve a solda de cada um, para girar.
local function juntar(m: Model): (BasePart, { [string]: { any } })
	local raiz = m.PrimaryPart :: BasePart
	local juntas = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p ~= raiz then
			local pivo = p.Parent and p.Parent:FindFirstChild("Pivot")
			local s = soldar(if pivo and pivo ~= p then pivo else raiz, p)
			if p == pivo then
				juntas[(p.Parent :: Instance).Name] = { s, s.C0 }
			end
			p.Anchored, p.Massless, p.CanCollide, p.CanQuery = false, true, false, false
		end
	end
	raiz.Anchored = true
	return raiz, juntas
end

local function novoRobo(k: number): any
	local molde = Moldes:FindFirstChild("robot_" .. Regras.ROBOS[k].nome)
	if not molde then
		return nil -- ainda chegando do servidor
	end
	local m = molde:Clone()
	local raiz, juntas = juntar(m)
	local o: any = { m = m, raiz = raiz, juntas = juntas, tronco = m:FindFirstChild("UpperTorso"), olhos = {}, ouro = {}, y = 0, vePiso = 0 }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Eye" then
				table.insert(o.olhos, p)
			elseif p.Name == "Lamp" then
				o.luz = p
			end
			if p:GetAttribute("Ouro") then
				table.insert(o.ouro, { p, p.Color })
			end
		end
	end
	o.gui = Ui.criar("BillboardGui", { Name = "Status", Size = UDim2.fromScale(2.4, 2.4), StudsOffsetWorldSpace = v3(0, 6.6, 0), Adornee = raiz, MaxDistance = 120, LightInfluence = 0, Enabled = false }, m)
	local fundo = Ui.criar("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.COR.vidro, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, o.gui)
	Ui.criar("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fundo)
	o.borda = Ui.borda(fundo, Ui.COR.perigo, 3)
	o.icone = Ui.icone("melhoria", { Position = UDim2.fromScale(0.18, 0.18), Size = UDim2.fromScale(0.64, 0.64) }, fundo)
	o.fumaca = Ui.criar("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(90, 90, 96)), Enabled = false,
		Size = NumberSequence.new(0.5, 1.8), Transparency = NumberSequence.new(0.35, 1), Lifetime = NumberRange.new(0.9, 1.3), Rate = 7,
		Speed = NumberRange.new(2, 3), SpreadAngle = Vector2.new(14, 14), Rotation = NumberRange.new(0, 360), LightInfluence = 0.6,
	}, o.tronco)
	return o
end

-- O que só muda quando o servidor conta outra coisa.
local function vestir(o: any, r: any, dourado: boolean)
	local chave = `{r.estado}/{r.tipo}/{dourado}`
	if o.chave == chave then
		return
	end
	o.chave = chave
	for _, q in o.ouro do
		q[1].Color, q[1].Reflectance = if dourado then OURO else q[2], if dourado then 0.15 else 0
	end
	local parado = r.estado == "parado"
	for _, p in o.olhos do
		p.Color = if parado then APAGADO elseif r.estado == "fraco" then LARANJA else OLHO
		p.Material = if parado then Enum.Material.SmoothPlastic else Enum.Material.Neon
	end
	o.luz.Color = if parado then VERMELHO elseif r.estado == "fraco" then LARANJA else VERDE
	o.fumaca.Enabled = parado and r.tipo == "defeito"
	o.gui.Enabled = r.estado ~= "ok"
	Ui.trocarIcone(o.icone, if r.tipo == "defeito" then "martelo" else "melhoria")
	o.borda.Color = if parado then Ui.COR.perigo else Ui.COR.laranja
end

------------------------------------------------------------------ a cada quadro

-- altura do piso: dentro do restaurante ele é mais alto que a grama
local function piso(n: number, l: any, x: number, z: number): number
	local todas = workspace:FindFirstChild("Restaurants")
	local obra = todas and todas:FindFirstChild("Lot" .. n)
	local pecas = obra and obra:FindFirstChild("Pieces")
	if not pecas then
		return 0
	end
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { pecas }
	local bateu = workspace:Raycast(l.cf * v3(x, 0.8, z), v3(0, -1, 0), filtro)
	return if bateu then bateu.Position.Y - l.cf.Y else 0
end

local function trabalha(k: number, e: any, cena: any): boolean
	if cena then
		return cena.faz ~= nil
	elseif Regras.ROBOS[k].nome == "kitchen" then
		return e.k.monta + e.k.frita + e.k.sova > 0
	end
	return (e.m.pede or 0) > 0
end

local function mover(n: number, l: any, k: number, o: any, e: any, r: any, agora: number, dt: number)
	local cena = Regras.ROBOS[k].cena and e[Regras.ROBOS[k].cena]
	cena = cena and cena.cena
	local x, z, dx, dz, andando = r.x or 0, r.z or 0, 0, 0, false
	local olhar = r.olhar
	if cena then
		x, z, dx, dz, andando = Caminho.em(cena.p, (agora - cena.t) * cena.vel)
		olhar = cena.olhar
		Carga.por(o.m, if cena.carga then cena.carga[1] else "", if cena.carga then cena.carga[2] else 0)
	end
	if not andando and olhar then
		dx, dz = olhar[1] - x, olhar[2] - z
	end
	local rapido = if o.giro then 1 - math.exp(-10 * dt) else 1
	if dx * dx + dz * dz > 1e-6 then
		local certo = math.atan2(-dx, -dz)
		o.giro = (o.giro or certo) + (((certo - (o.giro or certo) + math.pi) % (2 * math.pi)) - math.pi) * rapido
	end
	local relogio = os.clock() + k * 1.7
	if relogio > o.vePiso then
		o.vePiso, o.chao = relogio + 0.25, piso(n, l, x, z)
	end
	o.y += (o.chao - o.y) * rapido
	local parado, fraco = r.estado == "parado", r.estado == "fraco"
	local s = if fraco then relogio * 4 else relogio * 9
	local balanca = if parado then 0 elseif andando then math.abs(math.sin(s)) * 0.12 else (math.sin(relogio * 2) + 1) * 0.04
	o.raiz.CFrame = l.cf * cf(x, o.y + 0.1 + balanca, z) * giro(if andando then -0.06 else 0, o.giro or 0, 0)

	local j = o.juntas
	local cabeca = if parado then giro(-0.45, 0, 0.12) else giro(0, math.sin(relogio * 0.7) * 0.22, 0)
	j.Head[1].C0 = j.Head[2] * cabeca
	local direito, esquerdo = 0, 0
	if not parado then
		if trabalha(k, e, cena) then
			direito, esquerdo = 0.7 + math.sin(s) * 0.5, 0.6 + math.sin(s + 1.6) * 0.45
		elseif andando then
			direito, esquerdo = math.sin(s) * 0.25, -math.sin(s) * 0.5
		end
	end
	j.ArmR[1].C0, j.ArmL[1].C0 = j.ArmR[2] * giro(direito, 0, 0), j.ArmL[2] * giro(esquerdo, 0, 0)

	-- pisca os olhos de vez em quando; com a bateria fraca, a luz toda pisca
	local fecha = not parado and (relogio % 3.7 < 0.13 or (fraco and relogio % 0.7 < 0.3))
	if fecha ~= o.fecha then
		o.fecha = fecha
		for _, p in o.olhos do
			p.Transparency = if fecha then 1 else 0
		end
		o.luz.Transparency = if fecha and fraco then 0.7 else 0
	end
end

local function apagar(l: any, k: number)
	l.robos[k].m:Destroy()
	l.robos[k] = nil
end

-- O hambúrguer de ouro que gira em cima do frigorífico.
local function letreiro(l: any, tem: boolean, longe: number)
	if tem and not l.letreiro then
		local molde = Moldes:FindFirstChild("BurgerSign")
		if molde then
			local m = molde:Clone()
			local raiz, juntas = juntar(m)
			m.Parent = palco
			raiz.CFrame = l.cf * cf(table.unpack(Regras.LETREIRO))
			l.letreiro = { m = m, junta = juntas.Spin }
		end
	elseif l.letreiro and not tem then
		l.letreiro.m:Destroy()
		l.letreiro = nil
	end
	if l.letreiro and longe < GIRA_ATE then
		l.letreiro.junta[1].C0 = l.letreiro.junta[2] * giro(0, os.clock() * 0.5 % (2 * math.pi), 0)
	end
end

local quadro = 0
local function desenhar(dt: number)
	quadro += 1
	local agora, camera = workspace:GetServerTimeNow(), workspace.CurrentCamera.CFrame.Position
	for n, l in lotes do
		local e = cozinhas[n]
		local robos = e and e.k and e.m and e.robos
		local ponto = l.cf:PointToObjectSpace(camera)
		local longe = v3(math.max(0, math.abs(ponto.X) - 60), ponto.Y, math.max(0, math.abs(ponto.Z) - 60)).Magnitude
		letreiro(l, robos ~= nil and robos.partes == #Regras.PARTES, longe)
		local pula = longe > LONGE and (quadro + n) % 4 ~= 0
		for k = 1, #Regras.ROBOS do
			local r, o = robos and robos.r[k], l.robos[k]
			if not r then
				if o then
					apagar(l, k)
				end
				continue
			end
			if not o and longe < SOME then
				o = novoRobo(k)
				l.robos[k] = o
			end
			if o then
				local pai = if longe < SOME then palco else nil
				if o.m.Parent ~= pai then
					o.m.Parent = pai
				end
				if pai and not pula then
					vestir(o, r, robos.dourado)
					mover(n, l, k, o, e, r, agora, if longe > LONGE then dt * 4 else dt)
				end
			end
		end
	end
end

------------------------------------------------------------------ título em cima do nome

local function titulos(texto: string)
	for _, jogador in Players:GetPlayers() do
		local cabeca = jogador.Character and jogador.Character:FindFirstChild("Head")
		if cabeca and jogador:GetAttribute("BurgerFactory") and not cabeca:FindFirstChild("BurgerTitle") then
			local gui = Ui.criar("BillboardGui", { Name = "BurgerTitle", Size = UDim2.fromScale(6.4, 0.8), StudsOffsetWorldSpace = v3(0, 3.1, 0), MaxDistance = 90, LightInfluence = 0 }, cabeca)
			local rotulo = Ui.texto({ Text = texto, Size = UDim2.fromScale(1, 1), TextColor3 = Color3.fromRGB(255, 214, 120) }, gui)
			Ui.criar("UIStroke", { Color = Ui.COR.vidro, Thickness = 2 }, rotulo)
		end
	end
end

function Robos.iniciar(t: (string, any?) -> string)
	palco.Parent = workspace
	RunService.RenderStepped:Connect(desenhar)
	task.spawn(function()
		while true do
			titulos(t("robots.badge"))
			task.wait(1)
		end
	end)
end

return Robos
