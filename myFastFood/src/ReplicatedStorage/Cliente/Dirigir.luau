-- Dirigir o carro e a bicicleta (os do Vila Feliz, com o jeito de lá). O veículo desliza a uma altura fixa do chão, sempre
-- de pé: não capota, sobe meio-fio e só para em parede. Teclado, controle e o direcional do celular chegam pelo VehicleSeat.
-- Quem vira é a roda da frente; o volante leva um tempo, o motor ganha força aos poucos e o peso balança a carroceria.
-- O jeito de cada um está nos atributos do modelo: VelMax, Re, Arranque, Freio, Solta (tirou o pé), Embalo (segundos até a
-- força toda), Volta (graus da roda), Volante (rapidez), Ader (quanto segura na curva), CurvaFreia, Balanco e Arfa (carro),
-- Inclina (duas rodas). Também gira rodas, guidão e pedal de todos os veículos que estão por perto (só desenho).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Dirigir = {}

Dirigir.aoSentar = function(_modelo: Model?, _dirige: boolean) end -- nil = levantou

local JEITO = { VelMax = 50, Re = 14, Arranque = 17, Freio = 42, Solta = 8, Embalo = 0.5, Volta = 36, Volante = 6.5, Ader = 52, CurvaFreia = 0.34, Balanco = 0, Arfa = 0, Inclina = 0, Altura = 3.4, Eixo = 3.95 }
-- animações de quem dirige, do Vila Feliz
local POSE = { carro = "rbxassetid://116209342630088", bicicleta = "rbxassetid://111063500762508" }
local VOLTA = 2 * math.pi

local desenhos: { [Model]: any } = {} -- soldas de cada veículo que se mexem
local meu: any = nil -- o que estou dirigindo
local pasta: Instance

-- mola: vai até o alvo com peso. z = 1 chega sem passar; menor que 1 balança um pouco
local function mola(x: number, vel: number, alvo: number, w: number, z: number, dt: number): (number, number)
	local n = math.max(1, math.ceil(dt * 120))
	for _ = 1, n do
		vel += ((alvo - x) * w * w - 2 * z * w * vel) * dt / n
		x += vel * dt / n
	end
	return x, vel
end

-- Pé no acelerador (t de -1 a 1): devolve a velocidade nova. `d`: cfg, v, a, giro, segura.
function Dirigir.motor(d: any, t: number, dt: number): number
	local cfg = d.cfg
	local rapido, sentido = math.abs(d.v), if d.v >= 0 then 1 else -1
	local quer, pressa
	d.freando = false
	if math.abs(t) < 0.05 then
		quer, pressa = -sentido * (cfg.Solta + rapido * 0.12), 70
	elseif t * d.v >= 0 then
		local limite = if t > 0 then cfg.VelMax else cfg.Re
		-- curva fechada tira velocidade: ninguém passa reto por ficar com o pé no fundo
		local teto = limite * math.abs(t) * (1 - (if t > 0 then cfg.CurvaFreia else 0) * math.abs(d.giro) * math.min(1, rapido / (limite * 0.4)))
		quer = math.sign(t) * math.clamp((teto - rapido) * 4, -16, cfg.Arranque * (1 - 0.72 * math.min(1, rapido / limite) ^ 1.6))
		pressa = cfg.Arranque / cfg.Embalo
		if d.segura > 0 then -- acabou de frear: um instante parado antes da ré
			quer, d.a = 0, 0
		end
	else
		quer, pressa = -sentido * cfg.Freio * math.abs(t), cfg.Freio / 0.16
		d.freando = true
	end
	d.segura = math.max(0, d.segura - dt)
	d.a += math.clamp(quer - d.a, -pressa * dt, pressa * dt)
	local novo = d.v + d.a * dt
	if (d.freando or math.abs(t) < 0.05) and d.v * novo <= 0 then
		d.segura = if d.freando then 0.18 else d.segura
		novo, d.a = 0, 0
	end
	return novo
end

------------------------------------------------------------------ pegar e largar o volante

local jogador: Player
local zoom: { number } = {}

local function largar()
	if not meu then
		return
	end
	for _, x in { meu.motor, meu.rumo, meu.ponto } do
		x:Destroy()
	end
	meu = nil
	jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance = zoom[1], zoom[2]
	workspace.CurrentCamera.FieldOfView = zoom[3]
end

local function pegar(modelo: Model, banco: VehicleSeat)
	largar()
	local ch = modelo.PrimaryPart
	if not ch then
		return
	end
	local cfg = {}
	for nome, padrao in JEITO do
		cfg[nome] = modelo:GetAttribute(nome) or padrao
	end
	local ponto = Instance.new("Attachment")
	ponto.Name, ponto.Parent = "Motor", ch
	local forca = (math.max(ch.AssemblyMass, 50) + 300) * 260 -- sobra para o peso dos amigos
	local motor = Instance.new("LinearVelocity")
	motor.Attachment0, motor.RelativeTo = ponto, Enum.ActuatorRelativeTo.World
	motor.VelocityConstraintMode, motor.ForceLimitMode = Enum.VelocityConstraintMode.Vector, Enum.ForceLimitMode.Magnitude
	motor.MaxForce, motor.VectorVelocity, motor.Enabled = forca, Vector3.zero, false
	local rumo = Instance.new("AlignOrientation")
	rumo.Mode, rumo.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, ponto
	rumo.MaxTorque, rumo.Responsiveness, rumo.Enabled = forca * 30, 40, false
	motor.Parent, rumo.Parent = ch, ch
	local raio = RaycastParams.new()
	raio.RespectCanCollide, raio.CollisionGroup = true, "Vehicles" -- pessoas não contam como chão
	raio.FilterDescendantsInstances = { pasta }
	-- a distância entre a roda da frente e a de trás decide o tamanho da curva
	local frente, tras, rodas = cfg.Eixo, cfg.Eixo, 0
	for _, r in if desenhos[modelo] then desenhos[modelo].rodas else {} do
		rodas += 1
		if r.frente then
			frente = -r.c0.Position.Z
		else
			tras = r.c0.Position.Z
		end
	end
	meu = {
		modelo = modelo, banco = banco, ch = ch, cfg = cfg, motor = motor, rumo = rumo, ponto = ponto, raio = raio,
		v = 0, a = 0, segura = 0, yaw = 0, giro = 0, giroV = 0, vis = 0, lat = 0, rol = 0, rolV = 0, arf = 0, arfV = 0, alt = 0, altV = 0,
		chao = 0, inc = 0, preso = 0, L = frente + tras, tras = tras, duas = rodas == 2,
	}
	zoom = { jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance, workspace.CurrentCamera.FieldOfView }
	jogador.CameraMaxZoomDistance = math.max(40, zoom[2])
	jogador.CameraMinZoomDistance = modelo:GetAttribute("ZoomMin") or 14
end

local function chaoEm(d: any, p: Vector3): number?
	local r = workspace:Raycast(Vector3.new(p.X, d.ch.Position.Y + 1.5, p.Z), Vector3.new(0, -14, 0), d.raio)
	return if r and r.Position.Y <= d.chao + 3.2 then r.Position.Y else nil -- degrau alto é parede
end

local function passo(dt: number)
	local d = meu
	if not d then
		return
	elseif not d.ch.Parent then
		largar()
		return
	elseif d.ch.Anchored then -- ainda sentando, ou um amigo está subindo
		d.v, d.a, d.solto = 0, 0, false
		return
	end
	dt = math.min(dt, 0.05)
	local cfg = d.cfg
	if not d.solto then -- começa exatamente de onde estava parado
		d.solto = true
		local onde = d.modelo:GetAttribute("Lugar") or d.ch.CFrame
		if not d.pronto then
			d.pronto = true
			d.ch.CFrame = onde
		else
			onde = d.ch.CFrame
		end
		_, d.yaw = onde:ToEulerAnglesYXZ()
		d.chao = onde.Position.Y - cfg.Altura
		d.alt, d.altV, d.giro, d.giroV = d.chao, 0, 0, 0
		d.rumo.CFrame = CFrame.Angles(0, d.yaw, 0)
		d.motor.Enabled, d.rumo.Enabled = true, true
	end
	-- na diagonal (W + D) o Roblox manda 0,7 de cada: volta para 1, senão perde força em toda curva
	local t, s = math.clamp(d.banco.ThrottleFloat * 1.42, -1, 1), math.clamp(d.banco.SteerFloat * 1.42, -1, 1)
	s = math.sign(s) * math.abs(s) ^ 1.3 -- no direcional do celular, o começo é mais macio
	local pos = d.ch.Position
	-- encostado numa parede ele não consegue virar: o rumo pedido espera, para não dar um giro brusco ao soltar
	local _, real = d.ch.CFrame:ToEulerAnglesYXZ()
	local erro = (d.yaw - real + math.pi) % VOLTA - math.pi
	if math.abs(erro) > 0.15 then
		d.yaw = real + math.sign(erro) * 0.15
	end
	d.v = Dirigir.motor(d, t, dt)
	d.pedala = math.abs(t) > 0.05 and not d.freando
	-- bateu: o veículo de verdade ficou bem mais lento que o pedido
	local anda = d.ch.AssemblyLinearVelocity:Dot(CFrame.Angles(0, d.yaw, 0).LookVector)
	d.preso = if math.abs(d.v) > 8 and math.abs(anda) < math.abs(d.v) * 0.45 then d.preso + dt else 0
	if d.preso > 0.12 then
		d.v, d.a, d.preso = anda, 0, 0
	end
	-- o volante vira aos poucos e volta sozinho um pouco mais rápido
	d.giro, d.giroV = mola(d.giro, d.giroV, s, cfg.Volante * (if s == 0 or s * d.giro < 0 then 1.35 else 1), 1, dt)
	-- a roda vira até onde o pneu segura: parado vira tudo, correndo vira pouquinho
	local roda = d.giro * math.min(math.rad(cfg.Volta), math.atan(cfg.Ader * d.L / math.max(d.v * d.v, 1)))
	d.vis = math.sign(roda) * math.max(math.abs(roda), math.abs(d.giro) * 0.16)
	local vira = -d.v * math.tan(roda) / d.L
	d.yaw += vira * dt
	local cf = CFrame.Angles(0, d.yaw, 0)
	local frente, direita = cf.LookVector, cf.RightVector
	-- gira em volta das rodas de trás, não do próprio meio
	d.lat += (-vira * d.tras - d.lat) * (1 - math.exp(-14 * dt))
	-- o carro balança para fora da curva e abaixa o nariz ao frear; a bicicleta deita para dentro
	local puxa = math.clamp(-d.v * vira / cfg.Ader, -1, 1)
	if d.duas then
		d.rol, d.rolV = mola(d.rol, d.rolV, -puxa * cfg.Inclina, 6.5, 1, dt)
	else
		d.rol, d.rolV = mola(d.rol, d.rolV, puxa * cfg.Balanco, 7.5, 0.5, dt)
		d.arf, d.arfV = mola(d.arf, d.arfV, math.clamp(d.a * cfg.Arfa, -0.06, 0.06), 8.5, 0.5, dt)
	end
	-- altura e inclinação pelo chão embaixo das rodas
	local hf, ht = chaoEm(d, pos + frente * cfg.Eixo), chaoEm(d, pos - frente * cfg.Eixo)
	d.chao = if hf and ht then (hf + ht) / 2 else hf or ht or d.chao
	local inclina = if hf and ht then math.clamp(math.atan2(hf - ht, cfg.Eixo * 2), -0.5, 0.5) else 0
	d.inc += (inclina - d.inc) * math.min(1, dt * 8)
	d.alt, d.altV = mola(d.alt, d.altV, d.chao, 15, if d.duas then 0.85 else 0.6, dt) -- amortecedor
	local sobe = math.clamp((d.alt + cfg.Altura * math.cos(d.rol) - pos.Y) * 14 + d.altV, -45, 45)
	local lado = d.lat - (if d.duas then math.cos(d.rol) * d.rolV * cfg.Altura else 0) -- deitando, o pneu fica no lugar
	d.motor.VectorVelocity = frente * d.v + direita * lado + Vector3.yAxis * sobe
	d.rumo.CFrame = cf * CFrame.Angles(d.inc + d.arf, 0, d.rol)
end

------------------------------------------------------------------ rodas, guidão e pedal de todos

local function ver(m: Instance)
	if not m:IsA("Model") or m.Parent ~= pasta then
		return
	end
	local c: any = { ang = 0, vis = 0, ped = 0, ritmo = 0, rodas = {}, guidao = {}, eixoDir = m:GetAttribute("EixoDir"), eixoVol = m:GetAttribute("EixoVol") }
	for _, x in m:GetDescendants() do
		if x:IsA("Weld") then
			local q = { w = x, c0 = x.C0, frente = x.C0.Position.Z < 0 }
			if x.Name == "Eixo" then
				table.insert(c.rodas, q)
			elseif x.Name == "Guidao" and x.Part0 == m.PrimaryPart then
				table.insert(c.guidao, q)
			elseif x.Name == "Volante" then
				c.volante = q
			elseif x.Name == "Pedal" then
				c.pedal = q
			end
		end
	end
	desenhos[m] = c
end

local function desenhar(m: Model, c: any, dt: number)
	local ch = m.PrimaryPart
	if not ch then
		return
	end
	local d = if meu and meu.modelo == m then meu else nil
	local v = if ch.Anchored then 0 else ch.AssemblyLinearVelocity:Dot(ch.CFrame.LookVector)
	-- para onde a roda aponta: no meu eu sei; no dos outros, descubro pelo quanto ele está girando
	local alvo = if d then d.vis elseif math.abs(v) > 2 then math.clamp(math.atan(-ch.AssemblyAngularVelocity.Y * JEITO.Eixo * 2 / v), -0.65, 0.65) else 0
	c.vis = if d then alvo else c.vis + (alvo - c.vis) * math.min(1, dt * 8)
	if not d and math.abs(v) < 0.3 and math.abs(c.vis) < 0.004 then
		return
	end
	c.ang = (c.ang - v / (m:GetAttribute("RaioRoda") or 1.35) * dt) % VOLTA
	-- a carroceria balança, a roda não
	local solta = if d and not d.duas then (CFrame.Angles(d.arf, 0, 0) * CFrame.Angles(0, 0, d.rol)):Inverse() else CFrame.identity
	local vira = CFrame.Angles(0, -c.vis, 0)
	local frente = c.eixoDir and c.eixoDir * vira * c.eixoDir:Inverse() -- garfo, para-lama e guidão viram juntos
	for _, g in c.guidao do
		g.w.C0 = if frente then frente * g.c0 else g.c0 * vira
	end
	for _, r in c.rodas do
		local gira = CFrame.Angles(c.ang, 0, 0)
		r.w.C0 = if not r.frente then solta * r.c0 * gira elseif frente then frente * r.c0 * gira else solta * r.c0 * vira * gira
	end
	if c.volante and c.eixoVol then
		local a = if d then d.giro else math.clamp(c.vis * 3, -1, 1)
		c.volante.w.C0 = c.eixoVol * CFrame.Angles(0, 0, -a * 1.1) * c.eixoVol:Inverse() * c.volante.c0
	end
	-- o pedal gira enquanto se pedala; os pés seguem os pontos PeLeft e PeRight
	if c.pedal then
		local vai = if (d and not d.pedala) or v < 0.5 then 0 else math.min(2 + v * 0.27, 9.5)
		c.ritmo += (vai - c.ritmo) * math.min(1, dt * 7)
		c.ped = (c.ped - c.ritmo * dt) % VOLTA
		c.pedal.w.C0 = c.pedal.c0 * CFrame.Angles(c.ped, 0, 0)
		local onde = m:GetAttribute("Pedal") -- altura, frente e tamanho
		for nome, lado in { PeLeft = -1, PeRight = 1 } do
			local pe = ch:FindFirstChild(nome)
			if pe and onde then
				pe.Position = Vector3.new(lado * 0.74, onde.X + math.cos(c.ped) * lado * onde.Z + 0.2, onde.Y + math.sin(c.ped) * lado * onde.Z)
			end
		end
	end
end

------------------------------------------------------------------

local trilha: AnimationTrack? = nil
local function sentou(humanoide: Humanoid)
	local banco = humanoide.SeatPart
	local m = banco and banco:IsDescendantOf(pasta) and banco:FindFirstAncestorOfClass("Model")
	if trilha then
		trilha:Stop(0.15)
		trilha = nil
	end
	largar()
	ProximityPromptService.Enabled = not m -- andando de carro, o E não mexe em mais nada
	if not m then
		Dirigir.aoSentar(nil, false)
		return
	end
	local dirige = (banco :: Instance):IsA("VehicleSeat")
	local animador = humanoide:FindFirstChildOfClass("Animator")
	if dirige then
		pegar(m, banco :: VehicleSeat)
		if animador then
			local a = Instance.new("Animation")
			a.AnimationId = POSE[m:GetAttribute("Tipo")]
			local ok, nova = pcall(animador.LoadAnimation, animador, a)
			if ok then
				nova.Priority, nova.Looped = Enum.AnimationPriority.Action2, true
				nova:Play(0.15)
				trilha = nova
			end
		end
	end
	Dirigir.aoSentar(m, dirige)
end

local function personagem(boneco: Model)
	local humanoide = boneco:WaitForChild("Humanoid") :: Humanoid
	humanoide:GetPropertyChangedSignal("SeatPart"):Connect(function()
		sentou(humanoide)
	end)
	humanoide.Died:Connect(function()
		largar()
		ProximityPromptService.Enabled = true
		Dirigir.aoSentar(nil, false)
	end)
end

function Dirigir.iniciar(quem: Player)
	jogador = quem
	pasta = workspace:WaitForChild("Vehicles")
	pasta.ChildAdded:Connect(function(m)
		task.delay(0.3, ver, m) -- as peças chegam logo depois do modelo
	end)
	pasta.ChildRemoved:Connect(function(m)
		desenhos[m :: Model] = nil
	end)
	for _, m in pasta:GetChildren() do
		ver(m)
	end
	jogador.CharacterAdded:Connect(personagem)
	if jogador.Character then
		task.spawn(personagem, jogador.Character)
	end
	RunService.PreSimulation:Connect(passo)
	RunService.PreRender:Connect(function(dt)
		for m, c in desenhos do
			desenhar(m, c, dt)
		end
		if meu then
			-- correndo, a vista abre um pouquinho
			local camera = workspace.CurrentCamera
			local alvo = zoom[3] + 7 * math.clamp(math.abs(meu.v) / meu.cfg.VelMax, 0, 1) ^ 2
			camera.FieldOfView += (alvo - camera.FieldOfView) * math.min(1, dt * 3)
			if trilha and meu.duas then
				trilha:AdjustSpeed(math.clamp(meu.v / 11, -1, 2.6)) -- pedala no ritmo
			end
		end
	end)
end

return Dirigir
