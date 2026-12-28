-- Lista única das mensagens entre o aparelho do jogador e o servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotos = {}

local NOMES = {
	-- jogador → servidor (só pedidos; o servidor confere tudo)
	"Comprar",
	"Pronto",
	"Emprestimo",
	"JogarDeNovo",
	"IrLobby",
	"Equipe",
	"VoltarPartida",
	"Teste",
	"Melhorar",
	"Classe",
	"Funcionario",
	"Promover", -- melhorar um funcionário
	"Reviver", -- continuar depois que a fama acabou
	"Presente", -- pegar o presente da Mimosa
	"GuiaFeito", -- terminou ou pulou o guia do dia 1
	"Ajustes", -- som, qualidade e idioma escolhidos na engrenagem
	-- servidor → jogador
	"Aviso",
	"Relatorio",
	"FimDeJogo",
}

local NOME_DA_PASTA = "Remotos"

function Remotos.criar()
	local pasta = Instance.new("Folder")
	pasta.Name = NOME_DA_PASTA
	for _, nome in NOMES do
		local evento = Instance.new("RemoteEvent")
		evento.Name = nome
		evento.Parent = pasta
	end
	pasta.Parent = ReplicatedStorage
end

function Remotos.pegar(nome: string): RemoteEvent
	return ReplicatedStorage:WaitForChild(NOME_DA_PASTA):WaitForChild(nome) :: RemoteEvent
end

-- Só no servidor. Sem jogador, avisa a equipe toda.
function Remotos.avisar(jogador: Player?, texto: string)
	if jogador then
		Remotos.pegar("Aviso"):FireClient(jogador, texto)
	else
		Remotos.pegar("Aviso"):FireAllClients(texto)
	end
end

return Remotos
