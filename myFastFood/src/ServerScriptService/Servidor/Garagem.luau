-- O carro e a bicicleta dos jogadores no mundo: aparecem numa vaga ou ao lado do dono, sentam e soltam quem anda neles,
-- e voltam para a garagem quando caem, viram, passam da barreira ou ficam largados. Um por jogador.
-- Veio do Vila Feliz (Economia.Carros). Quem dirige é o aparelho do dono (Cliente/Dirigir); parado, fica ancorado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Compartilhado = ReplicatedStorage:WaitForChild("Compartilhado")
local Mapa = require(Compartilhado:WaitForChild("Mapa"))
local Regras = require(Compartilhado:WaitForChild("RegrasVeiculos"))

local Garagem = {}

local PERTO = 20 -- studs para entrar
local LARGADO = 60 -- segundos longe do dono, sem ninguém, até voltar sozinho
local LONGE = 70 -- studs do dono
local CHAO = Vector3.new(1, 0, 1)

type Carro = { modelo: Model, dono: Player, id: string, altura: number, banco: VehicleSeat, caronas: { Seat }, subindo: number, sozinho: number? }
local carros: { [Player]: Carro } = {}
local pasta: Folder
local avisar: (Player, string) -> () = function() end

local function corpo(j: Player): (Humanoid?, BasePart?)
	local boneco = j.Character
	local humanoide = boneco and boneco:FindFirstChildOfClass("Humanoid")
	if humanoide and humanoide.Health > 0 then
		return humanoide, (boneco :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return nil
end
local function chassi(c: Carro): BasePart
	return c.modelo.PrimaryPart :: BasePart
end

local function parar(c: Carro)
	local ch = chassi(c)
	ch.AssemblyLinearVelocity, ch.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	ch.Anchored = true
	c.modelo:SetAttribute("Lugar", ch.CFrame) -- onde ele está de verdade: quem senta confere
	c.modelo:SetAttribute("Ligado", false)
end

------------------------------------------------------------------ onde aparece

-- fora da conta de "lugar livre": as pessoas, que não batem em veículo (os clientes só existem nos aparelhos)
local function ignorados(): { Instance }
	local lista = {}
	for _, j in game:GetService("Players"):GetPlayers() do
		table.insert(lista, j.Character)
	end
	return lista
end

-- O chão embaixo de um ponto, ou nil se ali não dá para parar um veículo.
local function chaoEm(x: number, z: number, raio: RaycastParams): RaycastResult?
	local r = workspace:Raycast(Vector3.new(x, 30, z), Vector3.new(0, -40, 0), raio)
	return if r and r.Normal.Y > 0.9 and math.abs(r.Position.Y - 0.3) < 1 then r else nil
end

-- Em pé no chão de `lugar`, cabe sem encostar em nada?
local function cabe(m: Model, lugar: CFrame, raio: RaycastParams, caixa: OverlapParams): CFrame?
	local tamanho, eixo = (m.PrimaryPart :: BasePart).Size, m:GetAttribute("Eixo") :: number
	local altura = 0
	for _, z in { -eixo, 0, eixo } do
		local p = (lugar * CFrame.new(0, 0, z)).Position
		local r = chaoEm(p.X, p.Z, raio)
		if not r then
			return nil
		end
		altura = math.max(altura, r.Position.Y)
	end
	local chao = lugar + Vector3.new(0, altura - lugar.Y, 0)
	local dentro = workspace:GetPartBoundsInBox(chao * CFrame.new(0, m:GetAttribute("Altura") :: number, 0), tamanho + Vector3.new(1.6, 0, 1), caixa)
	return if #dentro == 0 then chao else nil
end

-- Numa vaga do lote onde a pessoa está; na estrada e na praça, no lugar livre mais perto dela.
local function acharLugar(m: Model, id: string, aqui: CFrame): CFrame?
	local raio, caixa = RaycastParams.new(), OverlapParams.new()
	raio.FilterDescendantsInstances = ignorados()
	raio.RespectCanCollide = true
	caixa.FilterDescendantsInstances = raio.FilterDescendantsInstances
	caixa.RespectCanCollide = true
	local n, zona = Regras.zona(aqui.Position)
	if zona ~= "rua" then
		for _, vaga in Regras.vagas(n, id) do
			local lugar = cabe(m, vaga, raio, caixa)
			if lugar then
				return lugar
			end
		end
		aqui = Mapa.lote(n) * CFrame.new(0, 0, -Mapa.LOTE / 2 - Mapa.ESTACIONAMENTO.Z - 12) -- tudo cheio: na estrada, em frente
	end
	-- na estrada, aponta para onde ela vai; na praça, para onde a pessoa olha
	local frente = Mapa.lote(n).LookVector
	if aqui.LookVector:Dot(frente) < 0 then
		frente = -frente
	end
	if (aqui.Position * CHAO).Magnitude < Mapa.PRACA + 15 then
		local olha = aqui.LookVector * CHAO
		frente = if olha.Magnitude > 0.1 then olha.Unit else frente
	end
	for _, r in { if id == "carro" then 10 else 6, 14, 19, 25, 32 } do
		for i = 0, 11 do
			local a = i / 12 * 2 * math.pi
			local p = aqui.Position * CHAO + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local _, onde = Regras.zona(p)
			local lugar = onde ~= "dentro" and cabe(m, CFrame.lookAt(p, p + frente), raio, caixa)
			if lugar then
				return lugar
			end
		end
	end
	return nil
end

------------------------------------------------------------------ mãos no volante, pés no pedal

local function segurar(m: Model, banco: VehicleSeat)
	local ch, direcao = m.PrimaryPart :: BasePart, m:FindFirstChild("Guidao") or m:FindFirstChild("Volante")
	local presos: { IKControl } = {}
	banco:GetPropertyChangedSignal("Occupant"):Connect(function()
		for _, ik in presos do
			ik:Destroy()
		end
		presos = {}
		local humanoide = banco.Occupant
		local boneco = humanoide and humanoide.Parent
		if not boneco then
			return
		end
		local function prender(raiz: string, ponta: string, alvo: Instance?, joelho: Instance?)
			local a, b = boneco:FindFirstChild(raiz), boneco:FindFirstChild(ponta)
			if a and b and alvo then
				local ik = Instance.new("IKControl")
				ik.Type, ik.ChainRoot, ik.EndEffector, ik.Target, ik.Pole = Enum.IKControlType.Position, a, b, alvo, joelho
				ik.SmoothTime = if joelho then 0 else 0.05
				ik.Parent = humanoide
				table.insert(presos, ik)
			end
		end
		for _, lado in { "Left", "Right" } do
			prender(lado .. "UpperArm", lado .. "Hand", direcao and direcao:FindFirstChild("Mao" .. lado))
			prender(lado .. "UpperLeg", lado .. "Foot", ch:FindFirstChild("Pe" .. lado), ch:FindFirstChild("Joelho"))
		end
	end)
end

------------------------------------------------------------------ entrar e sair

-- Quem desceu fica do lado do veículo, não em cima. Se daquele lado há parede ou cerca, desce do outro.
local function descer(c: Carro, humanoide: Humanoid, lado: number)
	local fim = os.clock() + 0.6
	while humanoide.SeatPart and os.clock() < fim do
		task.wait()
	end
	local boneco = humanoide.Parent
	if not boneco or humanoide.SeatPart or humanoide.Health <= 0 or not c.modelo.Parent then
		return
	end
	local _, giro = chassi(c).CFrame:ToEulerAnglesYXZ()
	local base = CFrame.new(chassi(c).Position) * CFrame.Angles(0, giro, 0)
	local raio = RaycastParams.new()
	raio.FilterDescendantsInstances = { boneco, pasta }
	raio.RespectCanCollide = true
	local longe = math.abs(c.modelo:GetAttribute("Sai") or 5.6)
	for _, s in { lado, -lado } do
		if not workspace:Raycast(base.Position, base.RightVector * s * (longe + 1.5), raio) then
			(boneco :: Model):PivotTo(base * CFrame.new(longe * s, 0.6, 0))
			return
		end
	end
end

-- Senta a pessoa com o veículo preso: solto, seria ele que iria até ela.
local function sentar(banco: Seat | VehicleSeat, humanoide: Humanoid): boolean
	banco:Sit(humanoide)
	local fim = os.clock() + 1
	while banco.Occupant ~= humanoide and os.clock() < fim do
		task.wait()
	end
	task.wait(0.2) -- ela se ajeita no banco
	return banco.Occupant == humanoide
end

local function soltar(c: Carro)
	chassi(c).Anchored = false
	pcall(function()
		chassi(c):SetNetworkOwner(c.dono)
	end)
	c.modelo:SetAttribute("Ligado", true)
end

local function entrar(j: Player, c: Carro)
	local humanoide, raiz = corpo(j)
	if carros[j] ~= c or not humanoide or not raiz or humanoide.SeatPart or c.banco.Occupant or c.subindo > 0 then
		return
	end
	if (raiz.Position - chassi(c).Position).Magnitude <= PERTO and sentar(c.banco, humanoide) and carros[j] == c then
		soltar(c)
	end
end

local function carona(j: Player, c: Carro)
	local humanoide, raiz = corpo(j)
	if carros[c.dono] ~= c or not humanoide or not raiz or humanoide.SeatPart or (raiz.Position - chassi(c).Position).Magnitude > PERTO then
		return
	end
	if not chassi(c).Anchored and chassi(c).AssemblyLinearVelocity.Magnitude > 5 then
		avisar(j, "vehicles.wait_stop")
		return
	end
	local banco: Seat? = nil
	for _, b in c.caronas do
		if not b.Occupant and not b:GetAttribute("Guardado") then
			banco = b
			break
		end
	end
	if not banco then
		avisar(j, "vehicles.full")
		return
	end
	banco:SetAttribute("Guardado", true)
	c.subindo += 1
	chassi(c).Anchored = true
	sentar(banco, humanoide)
	banco:SetAttribute("Guardado", nil)
	c.subindo -= 1
	if c.subindo == 0 and c.banco.Occupant and carros[c.dono] == c then
		soltar(c)
	end
end

-- Levanta de qualquer veículo: o dele ou o do amigo.
function Garagem.sair(j: Player)
	local humanoide = corpo(j)
	local banco = humanoide and humanoide.SeatPart
	if banco and banco:IsDescendantOf(pasta) then
		(humanoide :: Humanoid).Sit = false
	end
end

------------------------------------------------------------------ chamar e guardar

local function pintar(m: Model, cor: number)
	for _, d in m:GetDescendants() do
		local parte = d:IsA("BasePart") and Regras.CORES[cor][d:GetAttribute("Cor")]
		if parte then
			d.Color = Color3.fromHex(parte)
		end
	end
end
function Garagem.pintar(j: Player, id: string, cor: number)
	local c = carros[j]
	if c and c.id == id then
		pintar(c.modelo, cor)
	end
end

function Garagem.guardar(j: Player)
	local c = carros[j]
	if not c then
		return
	end
	carros[j] = nil
	j:SetAttribute("Veiculo", nil)
	parar(c)
	for _, banco in { c.banco :: any, table.unpack(c.caronas) } do
		if banco.Occupant then
			banco.Occupant.Sit = false
		end
	end
	task.delay(0.8, function() -- depois que todos desceram ao lado
		c.modelo:Destroy()
	end)
end

-- Devolve o código do texto quando não dá.
function Garagem.chamar(j: Player, id: string, cor: number): string?
	local humanoide, raiz = corpo(j)
	if not humanoide or not raiz then
		return "vehicles.no_space"
	elseif humanoide.SeatPart then
		return "vehicles.stand_up"
	end
	Garagem.guardar(j)
	local m = ReplicatedStorage.Moldes["veiculo_" .. id]:Clone()
	local lugar = acharLugar(m, id, raiz.CFrame)
	if not lugar then
		m:Destroy()
		return "vehicles.no_space"
	end
	local c: Carro = { modelo = m, dono = j, id = id, altura = m:GetAttribute("Altura"), banco = m.Volante_Assento, caronas = {}, subindo = 0 }
	for i = 1, 3 do
		table.insert(c.caronas, m:FindFirstChild("Carona" .. i))
	end
	carros[j] = c
	pintar(m, cor)
	m:SetAttribute("Dono", j.UserId)
	m:PivotTo(lugar * CFrame.new(0, c.altura, 0))
	parar(c)
	segurar(m, c.banco)
	local sentado: Humanoid? = nil
	c.banco:GetPropertyChangedSignal("Occupant"):Connect(function()
		if c.banco.Occupant then
			sentado = c.banco.Occupant
		elseif sentado then
			parar(c)
			task.spawn(descer, c, sentado, -1)
			sentado = nil
		end
	end)
	for _, banco in c.caronas do
		local quem: Humanoid? = nil
		banco:GetPropertyChangedSignal("Occupant"):Connect(function()
			if banco.Occupant then
				quem = banco.Occupant
			elseif quem then
				task.spawn(descer, c, quem, 1)
				quem = nil
			end
		end)
	end
	local ch = chassi(c);
	(ch:FindFirstChild("Drive") :: ProximityPrompt).Triggered:Connect(function(quem)
		if quem == j then
			entrar(j, c)
		end
	end)
	local lugarDoAmigo = ch:FindFirstChild("Ride") :: ProximityPrompt?
	if lugarDoAmigo then
		lugarDoAmigo.Triggered:Connect(function(quem)
			if quem ~= j then
				carona(quem, c)
			end
		end)
	end
	m.Parent = pasta
	j:SetAttribute("Veiculo", id)
	return nil
end

------------------------------------------------------------------ vigia: uma vez por segundo

-- O veículo precisa voltar? Só contas, para o teste.
function Garagem.perdido(p: Vector3, emPe: number): boolean
	local _, zona = Regras.zona(p)
	return p.Y < -6 or p.Y > 40 or emPe < 0.4 or zona == "dentro" or (p * CHAO).Magnitude > Mapa.CERCA_FIM
end

local function vigiar(loteDe: (Player) -> number?)
	for j, c in table.clone(carros) do
		local cf = chassi(c).CFrame
		local vazio = c.banco.Occupant == nil
		for _, b in c.caronas do
			vazio = vazio and b.Occupant == nil
		end
		local n, zona = Regras.zona(cf.Position)
		local _, raiz = corpo(j)
		if Garagem.perdido(cf.Position, cf.UpVector.Y) then
			Garagem.guardar(j)
			avisar(j, "vehicles.back")
		elseif vazio and not (zona == "vagas" and n == loteDe(j)) and (not raiz or (raiz.Position - cf.Position).Magnitude > LONGE) then
			c.sozinho = c.sozinho or os.clock()
			if os.clock() - c.sozinho > LARGADO then
				Garagem.guardar(j)
				avisar(j, "vehicles.back")
			end
		else
			c.sozinho = nil
		end
	end
end

-- `aviso(jogador, código)`; `loteDe(jogador)`: na vaga do próprio lote ele pode ficar parado para sempre.
function Garagem.iniciar(aviso: (Player, string) -> (), loteDe: (Player) -> number?)
	avisar = aviso
	pasta = Instance.new("Folder")
	pasta.Name = "Vehicles"
	pasta.Parent = workspace
	task.spawn(function()
		while true do
			task.wait(1)
			vigiar(loteDe)
		end
	end)
end

return Garagem
