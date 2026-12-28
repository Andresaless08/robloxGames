-- Os sons do Último Hambúrguer: os mesmos áudios, volumes e trechos. Quanto mais longe, mais baixo.
local Debris = game:GetService("Debris")

local Sons = {}

local LISTA: { [string]: { id: number, volume: number, perto: number?, longe: number?, trecho: { number }?, repete: boolean? } } = {
	fritadeira = { id = 9114542867, volume = 0.9, perto = 8, longe = 60, trecho = { 1.5, 30 }, repete = true },
	forno = { id = 87293491211854, volume = 2, perto = 8, longe = 60, trecho = { 6, 40 }, repete = true },
	moinho = { id = 9112778678, volume = 0.7, perto = 10, longe = 70, trecho = { 0, 30 }, repete = true },
	trigo = { id = 9114518070, volume = 1, perto = 10, longe = 60 },
	milho = { id = 9114576499, volume = 2.5, perto = 10, longe = 60 },
	vaca = { id = 138223429, volume = 0.4, perto = 12, longe = 90, trecho = { 0.9, 2.9 } },
	comprarVaca = { id = 9125934750, volume = 2, perto = 12, longe = 70, trecho = { 0.4, 2.6 } }, -- sino
	-- sem distância: só o próprio jogador ouve
	campo = { id = 9114092562, volume = 1, trecho = { 0.5, 2.2 } }, -- pá na terra
	cerca = { id = 9114757271, volume = 1, trecho = { 0.8, 2.9 } }, -- martelo
	movel = { id = 9120891869, volume = 1, trecho = { 0.7, 1.7 } }, -- madeira no chão
}

function Sons.criar(onde: Instance, nome: string): Sound
	local d = LISTA[nome]
	local som = Instance.new("Sound")
	som.Name = "Som_" .. nome
	som.SoundId = "rbxassetid://" .. d.id
	som.Volume = d.volume
	if d.perto then
		som.RollOffMode = Enum.RollOffMode.InverseTapered
		som.RollOffMinDistance, som.RollOffMaxDistance = d.perto, d.longe :: number
	end
	if d.trecho then
		som.PlaybackRegionsEnabled = true
		som.PlaybackRegion = NumberRange.new(d.trecho[1], d.trecho[2])
		if d.repete then
			som.Looped = true
			som.LoopRegion = NumberRange.new(d.trecho[1], d.trecho[2])
		end
	end
	som.Parent = onde
	return som
end

-- Toca uma vez e some. `tom` muda um pouco a altura, para não soar sempre igual.
function Sons.tocar(onde: Instance, nome: string)
	local som = Sons.criar(onde, nome)
	som.PlaybackSpeed = 0.94 + math.random() * 0.12
	som:Play()
	Debris:AddItem(som, 6)
end

return Sons
