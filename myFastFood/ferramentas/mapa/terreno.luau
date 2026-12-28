-- Escreve o terreno (Terrain.SmoothGrid) direto no arquivo do jogo.
-- Blocos de 32x32x32 células de 4 studs; cada célula tem material e ocupação, em sequências repetidas.
local Terreno = {}

Terreno.ID = {
	Air = 0, Water = 1, Grass = 2, Slate = 3, Concrete = 4, Brick = 5, Sand = 6, WoodPlanks = 7, Rock = 8,
	Glacier = 9, Snow = 10, Sandstone = 11, Mud = 12, Basalt = 13, Ground = 14, CrackedLava = 15, Asphalt = 16,
	Cobblestone = 17, Ice = 18, LeafyGrass = 19, Salt = 20, Limestone = 21, Pavement = 22,
}

local LADO = 32

-- coluna(x, z) devolve a altura do chão e o nome do material naquele ponto do mundo
function Terreno.gerar(raio: number, fundo: number, alto: number, coluna): string
	local partes = { string.char(1, 5) }
	local blocos = math.ceil(raio / 4 / LADO)
	local by1, by2 = math.floor(fundo / 4 / LADO), math.floor(alto / 4 / LADO)
	local ant = { 0, 0, 0 }
	for bx = -blocos, blocos - 1 do
		for bz = -blocos, blocos - 1 do
			-- uma conta só por coluna
			local alturas, materiais = table.create(1024), table.create(1024)
			for z = 0, LADO - 1 do
				for x = 0, LADO - 1 do
					local h, m = coluna((bx * LADO + x + 0.5) * 4, (bz * LADO + z + 0.5) * 4)
					alturas[z * LADO + x + 1], materiais[z * LADO + x + 1] = h - 2, Terreno.ID[m]
				end
			end
			for by = by1, by2 do
				local saida, n, algum = {}, 0, false
				local mAnt, oAnt, conta = -1, -1, 0
				local function soltar()
					if conta == 0 then
						return
					end
					local marca = mAnt
					local comOcupacao = mAnt ~= 0 and oAnt ~= 255
					if comOcupacao then
						marca += 64
					end
					if conta > 1 then
						marca += 128
					end
					n += 1
					saida[n] = string.char(marca) .. (if comOcupacao then string.char(oAnt) else "") .. (if conta > 1 then string.char(conta - 1) else "")
				end
				for y = 0, LADO - 1 do
					local base = (by * LADO + y) * 4
					for i = 1, LADO * LADO do
						local o = math.clamp((alturas[i] - base) / 4, 0, 1)
						local oc = math.floor(o * 255 + 0.5)
						local m = materiais[i]
						if oc < 2 or base < fundo then
							m, oc = 0, 0
						else
							algum = true
						end
						if m == mAnt and oc == oAnt and conta < 256 then
							conta += 1
						else
							soltar()
							mAnt, oAnt, conta = m, oc, 1
						end
					end
				end
				soltar()
				if algum then
					local d = { bx - ant[1], by - ant[2], bz - ant[3] }
					ant = { bx, by, bz }
					local cab = {}
					for b = 3, 0, -1 do
						for e = 1, 3 do
							local v = d[e] % 4294967296
							table.insert(cab, string.char(math.floor(v / 256 ^ b) % 256))
						end
					end
					table.insert(partes, table.concat(cab))
					table.insert(partes, table.concat(saida))
				end
			end
		end
	end
	return table.concat(partes)
end

return Terreno
