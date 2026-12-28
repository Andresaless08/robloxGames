-- Todo texto do jogo passa por aqui: um código, com inglês e português.
-- O servidor manda o código; cada jogador vê no idioma dele. Sem tradução, aparece o inglês.
local Textos = {}

export type Idioma = "en" | "pt"

local LISTA: { [string]: { en: string, pt: string? } } = {
	["game.name"] = { en = "MY FAST FOOD", pt = "MY FAST FOOD" },

	["plaza.hall"] = { en = "BEST IN TOWN", pt = "MELHORES DA CIDADE" },
	["plaza.all_time"] = { en = "ALL-TIME MONEY", pt = "DINHEIRO DA VIDA" },
	["plaza.week"] = { en = "THIS WEEK", pt = "NESTA SEMANA" },
	["plaza.vehicles"] = { en = "VEHICLE SHOP", pt = "LOJA DE VEÍCULOS" },
	["plaza.delivery"] = { en = "DELIVERY CENTER", pt = "CENTRAL DE ENTREGAS" },

	["lot.parking"] = { en = "PARKING", pt = "ESTACIONAMENTO" },
	["lot.number"] = { en = "LOT {n}", pt = "LOTE {n}" },
	["lot.free"] = { en = "FREE LOT", pt = "LOTE LIVRE" },
	["lot.claim"] = { en = "Claim", pt = "Pegar" },
	["lot.owner"] = { en = "{name}'s Restaurant", pt = "Restaurante de {name}" },
	["lot.meat_plant"] = { en = "MEAT PLANT", pt = "FRIGORÍFICO" },
	["lot.owner_only"] = { en = "Only the owner can build here", pt = "Só o dono pode construir aqui" },

	["hud.money"] = { en = "Money", pt = "Dinheiro" },
	["hud.fame"] = { en = "Fame", pt = "Fama" },
	["hud.build"] = { en = "Build", pt = "Construir" },
	["hud.shop"] = { en = "Shop", pt = "Loja" },
	["hud.team"] = { en = "Team", pt = "Equipe" },
	["hud.skills"] = { en = "Skills", pt = "Habilidades" },

	["hud.claim_hint"] = { en = "Walk to a free lot to start your restaurant!", pt = "Vá até um lote livre para abrir seu restaurante!" },
	["build.done"] = { en = "Done", pt = "Pronto" },
	["build.move"] = { en = "Move", pt = "Mover" },
	["build.remove"] = { en = "Remove", pt = "Guardar" },
	["build.rotate"] = { en = "Rotate", pt = "Girar" },
	["build.place"] = { en = "Place", pt = "Colocar" },
	["build.free"] = { en = "Free", pt = "Grátis" },
	["build.owned"] = { en = "Have {n}", pt = "Tem {n}" },
	["build.max"] = { en = "Max", pt = "Máximo" },
	["build.pick"] = { en = "Tap an item to move it", pt = "Toque no item que quer mover" },
	["build.pick_remove"] = { en = "Tap what you want to put away", pt = "Toque no que quer guardar" },
	["build.stored"] = { en = "Saved in your inventory", pt = "Guardado no seu inventário" },
	["build.bad_place"] = { en = "You can't put that here", pt = "Não dá para colocar aí" },
	["build.already"] = { en = "It's already there", pt = "Já está aí" },
	["build.object_in_way"] = { en = "Something is in the way", pt = "Tem um objeto no caminho" },
	["build.wall_in_way"] = { en = "A wall is in the way", pt = "Tem uma parede no caminho" },
	["build.outside"] = { en = "That's outside your lot", pt = "Isso fica fora do seu lote" },
	["build.no_money"] = { en = "You need ${n}", pt = "Você precisa de ${n}" },
	["build.limit"] = { en = "You have the maximum for your fame", pt = "Você já tem o máximo para a sua fama" },
	["build.blocked"] = { en = "Customers can't reach {n} item(s)", pt = "Ninguém consegue chegar a {n} item(ns)" },
	["tab.walls"] = { en = "Walls", pt = "Paredes" },
	["tab.floors"] = { en = "Floors", pt = "Pisos" },
	["tab.tables"] = { en = "Tables", pt = "Mesas" },
	["tab.kitchen"] = { en = "Kitchen", pt = "Cozinha" },
	["tab.farm"] = { en = "Farm", pt = "Fazenda" },
	["item.wall_brick"] = { en = "Brick wall", pt = "Parede de tijolo" },
	["item.window_brick"] = { en = "Brick window", pt = "Janela no tijolo" },
	["item.door_brick"] = { en = "Brick doorway", pt = "Porta no tijolo" },
	["item.wall_cream"] = { en = "Cream wall", pt = "Parede creme" },
	["item.window_cream"] = { en = "Cream window", pt = "Janela no creme" },
	["item.door_cream"] = { en = "Cream doorway", pt = "Porta no creme" },
	["item.floor_checker"] = { en = "Checkered floor", pt = "Piso xadrez" },
	["item.floor_wood"] = { en = "Wood floor", pt = "Piso de madeira" },
	["item.floor_stone"] = { en = "Stone floor", pt = "Piso de pedra" },
	["item.table"] = { en = "Table for 4", pt = "Mesa de 4" },
	["item.counter"] = { en = "Counter", pt = "Balcão" },
	["item.dough"] = { en = "Dough table", pt = "Mesa de massa" },
	["item.oven"] = { en = "Oven", pt = "Forno" },
	["item.rack"] = { en = "Bun rack", pt = "Armário de pães" },
	["item.grinder"] = { en = "Meat grinder", pt = "Moedor" },
	["item.fridge"] = { en = "Fridge", pt = "Geladeira" },
	["item.fryer"] = { en = "Fryer", pt = "Fritadeira" },
	["item.assembly"] = { en = "Burger station", pt = "Mesa de montagem" },
	["item.field_wheat"] = { en = "Wheat field", pt = "Campo de trigo" },
	["item.field_corn"] = { en = "Corn field", pt = "Campo de milho" },
	["item.mill"] = { en = "Mill", pt = "Moinho" },
	["item.pen"] = { en = "Cattle pen", pt = "Curral" },

	["skill.strength"] = { en = "Strength", pt = "Força" },
	["skill.agility"] = { en = "Agility", pt = "Agilidade" },
}

function Textos.idiomaDe(locale: string): Idioma
	return if string.sub(string.lower(locale), 1, 2) == "pt" then "pt" else "en"
end

-- Textos.t("lot.owner", "pt", { name = "Ana" })
function Textos.t(codigo: string, idioma: Idioma, valores: { [string]: any }?): string
	local item = LISTA[codigo]
	if not item then
		warn("Texto sem cadastro: " .. codigo)
		return codigo
	end
	local texto = if idioma == "pt" then item.pt or item.en else item.en
	if valores then
		texto = string.gsub(texto, "{(%w+)}", function(nome)
			local valor = valores[nome]
			return if valor == nil then nil else tostring(valor)
		end)
	end
	return texto
end

return Textos
