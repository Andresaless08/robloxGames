-- O que o lobby precisa além das peças do mapa: o relevo (lago e morros), os bonecos das
-- profissões e os botões da oficina e da escola.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Servidor = script.Parent.Parent
local Oficina = require(Servidor.Oficina)
local Seguranca = require(Servidor.Seguranca)
local Uniformes = require(Servidor.partida.Uniformes)
local Rotulos = require(Servidor.partida.Rotulos)

local Treino = require(script.Parent.Treino)

local Cenario = {}

local FUNDO = -40 -- para onde o chão liso vai enquanto o lago existe
local criados: { Instance } = {}
local chao: { peca: BasePart, lugar: CFrame }? = nil
local ativo = false

local function marcadas(etiqueta: string, mapa: Instance): { BasePart }
	local lista = {}
	for _, parte in CollectionService:GetTagged(etiqueta) do
		if parte:IsA("BasePart") and parte:IsDescendantOf(mapa) then
			table.insert(lista, parte)
		end
	end
	return lista
end

local function botao(parte: BasePart, acao: string, objeto: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = acao
	prompt.ObjectText = objeto
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = parte
	table.insert(criados, prompt)
	return prompt
end

-- O lago e os morros ficam guardados no mapa e só existem enquanto o lobby está no ar.
local function relevo(mapa: Instance)
	local regiao = mapa:FindFirstChild("Relevo")
	if not regiao or not regiao:IsA("TerrainRegion") then
		return
	end
	local canto = regiao:GetAttribute("Canto") :: Vector3
	workspace.Terrain:PasteRegion(regiao, Vector3int16.new(canto.X, canto.Y, canto.Z), true)

	-- sob a cozinha de brincar não fica grama: o capim furaria o piso
	local x1, x2, z1, z2 = table.unpack(Config.Treino.chao)
	local area = Region3.new(Vector3.new(x1 - 4, -8, z1 - 4), Vector3.new(x2 + 4, 4, z2 + 4)):ExpandToGrid(4)
	workspace.Terrain:ReplaceMaterial(area, 4, Enum.Material.Grass, Enum.Material.Cobblestone)

	local liso = workspace:FindFirstChild("Baseplate")
	if liso and liso:IsA("BasePart") then
		chao = { peca = liso, lugar = liso.CFrame }
		liso.CFrame = liso.CFrame + Vector3.new(0, FUNDO, 0)
	end
end

local function boneco(posto: BasePart, papel: string)
	local classe = Config.Classes.papeis[papel]
	Rotulos.placa(posto, `{string.upper(classe.nome)}\n{classe.bonus}`, { largura = 230, altura = 58, subir = 8.5, distancia = 14 })
	local escolher = botao(posto, "Escolher", classe.nome)
	escolher:SetAttribute("Janela", "classe") -- mostra o preço e o que já é seu
	escolher.Triggered:Connect(function(jogador)
		if Seguranca.noRitmo(jogador) then
			Oficina.escolherClasse(jogador, papel, true)
		end
	end)

	task.spawn(function()
		local modelo = Uniformes.criar(papel)
		if not ativo then
			modelo:Destroy()
			return
		end
		modelo:PivotTo(posto.CFrame * CFrame.new(0, posto.Size.Y / 2, 0))
		modelo.Parent = workspace
		table.insert(criados, modelo)
		local humanoide = modelo:FindFirstChildOfClass("Humanoid")
		local animador = humanoide and humanoide:FindFirstChildOfClass("Animator")
		if animador then
			local animacao = Instance.new("Animation")
			animacao.AnimationId = modelo:GetAttribute("AnimParado")
			local trilha = animador:LoadAnimation(animacao)
			trilha.Looped = true
			trilha:Play()
		end
	end)
end

function Cenario.iniciar(mapa: Instance)
	ativo = true
	relevo(mapa)
	for _, posto in marcadas("PostoDeClasse", mapa) do
		local papel = posto:GetAttribute("Papel")
		if Config.Classes.papeis[papel] then
			boneco(posto, papel)
		end
	end
	for _, posto in marcadas("PostoDeMelhorias", mapa) do
		-- quem abre a janela é o aparelho do jogador (Cliente/Vila.luau)
		botao(posto, "Melhorias", "Oficina"):SetAttribute("Janela", "melhorias")
	end
	for _, posto in marcadas("PostoDoPremio", mapa) do
		botao(posto, "Falar", "Dona Mimosa"):SetAttribute("Janela", "presente")
	end
	Treino.iniciar(mapa)
end

function Cenario.parar()
	ativo = false
	Treino.parar()
	for _, coisa in criados do
		coisa:Destroy()
	end
	table.clear(criados)
	workspace.Terrain:Clear()
	if chao then
		chao.peca.CFrame = chao.lugar
		chao = nil
	end
end

return Cenario
