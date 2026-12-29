-- Ferramentas para montar o mapa fora do Studio, com o lune (https://lune-org.github.io/docs).
-- Um "lugar" (CFrame) entra em toda função: a mesma peça serve em qualquer lote, girado ou não.
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local UDim2 = roblox.UDim2

local P = {}
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M = Enum.Material

function P.rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local rgb = P.rgb

P.COR = {
	madeira = rgb(176, 126, 78), madeiraEscura = rgb(104, 70, 46), madeiraClara = rgb(202, 156, 104),
	creme = rgb(255, 246, 229), verde = rgb(31, 138, 132), verdeEscuro = rgb(22, 98, 94), laranja = rgb(244, 166, 58),
	latao = rgb(201, 162, 90), pedra = rgb(233, 229, 221), inox = rgb(198, 204, 210), inoxEscuro = rgb(128, 134, 142),
	preto = rgb(48, 44, 42), tijolo = rgb(138, 72, 54), tijoloEscuro = rgb(102, 52, 44), telha = rgb(150, 60, 48),
	pao = rgb(226, 154, 70), palha = rgb(222, 186, 96), vidro = rgb(170, 220, 235), quente = rgb(255, 214, 140),
	asfalto = rgb(64, 64, 70), guia = rgb(176, 170, 158), calcada = rgb(158, 150, 138), pedraEscura = rgb(78, 70, 66),
	branco = rgb(238, 242, 245), vidroAceso = rgb(255, 205, 120), marrom = rgb(58, 42, 32), azul = rgb(46, 92, 138),
}

-- sorteio sempre igual, para o mapa não mudar a cada montagem
function P.sorteio(semente: number)
	local s = semente % 2147483647
	if s == 0 then
		s = 1
	end
	return function(a: number?, b: number?): number
		s = (s * 48271) % 2147483647
		local t = s / 2147483647
		return if a then a + ((b :: number) - a) * t else t
	end
end

function P.pasta(pai, nome)
	local f = Instance.new("Folder")
	f.Name = nome
	f.Parent = pai
	return f
end

function P.modelo(pai, nome)
	local m = Instance.new("Model")
	m.Name = nome
	m.Parent = pai
	return m
end

-- enfeite: ancorado, sem colisão. `solido` liga a colisão.
function P.bloco(pai, tam, lugar, cor, material, nome: string?, solido: boolean?)
	local p = Instance.new("Part")
	p.Name = nome or "Peca"
	p.Anchored = true
	p.CanCollide = solido == true
	p.CanTouch = false
	p.CanQuery = solido == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or M.SmoothPlastic
	p.Color = cor
	p.Size = tam
	p.CFrame = lugar
	p.CastShadow = math.max(tam.X, tam.Y, tam.Z) > 2
	p.Parent = pai
	return p
end

function P.cunha(pai, tam, lugar, cor, material, nome: string?)
	local p = Instance.new("WedgePart")
	p.Name = nome or "Cunha"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Material, p.Color, p.Size, p.CFrame = material, cor, tam, lugar
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = pai
	return p
end

-- cilindro em pé: `lugar` é o centro
function P.empe(pai, diametro, altura, lugar, cor, material, nome: string?, solido: boolean?)
	local p = P.bloco(pai, v3(altura, diametro, diametro), lugar * CFrame.Angles(0, 0, rad(90)), cor, material, nome, solido)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function P.bola(pai, diametro, lugar, cor, material, nome: string?)
	local p = P.bloco(pai, v3(diametro, diametro, diametro), lugar, cor, material, nome)
	p.Shape = Enum.PartType.Ball
	return p
end

-- meia bola lisa, achatada ou alta: `lugar` é o meio da face de baixo (a outra metade fica escondida embaixo)
function P.cupula(pai, diametro, altura, lugar, cor, material, nome: string?)
	local p = P.bloco(pai, v3(diametro, altura * 2, diametro), lugar, cor, material, nome)
	local malha = Instance.new("SpecialMesh")
	malha.MeshType = Enum.MeshType.Sphere
	malha.Parent = p
	return p
end

function P.barra(pai, lugar, a, b, larg, alt, cor, material)
	return P.bloco(pai, v3(larg, alt, (b - a).Magnitude), lugar * CFrame.lookAt((a + b) / 2, b), cor, material)
end

function P.colisor(pai, tam, lugar)
	local p = P.bloco(pai, tam, lugar, P.COR.pedra, M.SmoothPlastic, "Colisao", true)
	p.Transparency = 1
	p.CastShadow = false
	return p
end

function P.luz(pai, alcance, brilho, cor)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = cor or P.COR.quente, alcance, brilho, false
	l.Parent = pai
	return l
end

-- lâmpada que só acende à noite (o cliente cuida, em Ceu.luau)
function P.noturna(peca)
	peca.Material = M.SmoothPlastic
	peca:AddTag("NightLight")
	return peca
end

-- Texto numa face. `codigo` é a chave de Textos.luau; o inglês fica escrito e o cliente traduz.
function P.escrever(peca, face, texto, cor, codigo: string?, fonte)
	local tela = Instance.new("SurfaceGui")
	tela.Face = Enum.NormalId[face]
	tela.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tela.PixelsPerStud = 40
	tela.LightInfluence = 0.3
	local r = Instance.new("TextLabel")
	r.Name = codigo or "Texto"
	r.BackgroundTransparency = 1
	r.Size, r.Position = UDim2.fromScale(0.92, 0.8), UDim2.fromScale(0.04, 0.1)
	r.Font = fonte or Enum.Font.FredokaOne
	r.TextColor3, r.TextScaled, r.Text = cor, true, texto
	if codigo then
		r:SetAttribute("Texto", codigo)
	end
	r.Parent = tela
	tela.Parent = peca
	return r
end

-- Malha publicada no Roblox. `natural` é o tamanho original dela; `escala` aumenta ou diminui.
function P.malha(pai, nome, id, textura: string?, natural, escala, lugar, cor)
	local p = Instance.new("MeshPart")
	p.Name = nome
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.MeshId = "rbxassetid://" .. id
	if textura then
		p.TextureID = "rbxassetid://" .. textura
	end
	p.InitialSize = natural
	p.Size = natural * escala
	p.Material = M.SmoothPlastic
	p.Color = cor or rgb(255, 255, 255)
	p.CFrame = lugar
	p.Parent = pai
	return p
end

------------------------------------------------------------------ mover modelos prontos

local function partes(m)
	local lista = {}
	if m:IsA("BasePart") then
		table.insert(lista, m)
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(lista, d)
		end
	end
	return lista
end
P.partes = partes

function P.caixa(m)
	local a, b = v3(math.huge, math.huge, math.huge), v3(-math.huge, -math.huge, -math.huge)
	for _, p in partes(m) do
		if p.Transparency < 1 then
			local c, s = p.CFrame, p.Size / 2
			local r, u, l = c.RightVector, c.UpVector, c.LookVector
			local e = v3(
				math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
				math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
				math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
			)
			a, b = a:Min(c.Position - e), b:Max(c.Position + e)
		end
	end
	return a, b
end

-- Copia um modelo, põe o pé dele em `lugar` (centro da base) e muda o tamanho.
function P.copiar(molde, pai, lugar, escala: number?, solido: boolean?)
	local m = molde:Clone()
	local k = escala or 1
	local a, b = P.caixa(m)
	local pe = v3((a.X + b.X) / 2, a.Y, (a.Z + b.Z) / 2)
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("Constraint") then
			d:Destroy() -- só a arte; nada de código junto
		end
	end
	for _, p in partes(m) do
		local c = p.CFrame
		p.CFrame = lugar * ((c - c.Position) + (c.Position - pe) * k)
		p.Size *= k
		p.Anchored = true
		p.CanTouch = false
		if not solido then
			p.CanCollide, p.CanQuery = false, false
		end
	end
	m.Parent = pai
	return m
end

-- Leva peças já montadas em volta da origem para outro lugar, com outro tamanho.
function P.levar(m, lugar, escala: number?)
	local k = escala or 1
	for _, p in partes(m) do
		local c = p.CFrame
		p.CFrame = lugar * ((c - c.Position) + c.Position * k)
		p.Size *= k
	end
	return m
end

return P
