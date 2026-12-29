-- Medidas do mapa em círculo e a posição de cada lote. Servidor e cliente usam as mesmas contas.
-- No lote: x = para o lado, z = para fora da praça. Frente em z = -LOTE/2, fundo em z = LOTE/2.
local Mapa = {}

Mapa.LOTES = 6
Mapa.LOTE = 120 -- lado do lote; todo ele é área de construir
Mapa.FRENTE = 170 -- do centro da praça até a frente do lote
Mapa.PRACA = 50 -- raio da praça
Mapa.RUA = 20 -- largura da estrada
Mapa.MONTANHAS = Mapa.FRENTE + Mapa.LOTE + 58 -- raio onde o chão começa a subir

local METADE = Mapa.LOTE / 2

-- Peças fixas do mapa, em volta de cada lote (centro, no eixo do lote).
Mapa.FRIGORIFICO = Vector3.new(0, 0, METADE + 20)
Mapa.PATIO_DELIVERY = 10 -- quanto o estacionamento é mais largo do lado direito: as vagas do delivery (lugares em RegrasEntregas)

-- Estacionamento: entre a estrada e o lote, fora da área de construir. Veículo não passa dele.
Mapa.ESTACIONAMENTO = Vector3.new(86, 0, 44) -- largura e fundo
Mapa.CALCADA = 6 -- faixa a pé entre as vagas e o lote; a barreira dos veículos fica na borda dela
Mapa.VAGAS = table.freeze({ -- centro de cada vaga de carro, de frente para o lote
	Vector3.new(-10.5, 0, -METADE - 14),
	Vector3.new(10.5, 0, -METADE - 14),
	Vector3.new(-21.5, 0, -METADE - 14),
	Vector3.new(21.5, 0, -METADE - 14),
	Vector3.new(-32.5, 0, -METADE - 14),
})

-- Cercas altas: uma entre cada dois lotes, da praça até a cerca redonda do pé das montanhas.
Mapa.CERCA_INICIO = 80
Mapa.CERCA_FIM = Mapa.MONTANHAS - 3
Mapa.PLACA = Vector3.new(-22, 0, -METADE - 4)

local CENTRO = Mapa.FRENTE + METADE

-- Centro do lote no chão, girado para a frente olhar a praça.
function Mapa.lote(numero: number): CFrame
	assert(numero >= 1 and numero <= Mapa.LOTES, "lote inexistente")
	local angulo = (numero - 1) * 2 * math.pi / Mapa.LOTES
	local fora = Vector3.new(math.cos(angulo), 0, math.sin(angulo))
	return CFrame.fromMatrix(fora * CENTRO, Vector3.yAxis:Cross(fora), Vector3.yAxis, fora)
end

-- Onde um ponto do mundo fica dentro do lote.
function Mapa.noLote(numero: number, posicao: Vector3): Vector3
	return Mapa.lote(numero):PointToObjectSpace(posicao)
end

-- Número do lote que contém a posição, ou nil. `folga` aumenta a borda.
function Mapa.qualLote(posicao: Vector3, folga: number?): number?
	local metade = METADE + (folga or 0)
	for numero = 1, Mapa.LOTES do
		local ponto = Mapa.noLote(numero, posicao)
		if math.abs(ponto.X) <= metade and math.abs(ponto.Z) <= metade then
			return numero
		end
	end
	return nil
end

return table.freeze(Mapa)
