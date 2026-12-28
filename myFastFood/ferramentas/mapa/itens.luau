-- O que se carrega nas costas, e o boi. Vão para ReplicatedStorage.Itens.
-- As peças são as do Último Hambúrguer (fastfood/ferramentas/montar-modelos.luau).
-- Cada item tem uma peça invisível "Caixa" no centro, com o tamanho total: o jogo empilha por ela.
local roblox = require("@lune/roblox")
local P = require("./pecas")
local Predios = require("./predios")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local v3, cf, rad = Vector3.new, CFrame.new, math.rad
local M, rgb = Enum.Material, P.rgb

local DEITADO = CFrame.Angles(0, 0, rad(-90))

local FAZER = {
	trigo = { v3(2.206, 0.7, 1), 2.2, function(m) -- feixe amarrado, com a mesma malha do campo
		P.malha(m, "Haste", "134789666093123", "138076751508639", v3(1.4, 2.206, 0.884), 1, DEITADO)
		P.bloco(m, v3(0.16, 0.5, 0.5), cf(-0.55, 0, 0), rgb(139, 90, 43), M.Fabric, "Corda").Shape = Enum.PartType.Cylinder
	end },
	milho = { v3(1.235, 0.9, 0.9), 1.25, function(m)
		local e = P.malha(m, "Espiga", "116279265545977", nil, v3(0.887, 1.235, 0.9), 1, DEITADO)
		local s = roblox.Instance.new("SurfaceAppearance")
		s.AlphaMode = Enum.AlphaMode.Overlay
		s.ColorMap, s.RoughnessMap, s.MetalnessMap = "rbxassetid://72900335840057", "rbxassetid://113279990589514", "rbxassetid://99157973834857"
		s.Parent = e
	end },
	farinha = { v3(1.4, 1.6, 1.1), 1.3, function(m) -- saco de pano; o rótulo é o desenho da espiga, sem texto
		local pano, escuro = rgb(226, 205, 160), rgb(206, 184, 140)
		P.empe(m, 1.15, 0.08, cf(0, -0.76, 0), escuro, M.Fabric, "Fundo")
		P.empe(m, 1.1, 1, cf(0, -0.3, 0), pano, M.Fabric, "Corpo")
		P.empe(m, 0.5, 0.35, cf(0, 0.375, 0), pano, M.Fabric, "Gola")
		P.empe(m, 0.55, 0.1, cf(0, 0.2, 0), rgb(120, 90, 50), M.Wood, "Cordao")
		P.bola(m, 0.34, cf(0, 0.62, 0), pano, M.Fabric, "No")
		for _, s in { -1, 1 } do
			P.bloco(m, v3(0.8, 0.5, 0.05), cf(0, -0.3, s * 0.55), rgb(255, 250, 235), nil, "Rotulo")
			P.bloco(m, v3(0.09, 0.4, 0.03), cf(0, -0.3, s * 0.585), rgb(222, 176, 80), nil, "Rotulo")
			for i = -1, 1, 2 do
				P.bloco(m, v3(0.08, 0.26, 0.03), cf(i * 0.12, -0.24, s * 0.585) * CFrame.Angles(0, 0, rad(-35 * i)), rgb(236, 176, 60), nil, "Rotulo")
			end
		end
	end },
	carne = { v3(2.5, 0.4, 1.7), 1.8, function(m) -- bife com borda clara e osso
		local bege, vinho = rgb(196, 172, 138), rgb(122, 32, 16)
		for _, q in { { "Borda", 0.18, 0.28, 0, bege }, { "Bife", 0, 0.34, 0.001, vinho } } do
			P.empe(m, 1.5 + q[2], q[3], cf(0.4, q[4], 0), q[5], nil, q[1])
			P.empe(m, 1 + q[2], q[3], cf(-0.7, q[4], 0.2), q[5], nil, q[1])
			P.empe(m, 1.1 + q[2], q[3], cf(-0.15, q[4], 0.05), q[5], nil, q[1])
		end
		for i = 0, 2 do
			P.bloco(m, v3(0.46, 0.4, 0.265), cf(0.55, 0.002, -0.05) * CFrame.Angles(0, rad(60 * i), 0), bege, nil, "Osso")
		end
	end },
	lanche = { v3(1.45, 1.1, 1.45), 1.45, function(m)
		Predios.hamburguer(m, cf(0, -0.5, 0), 0.22)
	end },
	boi = { v3(2.61, 4.549, 6), 2.61, function(m)
		P.malha(m, "Malha", "120358734712544", "77155392276945", v3(2.61, 4.549, 6), 1, CFrame.identity)
	end },
}

return function(pai)
	for nome, q in FAZER do
		local m = P.modelo(pai, nome)
		local caixa = P.bloco(m, q[1], CFrame.identity, rgb(255, 255, 255), nil, "Caixa")
		caixa.Transparency, caixa.CastShadow = 1, false
		q[3](m)
		m.PrimaryPart = caixa
		m:SetAttribute("Largura", q[2]) -- nas costas
	end
end
