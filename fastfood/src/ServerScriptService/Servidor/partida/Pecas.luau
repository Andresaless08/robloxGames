-- Peças de enfeite (sem colisão) para montar móveis e prédios com o jogo rodando.

local Pecas = {}

function Pecas.bloco(pai: Instance, tamanho: Vector3, cf: CFrame, cor: Color3, material: Enum.Material?): Part
	local parte = Instance.new("Part")
	parte.Anchored = true
	parte.CanCollide = false
	parte.CanTouch = false
	parte.CanQuery = false
	parte.TopSurface = Enum.SurfaceType.Smooth
	parte.BottomSurface = Enum.SurfaceType.Smooth
	parte.Material = material or Enum.Material.SmoothPlastic
	parte.Color = cor
	parte.Size = tamanho
	parte.CFrame = cf
	parte.Parent = pai
	return parte
end

-- cilindro com o eixo na direção X de `cf`
function Pecas.deitado(pai: Instance, diametro: number, comprimento: number, cf: CFrame, cor: Color3, material: Enum.Material?): Part
	local parte = Pecas.bloco(pai, Vector3.new(comprimento, diametro, diametro), cf, cor, material)
	parte.Shape = Enum.PartType.Cylinder
	return parte
end

-- cilindro em pé
function Pecas.empe(pai: Instance, diametro: number, altura: number, cf: CFrame, cor: Color3, material: Enum.Material?): Part
	return Pecas.deitado(pai, diametro, altura, cf * CFrame.Angles(0, 0, math.rad(90)), cor, material)
end

function Pecas.escrever(parte: BasePart, face: Enum.NormalId, texto: string, cor: Color3): TextLabel
	local tela = Instance.new("SurfaceGui")
	tela.Face = face
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 40
	local rotulo = Instance.new("TextLabel")
	rotulo.Size = UDim2.fromScale(1, 1)
	rotulo.BackgroundTransparency = 1
	rotulo.Font = Enum.Font.FredokaOne
	rotulo.TextColor3 = cor
	rotulo.TextScaled = true
	rotulo.Text = texto
	rotulo.Parent = tela
	tela.Parent = parte
	return rotulo
end

return Pecas
