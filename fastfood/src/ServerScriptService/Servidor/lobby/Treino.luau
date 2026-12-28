-- Cozinha de brincar do lobby: as mesmas máquinas do jogo, sem passo a passo. Cada jogador
-- faz o que quiser, na ordem que quiser (carne, pão, hambúrguer, refrigerante), com a sua
-- própria bancada: ninguém atrapalha ninguém. Não vale dinheiro nem Fichas.
-- O servidor guarda o que cada um leva e o que está fazendo; o botão de cada máquina muda de
-- texto para cada jogador pelo atributo "T_<máquina>" (Cliente/Treino.luau liga e desliga).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Remotos = require(ReplicatedStorage.Compartilhado.Remotos)
local Servidor = script.Parent.Parent
local Seguranca = require(Servidor.Seguranca)
local Partida = Servidor.partida
local Carregar = require(Partida.Carregar)
local Deposito = require(Partida.Deposito)
local Forno = require(Partida.Forno)
local Fritadeira = require(Partida.Fritadeira)
local Gestos = require(Partida.Gestos)
local Moveis = require(Partida.Moveis)
local Pecas = require(Partida.Pecas)
local Refri = require(Partida.Refri)
local Rotulos = require(Partida.Rotulos)

local Treino = {}

local rgb, v3, CF = Color3.fromRGB, Vector3.new, CFrame.new
local METAL = Enum.Material.Metal

-- nome na placa, até onde o botão alcança, altura da placa, gesto do boneco e qual ação da
-- Config diz quanto ele dura (Config.Gestos e Config.Parado)
local ESTACOES = {
	geladeira = { nome = "GELADEIRA", alcance = 10, subir = 6.5, gesto = "doca", acao = "doca" },
	moedor = { nome = "MOEDOR DE CARNE", alcance = 9, subir = 5, gesto = "moinho", acao = "moedor" },
	fritadeira = { nome = "FRITADEIRA", alcance = 10, subir = 12.5, gesto = "fritadeira", acao = "fritadeira" },
	mesa = { nome = "MESA DE MONTAGEM", alcance = 10, subir = 5, gesto = "montar", acao = "montar" },
	trigo = { nome = "TRIGO", alcance = 10, subir = 5 },
	moinho = { nome = "MOINHO DE TRIGO", alcance = 12, subir = 8, gesto = "moinho", acao = "moinho" },
	massa = { nome = "MESA DE MASSA", alcance = 9, subir = 5, gesto = "moinho", acao = "massa" },
	forno = { nome = "FORNO", alcance = 12, subir = 7.5, gesto = "forno", acao = "forno" },
	balcao = { nome = "BALCÃO", alcance = 11, subir = 5, gesto = "balcao", acao = "balcao" },
	refri = { nome = "REFRIGERANTE", alcance = 9, subir = 7.5, gesto = "moinho", acao = "refri" },
	lixeira = { nome = "LIXEIRA", alcance = 8, subir = 4.5, gesto = "balcao", acao = "balcao" },
}
local ESCURECIDA = rgb(104, 58, 34)
local CLARA = rgb(236, 150, 150)

local FRASES = {
	hamburguer = { "😋 Delícia!", "🤩 Uau, que lanche!", "😂 Hahaha, bom demais!", "🥰 Quero mais!", "😎 Nota dez!" },
	copo = { "🥤 Glub glub!", "😆 Que gelado!", "🤭 Fez cócegas!" },
}

type Processo = { fim: number, avisado: boolean }
type Aluno = {
	mao: string?,
	proc: { [string]: Processo? }, -- moedor, fritadeira, moinho e forno
	massa: boolean, -- farinha na mesa de massa, esperando ser sovada
	mesa: { carne: boolean, pao: boolean, pronto: boolean },
	textos: { [string]: string },
}

local alunos: { [Player]: Aluno } = {}
local estacoes: { [string]: BasePart } = {}
local conexoes: { RBXScriptConnection } = {}
local criados: { Instance } = {}
local cliente: Model? = nil
local ativo = false
local acumulado = 0

-- peças que mudam com o uso (moedor e mesa de massa)
local moedorLuz: BasePart? = nil
local moedorBolas: { BasePart } = {}
local moedorMoida: { BasePart } = {}
local massaBola: BasePart? = nil

------------------------------------------------------------------ O que se leva

-- o copo não tem arte própria nas costas: um copo de papel com listra e tampa
local function desenharCopo(personagem: Model)
	local antiga = personagem:FindFirstChild("Pilha")
	if antiga then
		antiga:Destroy()
	end
	local tronco = (personagem:FindFirstChild("UpperTorso") or personagem:FindFirstChild("Torso")) :: BasePart?
	if not tronco then
		return
	end
	local pilha = Instance.new("Folder")
	pilha.Name = "Pilha"
	local base = tronco.CFrame * CF(0, -0.35, 1.15)
	local pecas = {
		Pecas.empe(pilha, 0.8, 1.2, base, rgb(250, 250, 250)),
		Pecas.empe(pilha, 0.84, 0.35, base * CF(0, 0.1, 0), rgb(200, 52, 52)),
		Pecas.empe(pilha, 0.9, 0.1, base * CF(0, 0.65, 0), rgb(60, 60, 66)),
		Pecas.empe(pilha, 0.12, 0.7, base * CF(0.12, 1.0, 0), rgb(250, 190, 70)),
	}
	for _, peca in pecas do
		peca.Anchored = false
		peca.Massless = true
		local solda = Instance.new("WeldConstraint")
		solda.Part0 = tronco
		solda.Part1 = peca
		solda.Parent = peca
	end
	pilha.Parent = personagem
end

local function desenhar(jogador: Player)
	local personagem = jogador.Character
	local aluno = alunos[jogador]
	if not personagem or not aluno then
		return
	end
	local mao = aluno.mao
	if mao == "copo" then
		desenharCopo(personagem)
		return
	end
	local arte = if mao == "carneFrita" or mao == "carneMoida" then "carne" else mao
	Carregar.empilhar(personagem, arte, if mao then 1 else 0)
	local pilha = personagem:FindFirstChild("Pilha")
	if pilha and (mao == "carneFrita" or mao == "carneMoida") then
		for _, parte in pilha:GetDescendants() do
			if parte:IsA("BasePart") then
				if mao == "carneFrita" then
					parte.Color = parte.Color:Lerp(ESCURECIDA, 0.75)
				else
					parte.Color = parte.Color:Lerp(CLARA, 0.45)
				end
			end
		end
	end
end

local function segurar(jogador: Player, item: string?)
	(alunos[jogador] :: Aluno).mao = item
	desenhar(jogador)
end

------------------------------------------------------------------ Regras de cada máquina

local function faltam(p: Processo): number
	return p.fim - os.clock()
end

local function esperar(aluno: Aluno, maquina: string, segundos: number)
	aluno.proc[maquina] = { fim = os.clock() + segundos, avisado = false }
end

-- Máquina que recebe uma coisa, trabalha um tempo e devolve outra.
local TRANSFORMA = {
	moedor = { entra = "carne", sai = "carneMoida", demora = "moerCarne", faz = "Moer a carne", pega = "Pegar carne moída", ocupado = "Moendo..." },
	fritadeira = { entra = "carneMoida", sai = "carneFrita", demora = "fritar", faz = "Fritar", pega = "Pegar carne frita", ocupado = "Fritando..." },
	moinho = { entra = "trigo", sai = "farinha", demora = "moer", faz = "Moer o trigo", pega = "Pegar farinha", ocupado = "Moendo..." },
}

-- O texto do botão desta máquina para este jogador agora; nil = não dá para usar.
local function botaoDe(aluno: Aluno, maquina: string): string?
	local mao = aluno.mao
	local roda = TRANSFORMA[maquina]
	if roda then
		local p = aluno.proc[maquina]
		if p then
			if faltam(p) > 0 then
				return roda.ocupado
			end
			return if mao == nil then roda.pega else nil
		end
		return if mao == roda.entra then roda.faz else nil
	end

	if maquina == "geladeira" then
		return if mao == nil then "Pegar carne" else nil
	elseif maquina == "trigo" then
		return if mao == nil then "Colher trigo" else nil
	elseif maquina == "forno" then
		local p = aluno.proc.forno
		if not p then
			return nil
		end
		if faltam(p) > 0 then
			return "Assando..."
		end
		return if mao == nil then "Pegar o pão" else nil
	elseif maquina == "massa" then
		if aluno.massa then
			return if aluno.proc.forno then "Forno ocupado" else "Sovar a massa"
		end
		return if mao == "farinha" then "Pôr a farinha" else nil
	elseif maquina == "mesa" then
		local m = aluno.mesa
		if m.pronto then
			return if mao == nil then "Pegar o hambúrguer" else nil
		end
		if m.carne and m.pao then
			return if mao == nil then "Montar o hambúrguer" else nil
		end
		if mao == "carneFrita" and not m.carne then
			return "Deixar a carne"
		end
		if mao == "pao" and not m.pao then
			return "Deixar o pão"
		end
		return nil
	elseif maquina == "balcao" then
		if mao == "hamburguer" then
			return "Entregar o hambúrguer"
		end
		return if mao == "copo" then "Entregar o refri" else nil
	elseif maquina == "refri" then
		return if mao == nil then "Pegar refrigerante" else nil
	elseif maquina == "lixeira" then
		return if mao ~= nil then "Jogar fora" else nil
	end
	return nil
end

local function festejar(frases: { string })
	local cabeca = cliente and cliente:FindFirstChild("Head")
	if not cabeca then
		return
	end
	local placa = Instance.new("BillboardGui")
	placa.Size = UDim2.fromScale(5, 1)
	placa.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.GothamBlack
	texto.TextScaled = true
	texto.TextColor3 = rgb(255, 224, 92)
	texto.TextStrokeTransparency = 0.2
	texto.Text = frases[math.random(#frases)]
	texto.Parent = placa
	placa.Parent = cabeca
	task.delay(2.5, placa.Destroy, placa)
end

-- Faz o que o botão diz. Devolve true se deu certo.
local FAZER: { [string]: (Player, Aluno) -> boolean } = {}

local function transforma(maquina: string)
	local roda = TRANSFORMA[maquina]
	FAZER[maquina] = function(jogador, aluno)
		local p = aluno.proc[maquina]
		if p then
			if faltam(p) > 0 then
				Remotos.avisar(jogador, `Falta {math.ceil(faltam(p))}s...`)
				return false
			end
			aluno.proc[maquina] = nil
			segurar(jogador, roda.sai)
			return true
		end
		segurar(jogador, nil)
		esperar(aluno, maquina, Config.Treino[roda.demora])
		return true
	end
end
for maquina in TRANSFORMA do
	transforma(maquina)
end

FAZER.geladeira = function(jogador)
	segurar(jogador, "carne")
	return true
end

FAZER.forno = function(jogador, aluno)
	local p = aluno.proc.forno :: Processo
	if faltam(p) > 0 then
		Remotos.avisar(jogador, `Falta {math.ceil(faltam(p))}s...`)
		return false
	end
	aluno.proc.forno = nil
	Forno.espiar()
	segurar(jogador, "pao")
	return true
end

FAZER.massa = function(jogador, aluno)
	if not aluno.massa then
		segurar(jogador, nil)
		aluno.massa = true
		return true
	end
	if aluno.proc.forno then
		Remotos.avisar(jogador, "O forno ainda está ocupado. Pegue o pão primeiro.")
		return false
	end
	-- como no jogo: sovou, a massa vai sozinha para o forno
	aluno.massa = false
	esperar(aluno, "forno", Config.Treino.assar)
	Forno.espiar()
	return true
end

FAZER.mesa = function(jogador, aluno)
	local m = aluno.mesa
	if m.pronto then
		m.pronto = false
		segurar(jogador, "hamburguer")
	elseif m.carne and m.pao then
		m.carne, m.pao, m.pronto = false, false, true
	elseif aluno.mao == "carneFrita" then
		m.carne = true
		segurar(jogador, nil)
	else
		m.pao = true
		segurar(jogador, nil)
	end
	return true
end

FAZER.balcao = function(jogador, aluno)
	local frases = FRASES[aluno.mao :: string]
	segurar(jogador, nil)
	festejar(frases)
	Remotos.avisar(jogador, "Entregue! Quando quiser, é só subir no caminhão.")
	return true
end

FAZER.refri = function(jogador)
	segurar(jogador, "copo")
	return true
end

FAZER.lixeira = function(jogador)
	segurar(jogador, nil)
	Remotos.avisar(jogador, "Plof! Foi para o lixo.")
	return true
end

local function usar(jogador: Player, maquina: string)
	local parte = estacoes[maquina]
	local personagem = jogador.Character
	if not ativo or not parte or not personagem or Gestos.ocupado(personagem) then
		return
	end
	if not Seguranca.noRitmo(jogador) or not Seguranca.perto(jogador, parte, ESTACOES[maquina].alcance) then
		return
	end
	local aluno = alunos[jogador]
	if not aluno or botaoDe(aluno, maquina) == nil then
		return
	end

	if maquina == "trigo" then
		Gestos.demorar(personagem, "colher_trigo", parte, Config.Treino.colher, function()
			if alunos[jogador] == aluno and aluno.mao == nil then
				segurar(jogador, "trigo")
			end
		end, true)
		return
	end

	local levava = aluno.mao
	if FAZER[maquina](jogador, aluno) then
		local dados = ESTACOES[maquina]
		if dados.gesto then
			Gestos.mostrar(personagem, dados.gesto, parte, Config.Gestos[dados.acao] or 1, levava or aluno.mao)
			if Config.Parado[dados.acao] then
				Gestos.segurar(personagem, Config.Gestos[dados.acao] or 1)
			end
		end
	end
end

------------------------------------------------------------------ O que as máquinas mostram

-- Junta o que todos estão fazendo para as máquinas se mexerem.
local function mostrar()
	local agora = os.clock()
	local fritando, fritas, faltaFritar = 0, 0, 0
	local moendo, farinhas = false, 0
	local assando, paes, faltaAssar = false, 0, 0
	local carneMoendo, carneMoida = false, false
	local carnesNaMesa, paesNaMesa, massas = 0, 0, 0
	for jogador, aluno in alunos do
		local p = aluno.proc.fritadeira
		if p then
			local falta = faltam(p)
			if falta > 0 then
				fritando += 1
				faltaFritar = math.max(faltaFritar, falta)
			else
				fritas += 1
				if not p.avisado then
					p.avisado = true
					Fritadeira.apitar()
				end
			end
		end
		p = aluno.proc.moinho
		if p then
			if faltam(p) > 0 then
				moendo = true
			else
				farinhas += 1
			end
		end
		p = aluno.proc.forno
		if p then
			local falta = faltam(p)
			if falta > 0 then
				assando = true
				faltaAssar = math.max(faltaAssar, falta)
			else
				paes += 1
				if not p.avisado then
					p.avisado = true
					Forno.apitar()
				end
			end
		end
		p = aluno.proc.moedor
		if p then
			if faltam(p) > 0 then
				carneMoendo = true
			else
				carneMoida = true
			end
		end
		if aluno.mesa.carne then
			carnesNaMesa += 1
		end
		if aluno.mesa.pao then
			paesNaMesa += 1
		end
		if aluno.massa then
			massas += 1
		end

		-- o botão de cada máquina, só para quem está usando
		for maquina in ESTACOES do
			local texto = botaoDe(aluno, maquina) or ""
			if aluno.textos[maquina] ~= texto then
				aluno.textos[maquina] = texto
				jogador:SetAttribute("T_" .. maquina, texto)
			end
		end

		-- o item some se o boneco morrer; redesenha quando voltar
		local personagem = jogador.Character
		if aluno.mao and personagem and not personagem:FindFirstChild("Pilha") then
			desenhar(jogador)
		end
	end
	Fritadeira.mostrar(fritando > 0, math.ceil(faltaFritar), fritando, fritas)
	Deposito.mostrar(if moendo then 3 else 0, farinhas * 3, moendo)
	Forno.mostrar(if assando then "assando" elseif paes > 0 then "pronto" else "parado", math.ceil(faltaAssar), paes > 0)
	Moveis.mostrarSolto(paesNaMesa, carnesNaMesa, 24)

	if moedorLuz then
		moedorLuz.Color = if carneMoendo then rgb(255, 170, 60) elseif carneMoida then rgb(90, 255, 140) else rgb(70, 70, 76)
		moedorLuz.Material = if carneMoendo or carneMoida then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	for _, bola in moedorBolas do
		bola.Transparency = if carneMoendo then 0 else 1
	end
	for _, tira in moedorMoida do
		tira.Transparency = if carneMoida then 0 else 1
	end
	if massaBola then
		massaBola.Transparency = if massas > 0 then 0 else 1
	end
end

------------------------------------------------------------------ Arte que só existe aqui

local function moedor(parte: BasePart, visual: Instance)
	parte.Transparency = 1
	local pasta = Instance.new("Folder")
	pasta.Name = "Moedor"
	pasta.Parent = visual
	local INOX, ESCURO = rgb(198, 204, 210), rgb(48, 44, 42)
	local INOX_ESCURO = rgb(128, 134, 142)
	local chao = parte.CFrame * CF(0, -parte.Size.Y / 2, 0) -- frente: +Z

	Pecas.bloco(pasta, v3(4.6, 0.4, 4.2), chao * CF(0, 0.2, 0), ESCURO)
	Pecas.bloco(pasta, v3(4.4, 1.9, 4), chao * CF(0, 1.35, 0), INOX, METAL)
	Pecas.bloco(pasta, v3(4.7, 0.25, 4.3), chao * CF(0, 2.4, 0), INOX_ESCURO, METAL)
	-- portinha e puxador
	Pecas.bloco(pasta, v3(3, 1.4, 0.08), chao * CF(-0.4, 1.3, 2.03), INOX_ESCURO, METAL)
	Pecas.bloco(pasta, v3(1.2, 0.14, 0.18), chao * CF(-0.4, 1.85, 2.12), INOX, METAL)

	-- funil de boca larga em cima
	local topo = chao * CF(-0.4, 2.55, 0)
	for _, lado in { -1, 1 } do
		Pecas.bloco(pasta, v3(3.4, 2, 0.14), topo * CF(0, 1.0, lado * 1.25) * CFrame.Angles(lado * math.rad(16), 0, 0), INOX, METAL)
		Pecas.bloco(pasta, v3(0.14, 2, 2.9), topo * CF(lado * 1.55, 1.0, 0) * CFrame.Angles(0, 0, -lado * math.rad(16)), INOX, METAL)
	end
	Pecas.bloco(pasta, v3(2.6, 0.1, 2.4), topo * CF(0, 1.4, 0), rgb(40, 24, 24))
	for i, p in { { -0.6, 0 }, { 0.5, 0.5 }, { 0.1, -0.6 }, { -0.2, 0.7 } } do
		local bola = Pecas.bloco(pasta, v3(0.9, 0.7, 0.9), topo * CF(p[1], 1.65 + i * 0.05, p[2]), rgb(214, 96, 104))
		bola.Shape = Enum.PartType.Ball
		bola.Transparency = 1
		table.insert(moedorBolas, bola)
	end

	-- bico na frente e bandeja onde a carne moída cai
	Pecas.bloco(pasta, v3(1.6, 0.9, 1.1), chao * CF(0.9, 1.6, 2.35), INOX, METAL)
	Pecas.bloco(pasta, v3(2.6, 0.12, 1.6), chao * CF(0.9, 0.95, 2.7), INOX, METAL)
	for _, lado in { -1, 1 } do
		Pecas.bloco(pasta, v3(0.1, 0.3, 1.6), chao * CF(0.9 + lado * 1.3, 1.1, 2.7), INOX_ESCURO, METAL)
	end
	for i = 1, 6 do
		local tira = Pecas.bloco(pasta, v3(0.9, 0.18, 0.28), chao * CF(0.2 + (i % 3) * 0.7, 1.08 + (i // 4) * 0.12, 2.35 + (i % 2) * 0.5) * CFrame.Angles(0, i * 0.8, 0), rgb(222, 104, 112))
		tira.Transparency = 1
		table.insert(moedorMoida, tira)
	end

	-- motor atrás e a luz que mostra o que ele está fazendo
	Pecas.empe(pasta, 1.5, 1.6, chao * CF(1.5, 3.3, -1.1), ESCURO, METAL)
	moedorLuz = Pecas.bloco(pasta, v3(0.5, 0.3, 0.1), chao * CF(1.4, 1.95, 2.06), rgb(70, 70, 76))
end

local function mesaDeMassa(parte: BasePart, visual: Instance)
	parte.Transparency = 1
	local pasta = Instance.new("Folder")
	pasta.Name = "MesaDeMassa"
	pasta.Parent = visual
	local MADEIRA, MADEIRA_ESCURA, MADEIRA_CLARA = rgb(176, 126, 78), rgb(112, 78, 50), rgb(202, 156, 104)
	local FARINHA, CREME = rgb(246, 244, 238), rgb(255, 236, 190)
	local largura, altura, fundo = parte.Size.X, parte.Size.Y, parte.Size.Z
	local chao = parte.CFrame * CF(0, -altura / 2, 0)

	for _, x in { -largura / 2 + 0.4, largura / 2 - 0.4 } do
		for _, z in { -fundo / 2 + 0.4, fundo / 2 - 0.4 } do
			Pecas.bloco(pasta, v3(0.5, altura - 0.3, 0.5), chao * CF(x, (altura - 0.3) / 2, z), MADEIRA_ESCURA, Enum.Material.Wood)
		end
	end
	Pecas.bloco(pasta, v3(largura - 0.6, 0.18, fundo - 0.6), chao * CF(0, 0.9, 0), MADEIRA, Enum.Material.WoodPlanks)
	Pecas.bloco(pasta, v3(largura, 0.34, fundo), chao * CF(0, altura - 0.17, 0), MADEIRA_CLARA, Enum.Material.WoodPlanks)
	Pecas.bloco(pasta, v3(largura - 0.8, 0.06, fundo - 0.8), chao * CF(0, altura + 0.03, 0), rgb(236, 232, 224), Enum.Material.Marble)
	local tampo = chao * CF(0, altura, 0)

	-- farinha espalhada, rolo, tigela e a bola de massa (só aparece quando alguém sova)
	for _, p in { { -2.6, -1.2, 1.5 }, { -1.6, 0.8, 1.1 }, { 2.4, 1.0, 1.3 }, { 3.0, -0.8, 0.9 } } do
		Pecas.empe(pasta, p[3], 0.1, tampo * CF(p[1], 0.1, p[2]), FARINHA)
	end
	Pecas.deitado(pasta, 0.5, 3.2, tampo * CF(1.2, 0.3, 1.5) * CFrame.Angles(0, math.rad(12), 0), MADEIRA_CLARA, Enum.Material.Wood)
	Pecas.empe(pasta, 1.7, 0.7, tampo * CF(-3.3, 0.45, 0.9), rgb(120, 170, 200), Enum.Material.Metal)
	Pecas.empe(pasta, 1.4, 0.2, tampo * CF(-3.3, 0.76, 0.9), FARINHA)
	local massa = Pecas.bloco(pasta, v3(2.2, 1.3, 2), tampo * CF(0, 0.7, 0), CREME)
	massa.Shape = Enum.PartType.Ball
	massa.Transparency = 1
	massaBola = massa

	-- saco de farinha em pé ao lado
	for i = 0, 1 do
		local saco = Pecas.bloco(pasta, v3(1.5, 2.1, 1.1), chao * CF(largura / 2 + 1.1, 1.05 + i * 0.1, -0.8 + i * 1.3) * CFrame.Angles(0, i * 0.25, 0), rgb(236, 224, 196), Enum.Material.Fabric)
		Pecas.bloco(pasta, v3(1.2, 0.5, 0.06), saco.CFrame * CF(0, 0.1, -0.58), rgb(186, 74, 60))
	end
end

local function lixeira(parte: BasePart, visual: Instance)
	parte.Transparency = 1
	local pasta = Instance.new("Folder")
	pasta.Name = "Lixeira"
	pasta.Parent = visual
	local chao = parte.CFrame * CF(0, -parte.Size.Y / 2, 0)
	local VERDE, VERDE_ESCURO = rgb(60, 150, 96), rgb(36, 104, 66)
	Pecas.empe(pasta, 2.6, 3, chao * CF(0, 1.5, 0), VERDE, Enum.Material.Metal)
	for _, y in { 0.5, 1.6, 2.7 } do
		Pecas.empe(pasta, 2.72, 0.14, chao * CF(0, y, 0), VERDE_ESCURO, Enum.Material.Metal)
	end
	Pecas.empe(pasta, 2.9, 0.3, chao * CF(0, 3.1, 0), VERDE_ESCURO, Enum.Material.Metal)
	Pecas.empe(pasta, 0.5, 0.3, chao * CF(0, 3.4, 0), VERDE_ESCURO, Enum.Material.Metal)
	local placa = Pecas.bloco(pasta, v3(1.4, 1.4, 0.08), chao * CF(0, 1.7, 1.32), rgb(236, 240, 236))
	Pecas.escrever(placa, Enum.NormalId.Back, "LIXO", VERDE_ESCURO)
end

local function balcao(parte: BasePart, visual: Instance)
	parte.Transparency = 1
	local chao = parte.CFrame * CF(0, -parte.Size.Y / 2, 0)
	local largura, altura, fundo = parte.Size.X, parte.Size.Y, parte.Size.Z
	local madeira, clara = rgb(112, 78, 50), rgb(176, 126, 78)
	Pecas.bloco(visual, v3(largura, altura - 0.3, fundo - 0.3), chao * CF(0, (altura - 0.3) / 2, 0), madeira, Enum.Material.Wood)
	local quantas = math.floor(largura / 4)
	for i = 1, quantas do
		local x = (i - 0.5) * largura / quantas - largura / 2
		Pecas.bloco(visual, v3(largura / quantas - 0.5, altura - 1.1, 0.1), chao * CF(x, altura / 2 - 0.1, fundo / 2 - 0.1), clara, Enum.Material.WoodPlanks)
	end
	Pecas.bloco(visual, v3(largura + 0.5, 0.3, fundo + 0.5), chao * CF(0, altura - 0.15, 0), rgb(233, 229, 221), Enum.Material.Marble)
	-- campainha
	Pecas.empe(visual, 0.7, 0.14, chao * CF(largura / 2 - 1.2, altura + 0.07, 0), rgb(48, 44, 42))
	local sino = Pecas.bloco(visual, v3(0.55, 0.55, 0.55), chao * CF(largura / 2 - 1.2, altura + 0.3, 0), rgb(201, 162, 90), METAL)
	sino.Shape = Enum.PartType.Ball

	-- o freguês espera do lado de fora, de frente para a cozinha
	task.spawn(function()
		local descricao = Instance.new("HumanoidDescription")
		descricao.HeadColor = rgb(234, 184, 146)
		descricao.LeftArmColor, descricao.RightArmColor = descricao.HeadColor, descricao.HeadColor
		descricao.TorsoColor = rgb(228, 87, 61)
		descricao.LeftLegColor = rgb(60, 90, 130)
		descricao.RightLegColor = descricao.LeftLegColor
		local ok, modelo = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(descricao, Enum.HumanoidRigType.R15)
		end)
		if not ok or not modelo then
			return
		end
		if not ativo then
			modelo:Destroy()
			return
		end
		local raiz = modelo:FindFirstChild("HumanoidRootPart") :: BasePart
		raiz.Anchored = true
		modelo.Name = "Fregues"
		for _, item in modelo:GetDescendants() do
			if item:IsA("LuaSourceContainer") then
				item:Destroy()
			elseif item:IsA("Humanoid") then
				item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end
		modelo:PivotTo(CFrame.lookAt(v3(parte.Position.X, 3, parte.Position.Z + 3.2), v3(parte.Position.X, 3, parte.Position.Z)))
		modelo.Parent = workspace
		cliente = modelo
		table.insert(criados, modelo)
	end)
end

------------------------------------------------------------------ Começar e parar

function Treino.iniciar(mapa: Instance)
	for _, parte in CollectionService:GetTagged("EstacaoDeTreino") do
		if parte:IsA("BasePart") and parte:IsDescendantOf(mapa) then
			estacoes[parte:GetAttribute("Estacao")] = parte
		end
	end
	for nome in ESTACOES do
		if not estacoes[nome] then
			table.clear(estacoes) -- mapa de um lobby antigo, sem todas as máquinas
			return
		end
	end
	ativo = true
	table.clear(moedorBolas)
	table.clear(moedorMoida)
	moedorLuz, massaBola = nil, nil

	local visual = Instance.new("Folder")
	visual.Name = "TreinoVisual"
	visual.Parent = workspace
	table.insert(criados, visual)
	Moveis.prepararSolto(visual, estacoes.mesa, estacoes.geladeira)
	Fritadeira.preparar(estacoes.fritadeira, visual)
	Deposito.preparar(estacoes.moinho, visual)
	Forno.preparar(estacoes.forno)
	balcao(estacoes.balcao, visual)
	moedor(estacoes.moedor, visual)
	mesaDeMassa(estacoes.massa, visual)
	lixeira(estacoes.lixeira, visual)
	local corpo = estacoes.refri
	corpo.Transparency = 1
	Refri.montarEm(visual, corpo.CFrame * CF(0, -corpo.Size.Y / 2, 0), "REFRI", rgb(200, 52, 52))

	for nome, parte in estacoes do
		local dados = ESTACOES[nome]
		Rotulos.placa(parte, dados.nome, { largura = 190, altura = 34, subir = dados.subir, distancia = 8 })
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Usar"
		prompt.ObjectText = ""
		prompt.MaxActivationDistance = dados.alcance
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false -- o aparelho de cada um liga quando houver o que fazer
		prompt:SetAttribute("Treino", nome)
		prompt.Parent = parte
		table.insert(criados, prompt)
		prompt.Triggered:Connect(function(jogador)
			usar(jogador, nome)
		end)
	end

	local function entrou(jogador: Player)
		alunos[jogador] = {
			mao = nil,
			proc = {},
			massa = false,
			mesa = { carne = false, pao = false, pronto = false },
			textos = {},
		}
	end
	table.insert(conexoes, Players.PlayerAdded:Connect(entrou))
	for _, jogador in Players:GetPlayers() do
		entrou(jogador)
	end
	table.insert(conexoes, Players.PlayerRemoving:Connect(function(jogador)
		alunos[jogador] = nil
	end))
	table.insert(conexoes, RunService.Heartbeat:Connect(function(dt)
		acumulado += dt
		if acumulado >= 0.2 then
			acumulado = 0
			mostrar()
		end
	end))
end

function Treino.parar()
	ativo = false
	for _, conexao in conexoes do
		conexao:Disconnect()
	end
	table.clear(conexoes)
	for jogador, aluno in alunos do
		aluno.mao = nil
		desenhar(jogador)
		for maquina in ESTACOES do
			jogador:SetAttribute("T_" .. maquina, nil)
		end
	end
	table.clear(alunos)
	for _, coisa in criados do
		coisa:Destroy()
	end
	table.clear(criados)
	table.clear(estacoes)
	table.clear(moedorBolas)
	table.clear(moedorMoida)
	moedorLuz, massaBola = nil, nil
	cliente = nil
end

return Treino
