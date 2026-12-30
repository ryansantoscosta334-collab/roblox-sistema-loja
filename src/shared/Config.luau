--!strict
-- Tudo que você deve querer ajustar está aqui.
local Logica = require(script.Parent.Logica)

local catalogo: { Logica.Item } = {
	{ id = "pocao_vida", nome = "Poção de vida", preco = 25, limite = 10 },
	{ id = "bota_veloz", nome = "Bota veloz", preco = 150, limite = 1 },
	{ id = "escudo", nome = "Escudo de madeira", preco = 220, limite = 1 },
	{ id = "chave_bau", nome = "Chave de baú", preco = 60, limite = 5 },
}

return {
	catalogo = catalogo,
	moedasIniciais = 100,
	moedasPorMinuto = 20,
	segundosEntreSalvamentos = 120,
	-- Limite de compras: até 5 pedidos seguidos, recuperando 2 por segundo.
	pedidosSeguidos = 5,
	pedidosPorSegundo = 2,
}
