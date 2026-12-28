-- Aparelhos que se melhoram ou se compram na Loja: forno (4, 8 e 12 pães por fornada),
-- moedor (3, 2, 1 e 0,7 s por carne), máquina de refrigerante e o autoatendimento.
-- Só o servidor decide o nível; a Loja lê o preço de cada um nos números publicados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Estado = require(script.Parent.Estado)

local Aparelhos = {}

local niveis: { [string]: number } = { forno = 1, moedor = 1, refrigerante = 0, autoatendimento = 0 }

local function sozinho(): boolean
	return (Estado.v.jogadores or 1) <= 1
end

-- Quanto custa o próximo passo deste aparelho (nil: já está no máximo ou ainda não dá).
function Aparelhos.custo(nome: string): number?
	local c = Config.Aparelhos
	if nome == "forno" or nome == "moedor" then
		return c[nome].custos[niveis[nome]]
	elseif nome == "refrigerante" then
		return if niveis.refrigerante == 0 then (if sozinho() then c.refrigerante.solo else c.refrigerante.equipe) else nil
	elseif nome == "autoatendimento" then
		return if niveis.refrigerante == 1 and niveis.autoatendimento == 0
			then (if sozinho() then c.autoatendimento.solo else c.autoatendimento.equipe)
			else nil
	end
	return nil
end

function Aparelhos.nivel(nome: string): number
	return niveis[nome] or 0
end

function Aparelhos.podeComprar(nome: string): (boolean, string)
	if niveis[nome] == nil then
		return false, ""
	end
	if Aparelhos.custo(nome) then
		return true, ""
	end
	if nome == "autoatendimento" and niveis.refrigerante == 0 then
		return false, "Compre antes a máquina de refrigerante."
	end
	return false, "Já está no máximo."
end

-- Níveis e preços (0 = não há mais o que comprar), para a Loja mostrar.
-- Os preços do refrigerante dependem de quantos jogam, por isso se publicam sempre.
function Aparelhos.publicar()
	Estado.v.nivelForno = niveis.forno
	Estado.v.nivelMoedor = niveis.moedor
	Estado.v.refri = niveis.refrigerante
	Estado.v.autoatend = niveis.autoatendimento
	Estado.v.custoForno = Aparelhos.custo("forno") or 0
	Estado.v.custoMoedor = Aparelhos.custo("moedor") or 0
	Estado.v.custoRefri = Aparelhos.custo("refrigerante") or 0
	Estado.v.custoAuto = Aparelhos.custo("autoatendimento") or 0
end

function Aparelhos.comprar(nome: string)
	niveis[nome] += 1
	Aparelhos.publicar()
end

function Aparelhos.reiniciar()
	niveis.forno, niveis.moedor, niveis.refrigerante, niveis.autoatendimento = 1, 1, 0, 0
	Aparelhos.publicar()
end

function Aparelhos.preparar(_: Instance)
	Aparelhos.reiniciar()
end

return Aparelhos
