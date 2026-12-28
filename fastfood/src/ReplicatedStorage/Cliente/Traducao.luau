--!nonstrict
-- Traduz na tela, no aparelho do jogador, todo texto que o jogo mostra (telas, placas do mapa,
-- botões de ação), usando `Textos`. O código do jogo continua escrevendo em português.
-- Só age quando o idioma do jogador é inglês; `Traducao.trocar("pt")` desfaz tudo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Textos = require(ReplicatedStorage.Compartilhado.Textos)

local Traducao = {}

local PROPRIEDADES = {
	TextLabel = { "Text" },
	TextButton = { "Text" },
	TextBox = { "PlaceholderText" },
	ProximityPrompt = { "ActionText", "ObjectText" },
}

local original = setmetatable({}, { __mode = "k" }) -- instância -> { propriedade = texto do jogo }
local posto = setmetatable({}, { __mode = "k" }) -- instância -> { propriedade = texto que nós pusemos }
local ligado = setmetatable({}, { __mode = "k" })
local idioma = "pt"

local function aplicar(inst: Instance, prop: string)
	local atual = inst[prop]
	local meu = posto[inst]
	if meu and meu[prop] == atual then
		return -- fomos nós que escrevemos
	end
	if atual == "" then
		return
	end
	original[inst][prop] = atual
	if idioma ~= "en" then
		return
	end
	local en = Textos.emIngles(atual)
	if en and en ~= atual then
		meu[prop] = en
		inst[prop] = en
	end
end

local function ligar(inst: Instance)
	local props = PROPRIEDADES[inst.ClassName]
	if not props or ligado[inst] then
		return
	end
	ligado[inst] = true
	original[inst] = {}
	posto[inst] = {}
	for _, prop in props do
		aplicar(inst, prop)
		inst:GetPropertyChangedSignal(prop):Connect(function()
			aplicar(inst, prop)
		end)
	end
end

local function vigiar(raiz: Instance)
	for _, d in raiz:GetDescendants() do
		ligar(d)
	end
	raiz.DescendantAdded:Connect(ligar)
end

-- troca o idioma na hora: devolve o original ou traduz de novo
function Traducao.trocar(novo: string)
	idioma = novo
	for inst, props in original do
		for prop, texto in props do
			local en = if novo == "en" then Textos.emIngles(texto) else nil
			local alvo = en or texto
			posto[inst][prop] = alvo
			inst[prop] = alvo
		end
	end
end

function Traducao.iniciar()
	local jogador = Players.LocalPlayer
	idioma = Textos.idioma(jogador)
	vigiar(jogador:WaitForChild("PlayerGui"))
	vigiar(workspace)
	jogador:GetAttributeChangedSignal("Idioma"):Connect(function()
		Traducao.trocar(Textos.idioma(jogador))
	end)
end

return Traducao
