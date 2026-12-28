-- Conferências que valem para todo pedido vindo de um jogador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)

local Seguranca = {}

local contagem: { [Player]: { inicio: number, total: number } } = {}

-- No máximo alguns pedidos por segundo por jogador.
function Seguranca.noRitmo(jogador: Player): boolean
	local agora = os.clock()
	local janela = contagem[jogador]
	if not janela or agora - janela.inicio >= 1 then
		contagem[jogador] = { inicio = agora, total = 1 }
		return true
	end
	janela.total += 1
	return janela.total <= Config.Seguranca.pedidosPorSegundo
end

function Seguranca.ouvir(nome: string, funcao: (Player, ...any) -> ())
	Remotos.pegar(nome).OnServerEvent:Connect(function(jogador, ...)
		if Seguranca.noRitmo(jogador) then
			funcao(jogador, ...)
		end
	end)
end

function Seguranca.perto(jogador: Player, parte: BasePart, alcance: number): boolean
	local raiz = jogador.Character and jogador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz then
		return false
	end
	return (raiz.Position - parte.Position).Magnitude <= alcance + Config.Seguranca.folgaDistancia
end

Players.PlayerRemoving:Connect(function(jogador)
	contagem[jogador] = nil
end)

return Seguranca
