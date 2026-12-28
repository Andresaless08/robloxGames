-- Sons presos às peças do mapa (quanto mais longe, mais baixo) e avisos que a
-- equipe toda ouve igual. O servidor liga e desliga e o Roblox toca no aparelho de
-- cada um. Os áudios estão em Config.Sons.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)

local Sons = {}

local SOBRA = 6 -- segundos até apagar um som de uma vez só

-- Deixa o som pronto na peça (para os que ligam e desligam). Nada se estiver mudo.
function Sons.criar(parte: Instance, nome: string): Sound?
	local dados = Config.Sons[nome]
	if not dados or dados.id == 0 then
		return nil
	end
	local som = Instance.new("Sound")
	som.Name = "Som_" .. nome
	som.SoundId = `rbxassetid://{dados.id}`
	som.Volume = dados.volume
	som.PlaybackSpeed = dados.velocidade or 1
	if dados.perto then
		som.RollOffMode = Enum.RollOffMode.InverseTapered
		som.RollOffMinDistance = dados.perto
		som.RollOffMaxDistance = dados.longe
	end
	if dados.trecho then
		som.PlaybackRegionsEnabled = true
		som.PlaybackRegion = NumberRange.new(dados.trecho[1], dados.trecho[2])
	end
	if dados.repete then
		som.Looped = true
		som.PlaybackRegionsEnabled = true
		som.LoopRegion = NumberRange.new(dados.repete[1], dados.repete[2])
	end
	som.Parent = parte
	return som
end

-- Pode ser chamado todo quadro: só mexe quando muda.
function Sons.ligar(som: Sound?, ligado: boolean)
	if not som or som.Playing == ligado then
		return
	end
	if ligado then
		som:Play()
	else
		som:Stop()
	end
end

-- Toca uma vez e some. `tom` muda um pouco a altura, para não soar sempre igual.
function Sons.tocar(parte: Instance, nome: string, tom: number?)
	local som = Sons.criar(parte, nome)
	if not som then
		return
	end
	som.PlaybackSpeed *= tom or 1
	som:Play()
	Debris:AddItem(som, SOBRA)
end

-- Para a equipe toda, sem depender da distância (o nome não tem `perto` em Config).
function Sons.avisar(nome: string)
	Sons.tocar(workspace, nome)
end

return Sons
