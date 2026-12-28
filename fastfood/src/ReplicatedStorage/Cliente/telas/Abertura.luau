-- A cena de abertura no aparelho do jogador: câmera na porta do restaurante, legenda do
-- vovô e o botão de pular. Quem marca o tempo é o servidor (Estado: fase, fala e palco).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Ui = require(script.Parent.Parent.Ui)

local Abertura = {}

local DOURADO = Color3.fromRGB(255, 200, 87)

-- cada tomada: de onde a câmera sai, onde chega e para onde olha (a partir dos pés do vovô)
local function v3(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end
local TOMADAS = {
	[0] = { de = v3(-9, 6, 22), ate = v3(0, 7, 20), olha = v3(0, 7, -2) }, -- a fachada, do meio da rua
	[1] = { de = v3(0, 5, 13), ate = v3(0, 4.8, 11), olha = v3(0, 2.7, 0) },
	[2] = { de = v3(0, 6, 17), ate = v3(0, 6, 15.5), olha = v3(0, 3, 0) }, -- a equipe
	[3] = { de = v3(3, 5, 10.5), ate = v3(1.5, 4.8, 10), olha = v3(0, 3, 0) },
	[4] = { de = v3(0, 6, 15), ate = v3(0, 9, 21), olha = v3(0, 4, -1) }, -- despedida
}

function Abertura.criar(): (estado: Instance) -> ()
	local jogador = Players.LocalPlayer
	local playerGui = jogador:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Abertura"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 10
	gui.IgnoreGuiInset = true
	gui.Enabled = false

	-- as faixas pretas vão de borda a borda, por baixo até do recorte da câmera do celular
	local faixas = Instance.new("ScreenGui")
	faixas.Name = "Faixas"
	faixas.ResetOnSpawn = false
	faixas.DisplayOrder = 9
	faixas.ScreenInsets = Enum.ScreenInsets.None
	faixas.Enabled = false

	local function tarja(y: number, ancora: number): Frame
		local quadro = Instance.new("Frame")
		quadro.BackgroundColor3 = Color3.new(0, 0, 0)
		quadro.BorderSizePixel = 0
		quadro.Size = UDim2.fromScale(1, 0.09)
		quadro.Position = UDim2.fromScale(0, y)
		quadro.AnchorPoint = Vector2.new(0, ancora)
		quadro.Parent = faixas
		return quadro
	end
	tarja(0, 0)
	tarja(1, 1)

	local legenda = Ui.vidro(gui, UDim2.fromOffset(540, 96), UDim2.new(0.5, 0, 0.89, 0), Vector2.new(0.5, 1), 18)
	local nome = Ui.forma(legenda, UDim2.fromOffset(84, 28), UDim2.fromOffset(22, -14), DOURADO, UDim.new(0.5, 0))
	local letreiro = Ui.texto(nome, "VOVÔ", UDim2.fromScale(1, 1), UDim2.new(), 17)
	letreiro.FontFace = Ui.fontes.numero
	letreiro.TextColor3 = Ui.cores.vidro
	local fala = Ui.texto(legenda, "", UDim2.fromOffset(492, 66), UDim2.fromOffset(24, 20), 24)
	fala.FontFace = Ui.fontes.numero
	fala.TextColor3 = Ui.cores.branco
	fala.TextXAlignment = Enum.TextXAlignment.Left

	local pular = Ui.botao(gui, "PULAR", Ui.cores.vidro, UDim2.fromOffset(140, 44), UDim2.new(1, -156, 0.11, 0), function()
		Remotos.pegar("Pronto"):FireServer()
	end)
	pular.BackgroundTransparency = 0.25
	pular.FontFace = Ui.fontes.numero
	pular.TextColor3 = Ui.cores.branco
	local borda = pular:FindFirstChildOfClass("UIStroke") :: UIStroke
	borda.Color, borda.Thickness, borda.Transparency = Ui.cores.branco, 1, 0.82

	-- o logo aparece grande na primeira tomada e sai quando o vovô começa a falar
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.BackgroundTransparency = 1
	logo.Image = Config.Logo.alto
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.fromScale(0.5, 0.45)
	logo.Size = UDim2.fromScale(0.8, 0.62)
	logo.ScaleType = Enum.ScaleType.Fit
	logo.ImageTransparency = 1
	logo.Parent = gui
	local tamanhoDoLogo = Instance.new("UIScale")
	tamanhoDoLogo.Parent = logo

	local function mostrarLogo(aparece: boolean)
		local avisos = playerGui:FindFirstChild("Avisos") :: ScreenGui?
		if avisos then
			avisos.Enabled = not aparece -- os recados esperam o logo sair
		end
		if aparece then
			tamanhoDoLogo.Scale = 0.7
		end
		TweenService:Create(logo, TweenInfo.new(0.35), { ImageTransparency = if aparece then 0 else 1 }):Play()
		TweenService:Create(tamanhoDoLogo, TweenInfo.new(0.5, if aparece then Enum.EasingStyle.Back else Enum.EasingStyle.Quad), {
			Scale = if aparece then 1 else 1.15,
		}):Play()
	end

	-- escurece e clareia na entrada e na saída
	local veu = Instance.new("ScreenGui")
	veu.Name = "Veu"
	veu.ResetOnSpawn = false
	veu.DisplayOrder = 11
	veu.ScreenInsets = Enum.ScreenInsets.None
	local preto = Instance.new("Frame")
	preto.BackgroundColor3 = Color3.new(0, 0, 0)
	preto.BorderSizePixel = 0
	preto.Size = UDim2.fromScale(1, 1)
	preto.BackgroundTransparency = 1
	preto.Parent = veu

	local function clarear()
		preto.BackgroundTransparency = 0
		TweenService:Create(preto, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	end

	faixas.Parent = playerGui
	gui.Parent = playerGui
	veu.Parent = playerGui

	local ativa = false
	local vez = -1
	-- a câmera é posta a cada quadro: o Roblox a recoloca quando o boneco nasce
	local soltarCamera: RBXScriptConnection? = nil

	local function outrasTelas(ligadas: boolean)
		for _, nome in { "Jogo", "Melhorias" } do
			local tela = playerGui:FindFirstChild(nome) :: ScreenGui?
			if tela then
				tela.Enabled = ligadas
			end
		end
	end

	-- em tela em pé a câmera precisa se afastar para caber todo mundo
	local function enquadrar(palco: Vector3, desvio: Vector3, olha: Vector3): CFrame
		local tela = workspace.CurrentCamera.ViewportSize
		local afastar = math.max(1, 1.3 / (tela.X / math.max(1, tela.Y)))
		local alvo = palco + olha
		return CFrame.lookAt(alvo + (palco + desvio - alvo) * afastar, alvo)
	end

	local function mostrar(estado: Instance, indice: number, palco: Vector3)
		local regras = Config.Abertura
		local dados = regras.falas[indice]
		local tomada = TOMADAS[math.min(indice, #TOMADAS)]
		local duracao = if dados then dados.segundos else regras.antes
		if soltarCamera then
			soltarCamera:Disconnect()
		end
		local comeco = os.clock()
		local function filmar()
			local parte = math.min(1, (os.clock() - comeco) / duracao)
			local suave = TweenService:GetValue(parte, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			local camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = enquadrar(palco, tomada.de:Lerp(tomada.ate, suave), tomada.olha)
		end
		filmar()
		soltarCamera = RunService.PreRender:Connect(filmar)

		legenda.Visible = dados ~= nil
		mostrarLogo(dados == nil and indice == 0)
		if dados then
			local sozinho = (estado:GetAttribute("jogadores") or 1) <= 1
			fala.Text = if sozinho and dados.solo then dados.solo else dados.texto
			fala.MaxVisibleGraphemes = 0
			local letras = utf8.len(fala.Text) or #fala.Text
			TweenService:Create(fala, TweenInfo.new(math.min(duracao * 0.5, letras / 22), Enum.EasingStyle.Linear), {
				MaxVisibleGraphemes = letras,
			}):Play()
		end
	end

	return function(estado: Instance)
		local agora = estado:GetAttribute("fase") == "Abertura"
		if agora ~= ativa then
			ativa = agora
			vez = -1
			gui.Enabled = agora
			faixas.Enabled = agora
			if agora then
				preto.BackgroundTransparency = 0 -- só clareia com a câmera no lugar
			else
				clarear()
			end
			if not agora then
				if soltarCamera then
					soltarCamera:Disconnect()
					soltarCamera = nil
				end
				local atual = workspace.CurrentCamera
				atual.CameraType = Enum.CameraType.Custom
				local personagem = jogador.Character
				local humanoide = personagem and personagem:FindFirstChildOfClass("Humanoid")
				if humanoide then
					atual.CameraSubject = humanoide
				end
				outrasTelas(true)
				mostrarLogo(false)
			end
		end
		if not ativa then
			return
		end

		-- o jogo religa a câmera quando o boneco nasce, e as telas podem chegar depois
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		outrasTelas(false)

		local presentes = #Players:GetPlayers()
		local prontos = estado:GetAttribute("prontos") or 0
		pular.Text = if presentes > 1 and prontos > 0 then `PULAR ({prontos}/{presentes})` else "PULAR"

		local palco = estado:GetAttribute("palco")
		local indice = estado:GetAttribute("fala") or 0
		if palco and indice ~= vez then
			if vez == -1 then
				clarear()
			end
			vez = indice
			mostrar(estado, indice, palco)
		end
	end
end

return Abertura
