-- Abre e grava lugares do Roblox. O Vila Feliz só é lido, nunca gravado.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Arquivo = {}

function Arquivo.abrir(caminho: string)
	return roblox.deserializePlace(fs.readFile(caminho))
end

-- `terreno`: texto binário de Terreno.gerar; entra no XML porque o lune não grava essa parte sozinho
function Arquivo.gravar(jogo, caminho: string, terreno: string?)
	assert(caminho:find("myFastFood") or caminho:find("scratchpad"), "só gravo dentro do My Fast Food")
	local xml = roblox.serializePlace(jogo, true)
	if terreno then
		local _, fim = xml:find('<Item class="Terrain"[^>]->%s*<Properties>')
		assert(fim, "o arquivo está sem Terrain")
		local b64 = Arquivo.base64(terreno)
		xml = xml:sub(1, fim) .. '\n<BinaryString name="SmoothGrid"><![CDATA[' .. b64 .. "]]></BinaryString>" .. xml:sub(fim + 1)
	end
	fs.writeFile(caminho, xml)
end

local LETRAS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
function Arquivo.base64(dado: string): string
	local saida = table.create(math.ceil(#dado / 3))
	for i = 1, #dado, 3 do
		local a, b, c = dado:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		local function letra(d)
			local k = math.floor(n / d) % 64 + 1
			return LETRAS:sub(k, k)
		end
		table.insert(saida, letra(262144) .. letra(4096) .. (if b then letra(64) else "=") .. (if c then letra(1) else "="))
	end
	return table.concat(saida)
end

return Arquivo
