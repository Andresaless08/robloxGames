-- A aparência dos clientes e dos funcionários. Os clientes são avatares de amigos dos jogadores, sem nome;
-- quem está jogando neste servidor nunca aparece. Faltando amigos, entram pessoas comuns.
-- Os modelos ficam em ReplicatedStorage.People; cada aparelho copia dali (Cliente/Gente).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AMIGOS_MAXIMO = 14
local MAIOR_ACESSORIO = 4 -- studs; asas e placas gigantes tapariam a mesa
local ANIMACOES = { AnimAndar = "walk", AnimParado = "idle", AnimSentar = "sit" }

local rgb, cf, v3 = Color3.fromRGB, CFrame.new, Vector3.new
local pasta = Instance.new("Folder")
pasta.Name = "People"
pasta.Parent = ReplicatedStorage

local Figurantes = {}
local sorteio = Random.new()
local comuns: { string } = {}
local amigos: { { nome: string, id: number, de: Player } } = {}
local seguinte = 0

local function guardar(modelo: Model, nome: string)
	local animate = modelo:FindFirstChild("Animate") -- diz quais animações a pessoa usa
	for atributo, qual in ANIMACOES do
		local grupo = animate and animate:FindFirstChild(qual)
		local animacao = grupo and grupo:FindFirstChildOfClass("Animation")
		if animacao then
			modelo:SetAttribute(atributo, animacao.AnimationId)
		end
	end
	for _, item in modelo:GetChildren() do
		local peca = item:IsA("Accessory") and item:FindFirstChild("Handle")
		if peca and math.max(peca.Size.X, peca.Size.Y, peca.Size.Z) > MAIOR_ACESSORIO then
			item:Destroy()
		end
	end
	for _, item in modelo:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Sound") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = item.Name == "HumanoidRootPart" -- o resto fica solto para animar
			item.Massless = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			item.EvaluateStateMachine = false -- não cai nem morre
			item.RequiresNeck = false
		end
	end
	local raiz = modelo:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoide = modelo:FindFirstChildOfClass("Humanoid") :: Humanoid
	modelo.PrimaryPart = raiz
	modelo:SetAttribute("Altura", humanoide.HipHeight + raiz.Size.Y / 2) -- da sola ao centro
	modelo.Name = nome
	modelo:SetAttribute("Pecas", #modelo:GetDescendants()) -- o aparelho só usa quando chegaram todas
	modelo.Parent = pasta
end

------------------------------------------------------------------ pessoas comuns e garçom

local function vestir(modelo: Model, onde: string, tamanho: Vector3, lugar: CFrame, cor: Color3, material: Enum.Material?)
	local parte = modelo:FindFirstChild(onde) :: BasePart?
	if not parte then
		return
	end
	local p = Instance.new("Part")
	p.Name = "Wear"
	p.Size, p.Color, p.Material = tamanho, cor, material or Enum.Material.Fabric
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = parte.CFrame * lugar
	local solda = Instance.new("Weld")
	solda.Part0, solda.Part1, solda.C0 = parte, p, lugar
	solda.Parent = p
	p.Parent = modelo
end

local function pessoa(pele: Color3, camisa: Color3, calca: Color3, altura: number?): Model
	local d = Instance.new("HumanoidDescription")
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor = pele, camisa, pele, pele
	d.LeftLegColor, d.RightLegColor = calca, calca
	d.HeightScale = altura or 1
	return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
end

local PELES = { rgb(255, 219, 184), rgb(234, 184, 146), rgb(198, 140, 100), rgb(146, 96, 66), rgb(104, 68, 48) }
local CABELOS = { rgb(44, 34, 30), rgb(92, 60, 38), rgb(196, 148, 78), rgb(150, 70, 40), rgb(60, 58, 62) }
local PESSOAS = { -- pele, camisa, calça, cabelo, corte, altura
	{ 1, rgb(214, 82, 70), rgb(58, 82, 122), 2, "curto", 1 },
	{ 4, rgb(244, 190, 70), rgb(60, 58, 66), 1, "longo", 0.96 },
	{ 2, rgb(74, 146, 190), rgb(120, 96, 70), 3, "rabo", 0.95 },
	{ 5, rgb(120, 178, 96), rgb(58, 82, 122), 1, "curto", 1.04 },
	{ 3, rgb(230, 226, 214), rgb(96, 62, 88), 4, "longo", 0.98 },
	{ 1, rgb(148, 104, 172), rgb(70, 74, 80), 5, "bone", 1.02 },
	{ 3, rgb(238, 140, 80), rgb(74, 92, 74), 1, "rabo", 0.94 },
	{ 2, rgb(62, 120, 104), rgb(178, 158, 126), 2, "bone", 1 },
}

local function pentear(m: Model, corte: string, cor: Color3, camisa: Color3)
	if corte == "bone" then
		vestir(m, "Head", v3(1.3, 0.5, 1.3), cf(0, 0.5, 0), camisa)
		vestir(m, "Head", v3(1.2, 0.1, 0.7), cf(0, 0.32, -0.9), camisa)
		vestir(m, "Head", v3(1.26, 0.5, 0.3), cf(0, 0.05, 0.52), cor)
		return
	end
	vestir(m, "Head", v3(1.32, 0.4, 1.32), cf(0, 0.52, 0.03), cor)
	vestir(m, "Head", v3(1.3, 0.9, 0.35), cf(0, 0.18, 0.52), cor)
	if corte == "longo" then
		vestir(m, "Head", v3(1.36, 1.3, 0.4), cf(0, -0.4, 0.55), cor)
		vestir(m, "Head", v3(0.22, 1.3, 0.8), cf(-0.66, -0.12, 0.25), cor)
		vestir(m, "Head", v3(0.22, 1.3, 0.8), cf(0.66, -0.12, 0.25), cor)
	elseif corte == "rabo" then
		vestir(m, "Head", v3(0.45, 1.1, 0.45), cf(0, 0.05, 0.9) * CFrame.Angles(0.35, 0, 0), cor)
	end
end

local function prepararComuns()
	local creme, verde, preto = rgb(255, 246, 229), rgb(31, 138, 132), rgb(48, 44, 42)
	local g = pessoa(PELES[2], creme, preto)
	pentear(g, "curto", CABELOS[2], creme)
	vestir(g, "UpperTorso", v3(1.7, 1.2, 0.12), cf(0, -0.1, -0.56), verde) -- avental
	vestir(g, "LowerTorso", v3(1.7, 0.9, 0.12), cf(0, -0.25, -0.56), verde)
	vestir(g, "Head", v3(1.36, 0.42, 1.36), cf(0, 0.66, 0), verde) -- boné
	vestir(g, "Head", v3(1.3, 0.1, 0.7), cf(0, 0.48, -0.95), verde)
	guardar(g, "garcom")
	-- os outros funcionários: o nome é a área em que trabalham (Progresso.AREAS)
	local branco, palha, couro, jeans = rgb(246, 246, 242), rgb(226, 190, 112), rgb(112, 70, 42), rgb(62, 92, 140)
	local liso = Enum.Material.SmoothPlastic
	-- os das máquinas: chapéu de cozinheiro, e cada um com sua cor de avental
	for _, q in {
		{ "mill", 2, 3, "rabo", rgb(232, 206, 150), 0.97 }, { "dough", 5, 1, "curto", rgb(238, 158, 72), 1 }, { "oven", 4, 1, "curto", rgb(214, 82, 70), 1.03 },
		{ "grinder", 1, 4, "curto", rgb(122, 104, 92), 1.05 }, { "fryer", 3, 5, "rabo", rgb(84, 142, 92), 0.95 }, { "assembly", 1, 2, "longo", rgb(74, 126, 190), 0.98 },
	} do
		local c = pessoa(PELES[q[2]], branco, rgb(70, 74, 80), q[6])
		pentear(c, q[4], CABELOS[q[3]], branco)
		vestir(c, "UpperTorso", v3(1.7, 1.2, 0.12), cf(0, -0.1, -0.56), q[5])
		vestir(c, "LowerTorso", v3(1.7, 0.9, 0.12), cf(0, -0.25, -0.56), q[5])
		vestir(c, "Head", v3(1.36, 0.5, 1.36), cf(0, 0.72, 0), branco, liso)
		vestir(c, "Head", v3(1.62, 0.6, 1.62), cf(0, 1.22, 0), branco, liso)
		guardar(c, q[1])
	end
	local a = pessoa(PELES[1], rgb(120, 178, 96), jeans, 1.02)
	pentear(a, "curto", CABELOS[3], palha)
	vestir(a, "UpperTorso", v3(1.3, 1, 0.12), cf(0, -0.2, -0.56), jeans) -- jardineira
	for _, x in { -0.5, 0.5 } do
		vestir(a, "UpperTorso", v3(0.25, 0.9, 1.16), cf(x, 0.42, 0), jeans)
	end
	vestir(a, "Head", v3(2.5, 0.1, 2.5), cf(0, 0.6, 0), palha, liso) -- chapéu de palha
	vestir(a, "Head", v3(1.4, 0.5, 1.4), cf(0, 0.85, 0), palha, liso)
	vestir(a, "Head", v3(1.44, 0.16, 1.44), cf(0, 0.72, 0), rgb(214, 82, 70))
	guardar(a, "field")
	local q = pessoa(PELES[3], rgb(196, 84, 60), jeans, 1.04)
	pentear(q, "curto", CABELOS[1], couro)
	for _, x in { -0.62, 0.62 } do -- colete aberto
		vestir(q, "UpperTorso", v3(0.72, 1.3, 1.18), cf(x, 0, 0), couro, liso)
	end
	vestir(q, "Head", v3(2.1, 0.12, 2.4), cf(0, 0.6, 0), couro, liso) -- chapéu de vaqueiro
	vestir(q, "Head", v3(0.12, 0.35, 2.2), cf(-1.05, 0.74, 0), couro, liso)
	vestir(q, "Head", v3(0.12, 0.35, 2.2), cf(1.05, 0.74, 0), couro, liso)
	vestir(q, "Head", v3(1.3, 0.7, 1.4), cf(0, 0.95, 0), couro, liso)
	guardar(q, "cattle")
	-- quem só vem nos eventos (ModuloEventos): o crítico, de terno e caderninho, e quem busca a festa
	local terno, vermelho = rgb(44, 48, 62), rgb(196, 44, 52)
	local cr = pessoa(PELES[2], terno, terno, 1.03)
	pentear(cr, "curto", CABELOS[5], terno)
	vestir(cr, "UpperTorso", v3(0.6, 1.3, 0.1), cf(0, 0.1, -0.54), branco) -- camisa e gravata-borboleta
	vestir(cr, "UpperTorso", v3(0.55, 0.22, 0.12), cf(0, 0.62, -0.6), vermelho)
	vestir(cr, "Head", v3(0.62, 0.13, 0.1), cf(0, -0.2, -0.62), CABELOS[5]) -- bigode
	vestir(cr, "Head", v3(1.8, 0.1, 1.8), cf(0, 0.6, 0), terno, liso) -- cartola
	vestir(cr, "Head", v3(1.25, 1, 1.25), cf(0, 1.12, 0), terno, liso)
	vestir(cr, "Head", v3(1.29, 0.2, 1.29), cf(0, 0.76, 0), vermelho)
	vestir(cr, "LeftHand", v3(0.75, 0.95, 0.12), cf(0, -0.25, -0.3) * CFrame.Angles(-0.5, 0, 0), vermelho, liso) -- caderninho
	vestir(cr, "LeftHand", v3(0.65, 0.85, 0.14), cf(0, -0.25, -0.3) * CFrame.Angles(-0.5, 0, 0), branco, liso)
	guardar(cr, "critic")
	local fe = pessoa(PELES[4], rgb(244, 166, 58), jeans, 0.95)
	pentear(fe, "longo", CABELOS[1], creme)
	for k, cor in { verde, rgb(255, 214, 90), vermelho, creme } do -- chapéu de festa, em degraus
		vestir(fe, "Head", v3(1.06 - k * 0.24, 0.32, 1.06 - k * 0.24), cf(0, 0.6 + k * 0.3, 0) * CFrame.Angles(0, k * 0.5, 0), cor, liso)
	end
	guardar(fe, "party")
	for k, q in PESSOAS do
		local ok, erro = pcall(function()
			local m = pessoa(PELES[q[1]], q[2], q[3], q[6])
			pentear(m, q[5], CABELOS[q[4]], q[2])
			guardar(m, "p" .. k)
			table.insert(comuns, "p" .. k)
		end)
		if not ok then
			warn("Pessoa comum não saiu: " .. tostring(erro))
		end
	end
end

------------------------------------------------------------------ amigos

-- Sem amigos, com lista privada ou sem internet, o jogo segue com as pessoas comuns.
local function amigosDe(jogador: Player): { number }
	local ids = {}
	pcall(function()
		local paginas = Players:GetFriendsAsync(jogador.UserId)
		while true do
			for _, amigo in paginas:GetCurrentPage() do
				table.insert(ids, amigo.Id)
			end
			if paginas.IsFinished then
				break
			end
			paginas:AdvanceToNextPageAsync()
		end
	end)
	sorteio:Shuffle(ids)
	return ids
end

local function tirar(k: number)
	local modelo = pasta:FindFirstChild(amigos[k].nome)
	if modelo then
		modelo:Destroy()
	end
	table.remove(amigos, k)
end

local function chegou(jogador: Player)
	-- quem entrou deixa de ser cliente
	for k = #amigos, 1, -1 do
		if amigos[k].id == jogador.UserId then
			tirar(k)
		end
	end
	local vistos = {}
	for _, a in amigos do
		vistos[a.id] = true
	end
	-- divide as vagas entre os jogadores do servidor
	local cota, postos = math.ceil(AMIGOS_MAXIMO / #Players:GetPlayers()), 0
	for _, id in amigosDe(jogador) do
		if postos >= cota or not jogador.Parent then
			break
		end
		if not vistos[id] and not Players:GetPlayerByUserId(id) then
			local ok, modelo = pcall(function()
				local descricao = Players:GetHumanoidDescriptionFromUserIdAsync(id)
				return Players:CreateHumanoidModelFromDescriptionAsync(descricao, Enum.HumanoidRigType.R15)
			end)
			if ok and modelo and jogador.Parent and not Players:GetPlayerByUserId(id) then
				if #amigos >= AMIGOS_MAXIMO then
					tirar(1)
				end
				seguinte += 1
				guardar(modelo, "a" .. seguinte)
				table.insert(amigos, { nome = "a" .. seguinte, id = id, de = jogador })
				postos += 1
			end
		end
	end
end

-- Nome do modelo de um cliente novo: um amigo que não esteja em `usados`; se acabaram, uma pessoa
-- comum; se acabaram também, repete alguém.
function Figurantes.sortear(usados: { [string]: boolean }): string
	local nomes = {}
	for _, a in amigos do
		table.insert(nomes, a.nome)
	end
	for _, lista in { nomes, comuns } do
		local livres = {}
		for _, nome in lista do
			if not usados[nome] then
				table.insert(livres, nome)
			end
		end
		if #livres > 0 then
			local nome = livres[sorteio:NextInteger(1, #livres)]
			usados[nome] = true
			return nome
		end
	end
	table.move(comuns, 1, #comuns, #nomes + 1, nomes)
	return if #nomes > 0 then nomes[sorteio:NextInteger(1, #nomes)] else "p1"
end

function Figurantes.iniciar()
	task.spawn(prepararComuns)
	Players.PlayerAdded:Connect(chegou)
	for _, jogador in Players:GetPlayers() do
		task.spawn(chegou, jogador)
	end
	Players.PlayerRemoving:Connect(function(jogador)
		for k = #amigos, 1, -1 do
			if amigos[k].de == jogador then
				tirar(k)
			end
		end
	end)
end

return Figurantes
