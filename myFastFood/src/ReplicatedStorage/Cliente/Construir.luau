-- Modo de construir: mira, fantasma verde ou vermelho, colocar, mover e guardar.
-- Computador: o fantasma segue o mouse, clique coloca, segurar o botão faz a parede ou o piso em linha, R gira.
-- Celular: toque mira e o botão Colocar confirma; tocar de novo no mesmo lugar também coloca.
-- Quem decide é o servidor; aqui as mesmas regras (Planta) só pintam o fantasma.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Catalogo = require(Compartilhado:WaitForChild("Catalogo"))
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Planta = require(Compartilhado:WaitForChild("Planta"))
local Moldes = ReplicatedStorage:WaitForChild("Moldes")

local jogador = game:GetService("Players").LocalPlayer

local Construir = {}

Construir.ativo = false
Construir.modo = "por" -- "por", "mover" ou "tirar"
Construir.item = nil :: string?
Construir.movendo = nil :: string? -- objeto na mão, no modo mover
Construir.aoMudar = function() end -- a tela se redesenha
Construir.aoErrar = function(_codigo: string, _valores: any) end

local estado: any = nil
local pedir: RemoteFunction = nil
local giro = 0
local mira: Vector2? = nil -- celular: o lugar tocado, em medidas do lote
local ocupado = false
local segurando = false
local reta: string? = nil -- a parede onde o arraste começou: as outras seguem na mesma reta
local fila: { { string } } = {} -- paredes e pisos esperando a vez de ir ao servidor
local naFila: { [string]: boolean } = {}

local VERDE, VERMELHO, AMARELO = Color3.fromRGB(91, 214, 107), Color3.fromRGB(255, 80, 66), Color3.fromRGB(255, 205, 90)

local pasta = Instance.new("Folder")
pasta.Name = "BuildGhost"
pasta.Parent = workspace
local brilho = Instance.new("Highlight")
brilho.FillTransparency, brilho.OutlineTransparency = 0.5, 0
brilho.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
brilho.Enabled = false
brilho.Parent = pasta
local fantasma: Model? = nil
local doFantasma: string? = nil
local corDoFantasma: Color3? = nil

-- a cor vai na própria peça: o Highlight some em celular fraco e quase não aparece no que é transparente
local function pintarFantasma(cor: Color3)
	if cor == corDoFantasma or not fantasma then
		return
	end
	corDoFantasma = cor
	for _, d in fantasma:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = cor
		end
	end
end

function Construir.noToque(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

------------------------------------------------------------------ mira

local function raio(tela: Vector3?): Ray
	local camera = workspace.CurrentCamera
	if tela then
		return camera:ScreenPointToRay(tela.X, tela.Y)
	end
	local m = UserInputService:GetMouseLocation()
	return camera:ViewportPointToRay(m.X, m.Y)
end

-- ponto do chão do lote para onde o raio aponta
local function noChao(r: Ray): Vector2?
	if r.Direction.Y > -0.02 then
		return nil
	end
	local t = (0.35 - r.Origin.Y) / r.Direction.Y
	if t < 0 or t > 500 then
		return nil
	end
	local p = Mapa.lote(estado.lote):PointToObjectSpace(r.Origin + r.Direction * t)
	return Vector2.new(p.X, p.Z)
end

-- peça do lote debaixo do raio
local function pecaEm(r: Ray): Model?
	local raiz = workspace.Restaurants:FindFirstChild("Lot" .. estado.lote)
	if not raiz then
		return nil
	end
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { raiz.Pieces }
	local achado = workspace:Raycast(r.Origin, r.Direction * 500, filtro)
	local m: Instance? = achado and achado.Instance
	while m and not m:GetAttribute("Chave") do
		m = m.Parent
		if m == workspace then
			return nil
		end
	end
	return m :: Model?
end

------------------------------------------------------------------ fantasma

local function idNaMao(): string?
	if Construir.modo == "por" then
		return Construir.item
	elseif Construir.modo == "mover" and Construir.movendo then
		local o = estado.planta.objetos[Construir.movendo]
		return o and o.id
	end
	return nil
end

local function trocarFantasma(id: string?)
	if doFantasma == id then
		return
	end
	doFantasma = id
	if fantasma then
		fantasma:Destroy()
		fantasma = nil
	end
	if not id then
		return
	end
	local m = Moldes[id]:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CastShadow = false, false, false
			d.Material = Enum.Material.Neon
			d:RemoveTag("Blades")
			d:RemoveTag("NightLight")
			if d.Transparency < 1 then
				d.Transparency = 0.45
			end
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("Light") or d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("SurfaceGui") then
			d:Destroy()
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		end
	end
	fantasma, corDoFantasma = m, nil
end

type Alvo = { tipo: string, chave: string?, x: number, z: number, giro: number, problema: string? }

local function alvoDe(id: string, p: Vector2): Alvo?
	local tipo = Catalogo.porId[id].tipo
	local limite = Mapa.LOTE / 2 + 3
	if math.abs(p.X) > limite or math.abs(p.Y) > limite then
		return nil
	end
	if tipo == "parede" then
		local chave = Planta.linhaPerto(p.X, p.Y)
		if segurando and reta then
			local lado, i, j = table.unpack(string.split(reta, ":"))
			local qi, qj = table.unpack(string.split(Planta.quadradoEm(p.X, p.Y), ":"))
			chave = if lado == "h" then `h:{qi}:{j}` else `v:{i}:{qj}`
		end
		local x, z, g = Planta.ondeParede(chave)
		return { tipo = tipo, chave = chave, x = x, z = z, giro = g, problema = Planta.problemaParede(estado.planta, chave, id) }
	elseif tipo == "piso" then
		local chave = Planta.quadradoEm(p.X, p.Y)
		local x, z = Planta.ondePiso(chave)
		return { tipo = tipo, chave = chave, x = x, z = z, giro = 0, problema = Planta.problemaPiso(estado.planta, chave, id) }
	end
	local x, z, g = Planta.encaixar(p.X, p.Y, giro)
	local problema = Planta.problemaObjeto(estado.planta, { id = id, x = x, z = z, giro = g }, Construir.movendo)
	local limite = Catalogo.limite(id, estado.fama)
	if not problema and not Construir.movendo and limite and (estado.estoque[id] or 0) == 0 and Planta.contar(estado.planta, id) >= limite then
		problema = "build.limit"
	end
	return { tipo = tipo, x = x, z = z, giro = g, problema = problema }
end

------------------------------------------------------------------ pedidos

local function enviar(...): boolean
	if ocupado then
		return false
	end
	ocupado = true
	local dados = table.pack(...)
	local foi, certo, codigo, valores = pcall(function()
		return pedir:InvokeServer(table.unpack(dados, 1, dados.n))
	end)
	ocupado = false
	if foi and not certo and codigo then
		Construir.aoErrar(codigo, valores)
	end
	return foi and certo == true
end

-- paredes e pisos vão um por vez, na ordem: segurar o botão não pula quadrado nem com internet lenta
local function pintar(tipo: string, chave: string, id: string)
	if naFila[chave] then
		return
	end
	naFila[chave] = true
	table.insert(fila, { tipo, chave, id })
	if #fila > 1 then
		return
	end
	while fila[1] do
		if enviar(table.unpack(fila[1])) then
			naFila[fila[1][2]] = nil
			table.remove(fila, 1)
		else -- sem dinheiro ou sem lugar: para de insistir
			segurando = false
			table.clear(fila)
			table.clear(naFila)
		end
	end
end

local function colocar(a: Alvo)
	local id = idNaMao()
	if not id then
		return
	end
	if a.problema then
		Construir.aoErrar(a.problema, nil)
	elseif a.chave then
		pintar(a.tipo, a.chave, id)
	elseif Construir.movendo then
		if enviar("mover", Construir.movendo, a.x, a.z, a.giro) then
			Construir.movendo = nil
			mira = nil
			Construir.aoMudar()
		end
	elseif enviar("objeto", id, a.x, a.z, a.giro) then
		mira = nil
		Construir.aoMudar()
	end
end

-- modos mover e guardar: escolhe a peça apontada
local function escolher(m: Model?)
	if not m then
		return
	end
	local tipo, chave = m:GetAttribute("Tipo"), m:GetAttribute("Chave")
	if Construir.modo == "tirar" then
		enviar("tirar", tipo, chave)
	elseif tipo == "objeto" then
		local o = estado.planta.objetos[chave]
		if o then
			Construir.movendo, giro, mira = chave, o.giro, nil
			Construir.aoMudar()
		end
	end
end

------------------------------------------------------------------ o que a tela chama

function Construir.iniciar(remoto: RemoteFunction)
	pedir = remoto
end

function Construir.atualizar(novo: any)
	estado = novo
end

function Construir.ligar(sim: boolean)
	Construir.ativo = sim
	Construir.modo, Construir.item, Construir.movendo = "por", nil, nil
	mira, segurando = nil, false
	-- de longe, e o servidor deixa a câmera ver através das paredes
	task.spawn(function()
		pedir:InvokeServer("camera", sim)
	end)
	local perto, longe = jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance
	if sim then
		jogador.CameraMinZoomDistance = 40
	else
		jogador.CameraMaxZoomDistance = 14
	end
	task.delay(0.3, function()
		jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance = perto, longe
	end)
	Construir.aoMudar()
end

function Construir.pegarItem(id: string)
	Construir.modo, Construir.movendo = "por", nil
	Construir.item = if Construir.item == id then nil else id
	giro = 0
	Construir.aoMudar()
end

function Construir.mudarModo(modo: string)
	Construir.modo = if Construir.modo == modo then "por" else modo
	Construir.item, Construir.movendo, mira = nil, nil, nil
	Construir.aoMudar()
end

function Construir.girar()
	giro = (giro + 90) % 360
end

-- celular: tem lugar mirado esperando o botão Colocar?
function Construir.temMira(): boolean
	return mira ~= nil and idNaMao() ~= nil
end

function Construir.confirmar()
	local id = idNaMao()
	if id and mira then
		local a = alvoDe(id, mira)
		if a then
			colocar(a)
		end
	end
end

------------------------------------------------------------------ mouse, teclado e dedo

UserInputService.InputBegan:Connect(function(entrada, naTela)
	if not Construir.ativo or naTela then
		return
	end
	if entrada.KeyCode == Enum.KeyCode.R then
		Construir.girar()
	elseif entrada.UserInputType == Enum.UserInputType.MouseButton1 then
		local id = idNaMao()
		if id then
			local p = noChao(raio())
			local a = p and alvoDe(id, p)
			if a then
				segurando = a.tipo ~= "objeto"
				reta = if a.tipo == "parede" then a.chave else nil
				colocar(a)
			end
		elseif Construir.modo ~= "por" then
			escolher(pecaEm(raio()))
		end
	end
end)
UserInputService.InputEnded:Connect(function(entrada)
	if entrada.UserInputType == Enum.UserInputType.MouseButton1 then
		segurando, reta = false, nil
	end
end)
UserInputService.TouchTap:Connect(function(toques, naTela)
	if not Construir.ativo or naTela then
		return
	end
	local r = raio(Vector3.new(toques[1].X, toques[1].Y, 0))
	local id = idNaMao()
	if not id then
		if Construir.modo ~= "por" then
			escolher(pecaEm(r))
		end
		return
	end
	local p = noChao(r)
	if not p then
		return
	end
	local novo, velho = alvoDe(id, p), if mira then alvoDe(id, mira) else nil
	mira = p
	if novo and velho and novo.x == velho.x and novo.z == velho.z and novo.giro == velho.giro then
		colocar(novo)
	end
	Construir.aoMudar()
end)

RunService.RenderStepped:Connect(function()
	local id = if Construir.ativo and estado and estado.lote then idNaMao() else nil
	trocarFantasma(id)
	if id and fantasma then
		local p = if Construir.noToque() then mira else noChao(raio())
		local a = p and alvoDe(id, p)
		if a then
			fantasma:PivotTo(Mapa.lote(estado.lote) * CFrame.new(a.x, if a.tipo == "objeto" then 0.3 else 0.05, a.z) * CFrame.Angles(0, math.rad(a.giro), 0))
			fantasma.Parent = pasta
			pintarFantasma(if a.problema then VERMELHO else VERDE)
			brilho.Enabled = false
			if segurando and a.chave and not a.problema then
				task.spawn(pintar, a.tipo, a.chave, id)
			end
			return
		end
		fantasma.Parent = nil
	elseif Construir.ativo and estado and estado.lote and Construir.modo ~= "por" and not Construir.noToque() then
		local m = pecaEm(raio())
		if m and (Construir.modo == "tirar" or m:GetAttribute("Tipo") == "objeto") then
			brilho.Adornee, brilho.Enabled = m, true
			brilho.FillColor = if Construir.modo == "tirar" then VERMELHO else AMARELO
			brilho.OutlineColor = brilho.FillColor
			return
		end
	end
	brilho.Enabled = false
end)

return Construir
