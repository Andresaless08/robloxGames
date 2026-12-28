-- A setinha em cima de uma estação e o risco no chão do boneco até ela. Usada pelo guia da
-- partida e pela cozinha de treino do lobby.

local Players = game:GetService("Players")

local Seta = {}

local AMARELO = Color3.fromRGB(255, 208, 60)

export type Seta = {
	apontar: (alvo: BasePart?) -> (),
	destruir: () -> (),
}

function Seta.criar(): Seta
	local jogador = Players.LocalPlayer

	local seta = Instance.new("BillboardGui")
	seta.Name = "Seta"
	seta.Size = UDim2.fromOffset(64, 64)
	seta.AlwaysOnTop = true
	seta.ResetOnSpawn = false
	local desenho = Instance.new("TextLabel")
	desenho.Size = UDim2.fromScale(1, 1)
	desenho.BackgroundTransparency = 1
	desenho.Font = Enum.Font.GothamBlack
	desenho.TextScaled = true
	desenho.TextColor3 = AMARELO
	desenho.TextStrokeTransparency = 0
	desenho.TextStrokeColor3 = Color3.fromRGB(90, 40, 0)
	desenho.Text = "▼"
	desenho.Parent = seta
	seta.Enabled = false
	seta.Parent = jogador:WaitForChild("PlayerGui")

	local de = Instance.new("Attachment")
	local ate = Instance.new("Attachment")
	ate.Parent = workspace.Terrain
	local risco = Instance.new("Beam")
	risco.Attachment0 = de
	risco.Attachment1 = ate
	risco.Color = ColorSequence.new(AMARELO)
	risco.Transparency = NumberSequence.new(0.35)
	risco.Width0 = 0.5
	risco.Width1 = 0.5
	risco.FaceCamera = true
	risco.Enabled = false
	risco.Parent = workspace.Terrain

	return {
		-- chamar a cada quadro; sem alvo, some
		apontar = function(alvo: BasePart?)
			local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			seta.Enabled = alvo ~= nil
			risco.Enabled = alvo ~= nil and raiz ~= nil
			if not alvo then
				return
			end
			seta.Adornee = alvo
			local altura = math.max(5.5, alvo.Size.Y / 2 + 3.5)
			seta.StudsOffsetWorldSpace = Vector3.new(0, altura + math.sin(os.clock() * 5) * 0.5, 0)
			if raiz then
				de.Parent = raiz
				de.Position = Vector3.new(0, -2.2, 0)
			end
			ate.WorldPosition = Vector3.new(alvo.Position.X, 0.8, alvo.Position.Z)
		end,
		destruir = function()
			seta:Destroy()
			risco:Destroy()
			de:Destroy()
			ate:Destroy()
		end,
	}
end

return Seta
