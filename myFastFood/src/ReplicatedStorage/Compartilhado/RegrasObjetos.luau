-- Objetos entre as famas e decoração que aumenta a gorjeta. Só contas: servidor e aparelho usam as mesmas.
-- O que se compra e onde está fica na planta e no Catalogo: esta novidade não guarda nada só dela.
local Catalogo = require(script.Parent:WaitForChild("Catalogo"))
local Numeros = require(script.Parent:WaitForChild("Numeros"))

local RegrasObjetos = {
	nome = "objetos", -- a chave no salvamento (d.extra.objetos): nunca mude
	TEXTOS = {
		["item.soda_machine"] = { en = "Soda machine", pt = "Máquina de refrigerante" },
		["item.string_lights"] = { en = "String lights", pt = "Varal de luzes" },
		["item.radio"] = { en = "Music radio", pt = "Rádio com música" },
		["item.patio_umbrella"] = { en = "Patio umbrella", pt = "Guarda-sol com mesa" },
		["item.potted_plants"] = { en = "Plant row", pt = "Vasos de planta" },
		["item.ceiling_fan"] = { en = "Ceiling fan", pt = "Ventilador de teto" },
		["item.ice_cream_machine"] = { en = "Ice cream machine", pt = "Máquina de sorvete" },
		["item.uniform"] = { en = "New uniform", pt = "Uniforme novo" },
		["item.neon_sign"] = { en = "Neon sign", pt = "Letreiro de néon" },
		["item.sidewalk_benches"] = { en = "Benches", pt = "Bancos" },
		["item.aquarium"] = { en = "Fish tank", pt = "Aquário" },
		["item.playground"] = { en = "Playground", pt = "Parquinho" },
		["item.picture_wall"] = { en = "Picture wall", pt = "Painel de quadros" },
		["item.fountain"] = { en = "Fountain", pt = "Fonte" },
		["item.red_carpet"] = { en = "Red carpet", pt = "Tapete vermelho" },
		["item.milkshake_machine"] = { en = "Milkshake machine", pt = "Máquina de milk-shake" },
		["item.order_screen"] = { en = "Order screen", pt = "Painel de pedidos" },
		["item.garden"] = { en = "Garden", pt = "Jardim" },
		["item.arcade"] = { en = "Arcade game", pt = "Fliperama" },
		["item.big_screen"] = { en = "Big screen", pt = "Telão" },
		["item.parking_roof"] = { en = "Parking roof", pt = "Cobertura das vagas" },
		["item.giant_burger"] = { en = "Giant roof burger", pt = "Hambúrguer no telhado" },
		["item.fireworks"] = { en = "Fireworks", pt = "Fogos de artifício" },
		["item.owner_statue"] = { en = "Your statue", pt = "Sua estátua" },

		["tab.decor"] = { en = "Decor", pt = "Enfeites" },
		["item.decor_plant"] = { en = "Green plant", pt = "Planta verde" },
		["item.decor_rug_striped"] = { en = "Striped rug", pt = "Tapete listrado" },
		["item.decor_flower_box"] = { en = "Flower box", pt = "Jardineira" },
		["item.decor_bush"] = { en = "Flower bush", pt = "Arbusto florido" },
		["item.decor_flower_pot"] = { en = "Flower pot", pt = "Vaso de flores" },
		["item.decor_floor_lamp"] = { en = "Floor lamp", pt = "Abajur de pé" },
		["item.decor_easel"] = { en = "Painting", pt = "Quadro no cavalete" },
		["item.decor_rug_modern"] = { en = "Modern rug", pt = "Tapete moderno" },
		["item.decor_side_table"] = { en = "Side table", pt = "Mesinha com abajur" },
		["item.decor_divider"] = { en = "Room divider", pt = "Divisória" },
		["item.decor_palm"] = { en = "Palm tree", pt = "Palmeira" },
		["item.decor_bookshelf"] = { en = "Bookshelf", pt = "Estante de livros" },
		["item.decor_sofa"] = { en = "Sofa", pt = "Sofá" },
		["item.decor_rug_round"] = { en = "Round rug", pt = "Tapete redondo" },
		["item.decor_mirror"] = { en = "Mirror", pt = "Espelho" },
		["item.decor_flower_arch"] = { en = "Flower arch", pt = "Arco de flores" },

		["build.tips"] = { en = "+{n}% tips", pt = "+{n}% gorjeta" },
		["build.tips_repeat"] = { en = "Tips counted", pt = "Gorjeta já conta" }, -- já tem uma igual no restaurante
		["build.tips_full"] = { en = "Tips are full", pt = "Gorjeta no máximo" },
		["build.tips_total"] = { en = "Decor gives +{n}% tips. Max {m}%", pt = "Enfeites dão +{n}% de gorjeta. Máximo {m}%" },
		["build.own_place"] = { en = "Has its own place", pt = "Já tem lugar certo" },

		["sign.soda"] = { en = "SODA", pt = "REFRI" },
		["sign.ice_cream"] = { en = "ICE CREAM", pt = "SORVETE" },
		["sign.open"] = { en = "OPEN", pt = "ABERTO" },
		["sign.orders"] = { en = "ORDERS", pt = "PEDIDOS" },
		["sign.cooking"] = { en = "Waiting", pt = "Esperando" },
		["sign.ready"] = { en = "Ready", pt = "Prontos" },
		["sign.arcade"] = { en = "ARCADE", pt = "FLIPERAMA" },
		["sign.fireworks"] = { en = "FIREWORKS", pt = "FOGOS" },
		["sign.boss"] = { en = "Burger champion", pt = "Craque do hambúrguer" },
		["sign.boss_name"] = { en = "{name}, burger champion", pt = "{name}, craque do hambúrguer" },
		["sign.show1"] = { en = "YUM!", pt = "HUM!" },
		["sign.show2"] = { en = "HOT AND FRESH", pt = "QUENTINHO" },
		["sign.show3"] = { en = "THANK YOU!", pt = "OBRIGADO!" },
	},
}

-- Quanto a decoração do restaurante aumenta a gorjeta (%), e os tipos que já contam.
-- Peça repetida não soma, e há um teto: ninguém é obrigado a encher a casa de vasos.
function RegrasObjetos.decoracao(objetos: { [string]: { id: string } }): (number, { [string]: boolean })
	local soma, conta = 0, {}
	for _, o in objetos do
		local vale = Catalogo.porId[o.id].gorjeta
		if vale and not conta[o.id] then
			conta[o.id] = true
			soma += vale
		end
	end
	return math.min(soma, Numeros.decoracaoTeto), conta
end

-- Do que veio da nuvem (ou nil) para o que o jogo usa.
function RegrasObjetos.ler(_v: any): any
	return {}
end

return RegrasObjetos
