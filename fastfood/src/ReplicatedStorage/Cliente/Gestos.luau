-- Desenha os gestos que o servidor manda (colher, despejar, limpar...): mexe as juntas
-- do boneco por cima da animação dele e põe a ferramenta na mão (Cliente/Ferramentas).
-- Vale para os jogadores e para os funcionários. Só visual.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ferramentas = require(script.Parent.Ferramentas)

local Gestos = {}

local TEXTOS = { colher_trigo = "Colhendo trigo...", colher_milho = "Colhendo milho...", mesa = "Limpando a mesa...",
	moinho = "No moinho...", balcao = "Entregando...", montar = "Montando...", fritadeira = "Colocando para fritar...", caminhao = "Pegando a carne..." }
local PERNAS = { Root = true, RightHip = true, LeftHip = true, RightKnee = true, LeftKnee = true }

type Pose = { [string]: CFrame }
type Gesto = {
	nome: string,
	item: string,
	inicio: number,
	segundos: number,
	ferramentas: { { modelo: Model, mao: string } }, -- mao: "Right", "Left" ou "Ambas"
	barra: BillboardGui?,
}
type Boneco = {
	juntas: { [string]: Instance },
	vez: number,
	gesto: Gesto?,
}

local bonecos: { [Model]: Boneco } = {}

local function r(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

local sin, abs, clamp, pi = math.sin, math.abs, math.clamp, math.pi

------------------------------------------------------------------ Os movimentos
-- t = segundos desde o começo; p = parte já feita (0 a 1).
-- Ombro +X levanta o braço para a frente; cotovelo +X dobra; cintura -X curva o tronco;
-- quadril +X levanta a coxa; joelho -X dobra a perna.

local function agachar(quanto: number): Pose
	return {
		Root = CFrame.new(0, -0.9 * quanto, 0),
		RightHip = r(55 * quanto),
		LeftHip = r(55 * quanto),
		RightKnee = r(-95 * quanto),
		LeftKnee = r(-95 * quanto),
	}
end

local function juntar(a: Pose, b: Pose): Pose
	for nome, cf in b do
		a[nome] = cf
	end
	return a
end

-- as duas mãos à frente, segurando a mesma coisa
local function carregar(ombro: number, cotovelo: number): Pose
	return {
		RightShoulder = r(ombro, 0, -6),
		LeftShoulder = r(ombro, 0, 6),
		RightElbow = r(cotovelo),
		LeftElbow = r(cotovelo),
	}
end

local MOVIMENTOS: { [string]: (number, number) -> Pose } = {
	-- curvado, a foice varre de um lado ao outro e a outra mão segura o maço
	colher_trigo = function(t)
		local golpe = sin(t * 7.5)
		return juntar(agachar(0.45), {
			Waist = r(-32, 22 * golpe, 0),
			Neck = r(-15),
			RightShoulder = r(58, 0, 18 + 34 * golpe),
			RightElbow = r(22 - 12 * golpe),
			LeftShoulder = r(62, 0, 8),
			LeftElbow = r(30),
		})
	end,
	-- em pé, uma mão e depois a outra puxam a espiga para baixo
	colher_milho = function(t)
		local function puxar(fase: number): (CFrame, CFrame)
			local k = (t * 1.5 + fase) % 1
			local desce = if k < 0.55 then 0 else sin((k - 0.55) / 0.45 * pi)
			return r(108 - 62 * desce, 0, 0), r(18 + 70 * desce)
		end
		local ombroD, cotoveloD = puxar(0)
		local ombroE, cotoveloE = puxar(0.5)
		return {
			Waist = r(-8, 10 * sin(t * 4.7), 0),
			Neck = r(12),
			RightShoulder = ombroD,
			RightElbow = cotoveloD,
			LeftShoulder = ombroE,
			LeftElbow = cotoveloE,
		}
	end,
	-- levanta o saco e vira, sacudindo
	moinho = function(t, p)
		local vira = sin(p * pi)
		return juntar(carregar(55 + 45 * vira, 45 - 20 * vira + 8 * sin(t * 18) * vira), {
			Waist = r(-6 - 20 * vira),
		})
	end,
	-- empurra a pá para dentro e puxa de volta
	forno = function(_, p)
		local empurra = sin(p * pi)
		return juntar(carregar(30 + 55 * empurra, 72 - 62 * empurra), {
			Waist = r(-6 - 24 * empurra),
			RightHip = r(22 * empurra),
			LeftHip = r(-14 * empurra),
		})
	end,
	armario = function(_, p)
		local sobe = sin(p * pi)
		return juntar(carregar(35 + 70 * sobe, 60 - 35 * sobe), { Neck = r(16 * sobe) })
	end,
	cocho = function(t, p)
		local vira = sin(p * pi)
		return juntar(agachar(0.2 * vira), juntar(carregar(52, 30 + 6 * sin(t * 16) * vira), { Waist = r(-38 * vira) }))
	end,
	-- abaixa, pega a caixa e levanta
	caminhao = function(_, p)
		local baixo = sin(clamp(p / 0.75, 0, 1) * pi)
		return juntar(agachar(baixo * 0.8), juntar(carregar(40 + 10 * baixo, 68 - 40 * baixo), { Waist = r(-28 * baixo) }))
	end,
	doca = function(_, p)
		local vai = sin(p * pi)
		return juntar(carregar(48 + 35 * vai, 65 - 40 * vai), { Waist = r(-16 * vai) })
	end,
	-- desce o cesto no óleo e sacode
	fritadeira = function(t, p)
		local desce = sin(p * pi)
		return {
			Waist = r(-18 * desce),
			Neck = r(-12),
			RightShoulder = r(72 - 30 * desce, 0, 0),
			RightElbow = r(28 + 24 * desce + 7 * sin(t * 22) * desce),
			LeftShoulder = r(12, 0, -12),
			LeftElbow = r(20),
		}
	end,
	montar = function(t)
		local k = sin(t * 13)
		return {
			Waist = r(-14),
			Neck = r(-22),
			RightShoulder = r(42 + 14 * k, 0, -8),
			RightElbow = r(58 - 18 * k),
			LeftShoulder = r(42 - 14 * k, 0, 8),
			LeftElbow = r(58 + 18 * k),
		}
	end,
	balcao = function(_, p)
		local vai = sin(p * pi)
		return juntar(carregar(32 + 48 * vai, 68 - 55 * vai), { Waist = r(-12 * vai) })
	end,
	-- o pano faz círculos no tampo
	mesa = function(t)
		return {
			Waist = r(-34, 8 * sin(t * 9), 0),
			Neck = r(-12),
			RightShoulder = r(72 + 20 * sin(t * 9), 0, 22 * math.cos(t * 9)),
			RightElbow = r(12),
			LeftShoulder = r(22, 0, -10),
			LeftElbow = r(25),
		}
	end,
	-- chama o caminhão com o braço no alto
	vaca = function(t)
		return {
			Neck = r(8),
			RightShoulder = r(0, 0, 150 + 18 * sin(t * 13)),
			RightElbow = r(0, 0, 20 * sin(t * 13)),
		}
	end,
}

------------------------------------------------------------------ Ferramentas na mão

local function ferramentasDe(nome: string, item: string): { { string } }
	if nome == "colher_trigo" then
		return { { "foice", "Right" }, { "feixe", "Left" } }
	elseif nome == "colher_milho" then
		return { { "espiga", "Right" } }
	elseif nome == "moinho" then
		return { { if item == "trigo" then "trigo_bracada" else "saco", "Ambas" } }
	elseif nome == "forno" then
		return { { "pa_forno", "Ambas" } }
	elseif nome == "armario" then
		return { { "bandeja_paes", "Ambas" } }
	elseif nome == "cocho" then
		return { { "balde_milho", "Ambas" } }
	elseif nome == "caminhao" or nome == "doca" then
		return { { "caixa_carne", "Ambas" } }
	elseif nome == "fritadeira" then
		return { { "cesto_carne", "Right" } }
	elseif nome == "montar" then
		return { { "pao", "Right" }, { "carne", "Left" } }
	elseif nome == "balcao" then
		return { { "bandeja_lanche", "Ambas" } }
	elseif nome == "mesa" then
		return { { "pano", "Right" } }
	end
	return {}
end

-- quanto a ferramenta inclina durante o gesto, além de acompanhar o corpo
local function inclinacao(nome: string, t: number, p: number): CFrame
	if nome == "colher_trigo" then
		return r(-25, 40 * sin(t * 7.5), 0)
	elseif nome == "moinho" then
		return r(-70 * sin(p * pi))
	elseif nome == "cocho" then
		return r(-80 * sin(p * pi))
	end
	return CFrame.identity
end

local function posicionar(modelo: Model, gesto: Gesto, t: number, p: number)
	local raiz = modelo:FindFirstChild("HumanoidRootPart") :: BasePart?
	local direita = modelo:FindFirstChild("RightHand") :: BasePart?
	local esquerda = modelo:FindFirstChild("LeftHand") :: BasePart?
	if not raiz or not direita or not esquerda then
		return
	end
	local rumo = raiz.CFrame.Rotation * inclinacao(gesto.nome, t, p)
	for _, f in gesto.ferramentas do
		local onde = if f.mao == "Right"
			then direita.Position
			elseif f.mao == "Left" then esquerda.Position
			else (direita.Position + esquerda.Position) / 2
		f.modelo:PivotTo(CFrame.new(onde) * rumo)
	end
end

------------------------------------------------------------------ Começo e fim

local function barraDe(modelo: Model, texto: string): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Progresso"
	gui.Size = UDim2.fromOffset(150, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = modelo:FindFirstChild("HumanoidRootPart") :: BasePart?

	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.new(1, 0, 0, 20)
	rotulo.BackgroundTransparency = 1
	rotulo.Font = Enum.Font.GothamBold
	rotulo.TextSize = 14
	rotulo.TextColor3 = Color3.fromRGB(255, 246, 229)
	rotulo.TextStrokeTransparency = 0.3
	rotulo.Text = texto
	rotulo.Parent = gui

	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.new(1, 0, 0, 10)
	fundo.Position = UDim2.fromOffset(0, 22)
	fundo.BackgroundColor3 = Color3.fromRGB(58, 42, 32)
	fundo.BorderSizePixel = 0
	fundo.Parent = gui

	local cheio = Instance.new("Frame")
	cheio.Name = "Cheio"
	cheio.Size = UDim2.fromScale(0, 1)
	cheio.BackgroundColor3 = Color3.fromRGB(244, 166, 58)
	cheio.BorderSizePixel = 0
	cheio.Parent = fundo

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function terminar(boneco: Boneco)
	local gesto = boneco.gesto
	if not gesto then
		return
	end
	boneco.gesto = nil
	for _, f in gesto.ferramentas do
		f.modelo:Destroy()
	end
	if gesto.barra then
		gesto.barra:Destroy()
	end
	for _, junta in boneco.juntas do
		(junta :: any).Transform = CFrame.identity
	end
end

local function comecar(modelo: Model, boneco: Boneco)
	terminar(boneco)
	local nome = modelo:GetAttribute("Gesto")
	if type(nome) ~= "string" or not MOVIMENTOS[nome] then
		return
	end

	table.clear(boneco.juntas)
	for _, d in modelo:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			boneco.juntas[d.Name] = d
		end
	end

	local item = modelo:GetAttribute("GestoItem") or ""
	local gesto: Gesto = {
		nome = nome,
		item = item,
		inicio = os.clock(),
		segundos = math.max(0.1, modelo:GetAttribute("GestoSegundos") or 1),
		ferramentas = {},
	}
	for _, dados in ferramentasDe(nome, item) do
		local peca = Ferramentas.criar(dados[1])
		if peca then
			peca.Parent = workspace
			table.insert(gesto.ferramentas, { modelo = peca, mao = dados[2] })
		end
	end
	boneco.gesto = gesto

	-- o próprio jogador se vira para o que está fazendo e vê quanto falta
	if modelo == Players.LocalPlayer.Character then
		local raiz = modelo:FindFirstChild("HumanoidRootPart") :: BasePart?
		local alvo = modelo:GetAttribute("GestoAlvo")
		if raiz and alvo then
			local plano = Vector3.new(alvo.X, raiz.Position.Y, alvo.Z)
			if (plano - raiz.Position).Magnitude > 0.5 then
				raiz.CFrame = CFrame.lookAt(raiz.Position, plano)
			end
		end
		if TEXTOS[nome] then
			gesto.barra = barraDe(modelo, TEXTOS[nome])
		end
	end
end

------------------------------------------------------------------ Cada quadro

-- todos os bonecos que podem gesticular agora
local function presentes(): { Model }
	local lista = {}
	for _, jogador in Players:GetPlayers() do
		if jogador.Character then
			table.insert(lista, jogador.Character)
		end
	end
	local visual = workspace:FindFirstChild("Visual")
	local funcionarios = visual and visual:FindFirstChild("Funcionarios")
	if funcionarios then
		for _, modelo in funcionarios:GetChildren() do
			if modelo:IsA("Model") then
				table.insert(lista, modelo)
			end
		end
	end
	return lista
end

-- Depois da animação do Roblox e antes da física: o gesto entra por cima.
local function mexer()
	for _, modelo in presentes() do
		local boneco = bonecos[modelo]
		if not boneco then
			if not modelo:GetAttribute("GestoVez") then
				continue
			end
			boneco = { juntas = {}, vez = 0 }
			bonecos[modelo] = boneco
		end
		local vez = modelo:GetAttribute("GestoVez") or 0
		if vez ~= boneco.vez then
			boneco.vez = vez
			comecar(modelo, boneco)
		end
		local gesto = boneco.gesto
		if not gesto then
			continue
		end
		local t = os.clock() - gesto.inicio
		if t >= gesto.segundos or modelo:GetAttribute("Gesto") == "" then
			terminar(boneco)
			continue
		end
		local p = t / gesto.segundos
		local peso = clamp(math.min(t, gesto.segundos - t) / 0.15, 0, 1)
		local raiz = modelo:FindFirstChild("HumanoidRootPart") :: BasePart?
		local andando = raiz ~= nil and (raiz.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 3
		for nome, cf in MOVIMENTOS[gesto.nome](t, p) do
			local junta = boneco.juntas[nome] :: any
			if junta and not (andando and PERNAS[nome]) then
				junta.Transform = junta.Transform:Lerp(cf, peso)
			end
		end
		if gesto.barra then
			local cheio = gesto.barra:FindFirstChild("Cheio", true) :: Frame
			cheio.Size = UDim2.fromScale(clamp(p, 0, 1), 1)
		end
	end

	for modelo, boneco in bonecos do
		if not modelo.Parent then
			terminar(boneco)
			bonecos[modelo] = nil
		end
	end
end

-- as mãos já estão no lugar: as ferramentas vão atrás delas
local function segurar()
	for modelo, boneco in bonecos do
		local gesto = boneco.gesto
		if gesto then
			local t = os.clock() - gesto.inicio
			posicionar(modelo, gesto, t, clamp(t / gesto.segundos, 0, 1))
		end
	end
end

local iniciado = false

function Gestos.iniciar()
	if iniciado then
		return
	end
	iniciado = true
	RunService.PreSimulation:Connect(mexer)
	RunService.PreRender:Connect(segurar)
end

return Gestos
