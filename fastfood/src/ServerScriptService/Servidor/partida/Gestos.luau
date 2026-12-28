-- Os gestos dos bonecos (colher, despejar, limpar...). O servidor só diz qual gesto,
-- virado para onde e por quanto tempo: quem desenha é o aparelho de cada um
-- (Cliente/Gestos). Colher e limpar a mesa demoram: o trabalho só vale no fim.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Estado = require(script.Parent.Estado)

local Gestos = {}

local ocupados: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- O ponto da peça mais perto do boneco: é para lá que ele se vira (o balcão é comprido).
local function pontoMaisPerto(modelo: Model, parte: BasePart): Vector3
	local aqui = parte.CFrame:PointToObjectSpace(modelo:GetPivot().Position)
	local meia = parte.Size / 2
	local x, z = math.clamp(aqui.X, -meia.X, meia.X), math.clamp(aqui.Z, -meia.Z, meia.Z)
	if x == aqui.X and z == aqui.Z then
		return parte.Position -- em cima da peça (campos): vira para o meio
	end
	return parte.CFrame * Vector3.new(x, 0, z)
end

-- `item` é o que está sendo levado, para escolher o que aparece na mão.
function Gestos.mostrar(modelo: Model, nome: string, parte: BasePart, segundos: number, item: string?)
	local vez = (modelo:GetAttribute("GestoVez") or 0) + 1
	local duracao = segundos / (Estado.v.escala or 1)
	modelo:SetAttribute("Gesto", nome)
	modelo:SetAttribute("GestoItem", item or "")
	modelo:SetAttribute("GestoAlvo", pontoMaisPerto(modelo, parte))
	modelo:SetAttribute("GestoSegundos", duracao)
	modelo:SetAttribute("GestoVez", vez) -- por último: é o que o aparelho espera
	task.delay(duracao, function()
		if modelo:GetAttribute("GestoVez") == vez then
			modelo:SetAttribute("Gesto", "")
		end
	end)
end

-- Interrompe o gesto antes do fim.
function Gestos.parar(modelo: Model)
	modelo:SetAttribute("GestoVez", (modelo:GetAttribute("GestoVez") or 0) + 1)
	modelo:SetAttribute("Gesto", "")
end

function Gestos.ocupado(modelo: Model): boolean
	return ocupados[modelo] == true
end

-- Tira o andar e o pulo do boneco. Devolve a função que os devolve como estavam.
local function prender(modelo: Model): () -> ()
	local humanoide = modelo:FindFirstChildOfClass("Humanoid")
	if not humanoide then
		return function() end
	end
	local andar, pulo, altura = humanoide.WalkSpeed, humanoide.JumpPower, humanoide.JumpHeight
	local virar = humanoide.AutoRotate
	humanoide.WalkSpeed, humanoide.JumpPower, humanoide.JumpHeight = 0, 0, 0
	humanoide.AutoRotate = false
	return function()
		humanoide.WalkSpeed, humanoide.JumpPower, humanoide.JumpHeight = andar, pulo, altura
		humanoide.AutoRotate = virar
	end
end

local function ocupar(modelo: Model, parado: boolean?): () -> ()
	ocupados[modelo] = true
	modelo:SetAttribute("Ocupado", true)
	local soltar = if parado then prender(modelo) else nil
	return function()
		ocupados[modelo] = nil
		modelo:SetAttribute("Ocupado", false)
		if soltar then
			soltar()
		end
	end
end

-- Segura o boneco parado enquanto o gesto de uma ação já feita termina.
function Gestos.segurar(modelo: Model, segundos: number, aoFim: (() -> ())?)
	if ocupados[modelo] then
		if aoFim then
			aoFim()
		end
		return
	end
	local liberar = ocupar(modelo, true)
	task.spawn(function()
		local passou = 0
		while modelo.Parent and passou < segundos do
			passou += task.wait() * (Estado.v.escala or 1)
		end
		liberar()
		if aoFim then
			aoFim()
		end
	end)
end

-- Ação demorada: `terminar` só é chamado se o boneco ficar no lugar até o fim.
-- Com `parado`, ele nem consegue sair. `aoFim` roda sempre no fim, deu certo ou não
-- (é onde se devolve o lugar do aparelho).
function Gestos.demorar(
	modelo: Model,
	nome: string,
	parte: BasePart,
	segundos: number,
	terminar: () -> (),
	parado: boolean?,
	aoFim: (() -> ())?
)
	local raiz = modelo:FindFirstChild("HumanoidRootPart") :: BasePart?
	if ocupados[modelo] or not raiz then
		if aoFim then
			aoFim()
		end
		return
	end
	local liberar = ocupar(modelo, parado)
	Gestos.mostrar(modelo, nome, parte, segundos)
	local inicio = raiz.Position

	task.spawn(function()
		local passou, ficou = 0, true
		while ficou and passou < segundos do
			passou += task.wait() * (Estado.v.escala or 1)
			local andou = (raiz.Position - inicio) * Vector3.new(1, 0, 1)
			ficou = modelo.Parent ~= nil and andou.Magnitude <= Config.Colheita.folga
		end
		liberar()
		if ficou then
			terminar()
		else
			modelo:SetAttribute("Gesto", "")
		end
		if aoFim then
			aoFim()
		end
	end)
end

return Gestos
