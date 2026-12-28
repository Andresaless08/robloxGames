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
	["salon.no_station"] = { en = "Place your Burger station to open", pt = "Coloque a mesa de montagem para abrir" },
	["salon.no_table"] = { en = "Place a table so customers can sit", pt = "Coloque uma mesa para os clientes sentarem" },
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

	["job.colher_trigo"] = { en = "Harvest wheat", pt = "Colher trigo" },
	["job.colher_milho"] = { en = "Harvest corn", pt = "Colher milho" },
	["job.guardar_trigo"] = { en = "Put wheat in", pt = "Pôr o trigo" },
	["job.pegar_farinha"] = { en = "Take flour", pt = "Pegar farinha" },
	["job.por_farinha"] = { en = "Put flour", pt = "Pôr farinha" },
	["job.sovar"] = { en = "Knead dough", pt = "Sovar a massa" },
	["job.tirar_pao"] = { en = "Take buns out", pt = "Tirar pão" },
	["job.por_milho"] = { en = "Feed corn", pt = "Pôr milho" },
	["job.comprar_bezerro"] = { en = "Buy calf (${n})", pt = "Comprar bezerro (${n})" },
	["job.bezerro_gratis"] = { en = "Free calf", pt = "Bezerro grátis" },
	["job.pegar_carne"] = { en = "Take beef", pt = "Pegar carne" },
	["job.moer"] = { en = "Grind beef", pt = "Moer a carne" },
	["job.fritar"] = { en = "Fry patties", pt = "Fritar" },
	["job.montar"] = { en = "Make a burger", pt = "Montar hambúrguer" },
	["job.pegar_lanche"] = { en = "Take burgers", pt = "Pegar hambúrgueres" },
	["job.devolver_lanche"] = { en = "Put back", pt = "Devolver" },
	["job.servir"] = { en = "Serve", pt = "Servir" },
	["job.limpar"] = { en = "Clean table", pt = "Limpar a mesa" },
	["job.moved"] = { en = "Stay close until it's done", pt = "Fique perto até terminar" },
	["item.dock"] = { en = "Meat plant", pt = "Frigorífico" },
	["kitchen.missing"] = { en = "Place your {item}", pt = "Coloque no lote: {item}" },
	["guide.wheat"] = { en = "Buns are over! Harvest wheat", pt = "Acabou o pão! Colha trigo" },
	["guide.mill"] = { en = "Take the wheat to the mill", pt = "Leve o trigo ao moinho" },
	["guide.flour"] = { en = "Get the flour at the mill", pt = "Pegue a farinha no moinho" },
	["guide.dough"] = { en = "Put the flour on the dough table", pt = "Ponha a farinha na mesa de massa" },
	["guide.knead"] = { en = "Knead the dough", pt = "Sove a massa" },
	["guide.oven"] = { en = "Buns are ready! Take them out", pt = "O pão assou! Tire do forno" },
	["guide.corn"] = { en = "Your cattle is hungry! Harvest corn", pt = "O gado está com fome! Colha milho" },
	["guide.feed"] = { en = "Take the corn to the cattle pen", pt = "Leve o milho ao curral" },
	["guide.calf"] = { en = "Get a calf at the cattle pen", pt = "Compre um bezerro no curral" },
	["guide.beef"] = { en = "Beef is ready at the meat plant", pt = "A carne está pronta no frigorífico" },
	["guide.grinder"] = { en = "Take the beef to the grinder", pt = "Leve a carne ao moedor" },
	["guide.fry"] = { en = "Fry the patties", pt = "Frite a carne" },
	["guide.assemble"] = { en = "Make a burger!", pt = "Monte um hambúrguer!" },
	["guide.serve"] = { en = "Serve the customers", pt = "Sirva os clientes" },

	["guide.take"] = { en = "Take burgers to serve", pt = "Pegue hambúrgueres para servir" },
	["guide.clean"] = { en = "Clean the dirty table", pt = "Limpe a mesa suja" },
	["job.level"] = { en = "{item} · Lv {n}", pt = "{item} · Nv {n}" },

	["tab.extras"] = { en = "Extras", pt = "Extras" },
	["item.trash_can"] = { en = "Trash can", pt = "Lixeira" },
	["item.sidewalk_sign"] = { en = "Sidewalk sign", pt = "Placa na calçada" },
	["item.cash_register"] = { en = "Cash register", pt = "Caixa registradora" },
	["build.need_fame"] = { en = "Unlocks at fame {n}", pt = "Libera na fama {n}" },
	["build.fame"] = { en = "Fame {n}", pt = "Fama {n}" },
	["build.bonus"] = { en = "+{n}% money", pt = "+{n}% dinheiro" },

	["save.loading"] = { en = "Loading your restaurant...", pt = "Carregando seu restaurante..." },
	["save.other_server"] = { en = "Your restaurant was opened on another server. Please join again.", pt = "Seu restaurante foi aberto em outro servidor. Entre de novo." },

	["hud.upgrades"] = { en = "Upgrades", pt = "Melhorias" },
	["news.fame"] = { en = "Fame {n}!", pt = "Fama {n}!" },
	["news.tables"] = { en = "Fame {n}! You can have {m} tables now", pt = "Fama {n}! Agora você pode ter {m} mesas" },
	["news.item"] = { en = "Fame {n}! New in Extras: {item}", pt = "Fama {n}! Novo em Extras: {item}" },
	["news.strength"] = { en = "Strength level {n}!", pt = "Força nível {n}!" },
	["news.agility"] = { en = "Agility level {n}!", pt = "Agilidade nível {n}!" },
	["up.level"] = { en = "Level {n}", pt = "Nível {n}" },
	["up.max"] = { en = "MAX", pt = "MÁXIMO" },
	["up.oven"] = { en = "Buns per batch", pt = "Pães por fornada" },
	["up.fryer"] = { en = "Patties per batch", pt = "Carnes por fritura" },
	["up.grinder"] = { en = "Seconds per patty", pt = "Segundos por carne" },
	["up.field_wheat"] = { en = "Wheat per field", pt = "Trigos por campo" },
	["up.field_corn"] = { en = "Corn per field", pt = "Milhos por campo" },
	["up.pen"] = { en = "Cattle per pen", pt = "Bois por curral" },
	["up.dock"] = { en = "Beef per ox", pt = "Carnes por boi" },
	["team.salon"] = { en = "Waiter", pt = "Garçom" },
	["team.kitchen"] = { en = "Cook", pt = "Cozinheiro" },
	["team.field"] = { en = "Farmer", pt = "Agricultor" },
	["team.cattle"] = { en = "Cowhand", pt = "Vaqueiro" },
	["team.does_salon"] = { en = "Serves and cleans tables", pt = "Serve e limpa as mesas" },
	["team.does_kitchen"] = { en = "Bakes, fries, assembles", pt = "Assa, frita e monta" },
	["team.does_field"] = { en = "Harvests and makes flour", pt = "Colhe e faz farinha" },
	["team.does_cattle"] = { en = "Cattle and beef", pt = "Cuida do gado e da carne" },
	["team.stats"] = { en = "Speed +{v}%  ·  Carries {c}", pt = "Velocidade +{v}%  ·  Carrega {c}" },
	["team.stats_cook"] = { en = "Speed +{v}%", pt = "Velocidade +{v}%" },
	["team.hire"] = { en = "Hire", pt = "Contratar" },
	["team.calves"] = { en = "Buys calves", pt = "Compra bezerros" },
	["team.on"] = { en = "ON", pt = "SIM" },
	["team.off"] = { en = "OFF", pt = "NÃO" },
	["skill.carry"] = { en = "You carry {n} items", pt = "Você carrega {n} itens" },
	["skill.walk"] = { en = "You walk {n}% faster", pt = "Você anda {n}% mais rápido" },
	["skill.how_strength"] = { en = "Grows when you deliver items", pt = "Cresce quando você entrega itens" },
	["skill.how_agility"] = { en = "Grows when you walk between jobs", pt = "Cresce quando você anda entre os trabalhos" },
	["skill.strength"] = { en = "Strength", pt = "Força" },
	["skill.agility"] = { en = "Agility", pt = "Agilidade" },
}

function Textos.idiomaDe(locale: string): Idioma
	return if string.sub(string.lower(locale), 1, 2) == "pt" then "pt" else "en"
end

function Textos.tem(codigo: string): boolean
	return LISTA[codigo] ~= nil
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
