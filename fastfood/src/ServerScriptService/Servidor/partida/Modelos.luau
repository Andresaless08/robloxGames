-- Peças de arte guardadas em ServerStorage.Modelos (ficam no lugar do Roblox, não em src/).
-- Sem elas o jogo continua funcionando com os blocos.

local ServerStorage = game:GetService("ServerStorage")

local Modelos = {}

-- Devolve uma cópia com a largura pedida (em studs; sem largura, no tamanho do molde),
-- ou nil se a peça não existir.
function Modelos.criar(nome: string, largura: number?): Model?
	local pasta = ServerStorage:FindFirstChild("Modelos")
	local molde = pasta and pasta:FindFirstChild(nome)
	if not molde or not molde:IsA("Model") or not molde.PrimaryPart then
		return nil
	end
	local copia = molde:Clone()
	if largura then
		copia:ScaleTo(largura / copia.PrimaryPart.Size.X)
	end
	return copia
end

return Modelos
