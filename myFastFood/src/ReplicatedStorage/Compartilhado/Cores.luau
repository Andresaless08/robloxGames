-- As cores que o dono do lote escolhe para os móveis. A paleta é a do Vila Feliz.
-- O número da cor (a posição na lista) vai para o salvamento: só acrescente no fim, nunca mude de lugar.
-- No molde, a peça que muda de cor tem o atributo "Pinta" ("cor" ou "detalhe") e "Tom" (mais escura ou
-- mais clara que a cor escolhida). Quem marca as peças é ferramentas/mapa/moldes.luau.
local Cores = {}

export type Parte = "cor" | "detalhe"

Cores.PARTES = { "cor", "detalhe" } :: { Parte }
Cores.PALETA = {
	{ 248, 248, 246 }, -- branco
	{ 250, 236, 205 }, -- creme
	{ 252, 208, 222 }, -- rosa claro
	{ 240, 140, 176 }, -- rosa
	{ 240, 112, 96 }, -- coral
	{ 208, 62, 62 }, -- vermelho
	{ 252, 222, 96 }, -- amarelo
	{ 170, 230, 200 }, -- verde menta
	{ 96, 184, 108 }, -- verde
	{ 160, 208, 244 }, -- azul claro
	{ 72, 134, 214 }, -- azul
	{ 44, 62, 120 }, -- azul-marinho
	{ 200, 176, 236 }, -- lilás
	{ 136, 92, 190 }, -- roxo
	{ 216, 178, 128 }, -- madeira clara
	{ 122, 84, 52 }, -- madeira escura
	{ 156, 160, 170 }, -- cinza
	{ 52, 54, 62 }, -- preto suave
}

-- O número, se for mesmo uma cor da paleta; nil é a cor original do móvel.
function Cores.valida(n: any): number?
	return if type(n) == "number" and Cores.PALETA[n] then n else nil
end

function Cores.rgb(n: number, tom: number?): Color3
	local c, k = Cores.PALETA[n], tom or 1
	return Color3.fromRGB(math.min(255, c[1] * k), math.min(255, c[2] * k), math.min(255, c[3] * k))
end

-- Um molde aceita esta parte da pintura?
function Cores.aceita(molde: Instance, parte: string): boolean
	return molde:GetAttribute("Pinta_" .. parte) == true
end

-- Pinta um modelo. Parte sem escolha volta à cor original, que fica anotada na peça ao pintar.
function Cores.pintar(modelo: Instance, escolha: { cor: number?, detalhe: number? })
	for _, d in modelo:GetDescendants() do
		local parte = d:GetAttribute("Pinta")
		local n = parte and (escolha :: any)[parte]
		if n and d:IsA("BasePart") then
			if not d:GetAttribute("Original") then
				d:SetAttribute("Original", d.Color)
			end
			d.Color = Cores.rgb(n, d:GetAttribute("Tom") :: number?)
		elseif parte and d:GetAttribute("Original") then
			(d :: any).Color = d:GetAttribute("Original")
		end
	end
end

return Cores
