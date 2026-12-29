-- Peças do mapa e moldes de "ranking". Quem chama é montar-mapa.luau (veja lá o que vem em `ctx`).
-- O pódio e os dois quadros já são montados lá; aqui só se marca o que o código procura.
local roblox = require("@lune/roblox")

return function(ctx)
	local hall = ctx.praca:FindFirstChild("Ranking")
	hall.ModelStreamingMode = roblox.Enum.ModelStreamingMode.Persistent -- os quadros nunca somem do aparelho
	local marcados = 0
	for _, topo in hall:GetChildren() do
		if topo.Name == "PodiumTop" then
			for lugar = 1, 3 do
				local corpo = hall:FindFirstChild("Podium" .. lugar)
				if (corpo.CFrame.Position * roblox.Vector3.new(1, 0, 1) - topo.CFrame.Position * roblox.Vector3.new(1, 0, 1)).Magnitude < 0.1 then
					topo:SetAttribute("Lugar", lugar)
					marcados += 1
				end
			end
		end
	end
	assert(marcados == 3, "pódio sem os três lugares")
end
