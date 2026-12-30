--!strict
-- Rode com: luau tests/logica.luau
local Logica = require("../src/shared/Logica")

local catalogo: { Logica.Item } = {
	{ id = "pocao", nome = "Poção", preco = 25, limite = 3 },
	{ id = "espada", nome = "Espada", preco = 100, limite = 1 },
}

local passaram = 0
local function teste(nome: string, funcao: () -> ())
	funcao()
	passaram += 1
	print(`ok  {nome}`)
end

teste("compra desconta moedas e entrega o item", function()
	local r = Logica.comprar({ moedas = 100, inventario = {} }, catalogo, "pocao", 2)
	assert(r.ok)
	assert(r.estado.moedas == 50)
	assert(r.estado.inventario.pocao == 2)
end)

teste("não altera o estado original", function()
	local antes = { moedas = 100, inventario = { pocao = 1 } }
	Logica.comprar(antes, catalogo, "pocao", 1)
	assert(antes.moedas == 100 and antes.inventario.pocao == 1)
end)

teste("aceita gastar exatamente tudo e recusa faltando 1", function()
	assert(Logica.comprar({ moedas = 100, inventario = {} }, catalogo, "espada", 1).estado.moedas == 0)
	local r = Logica.comprar({ moedas = 99, inventario = {} }, catalogo, "espada", 1)
	assert(not r.ok and r.estado.moedas == 99)
end)

teste("respeita o limite por item", function()
	local cheio = { moedas = 1000, inventario = { pocao = 2 } }
	assert(Logica.comprar(cheio, catalogo, "pocao", 1).ok)
	assert(not Logica.comprar(cheio, catalogo, "pocao", 2).ok)
end)

teste("recusa quantidades que um exploiter mandaria", function()
	local estado = { moedas = 1000, inventario = {} }
	local ataques: { any } = { -1, 0, 1.5, 0 / 0, math.huge, -math.huge, 100, "1", {}, true }
	for _, valor in ataques do
		local r = Logica.comprar(estado, catalogo, "pocao", valor)
		assert(not r.ok and r.estado.moedas == 1000, `aceitou {valor}`)
	end
	assert(not Logica.comprar(estado, catalogo, "pocao", nil).ok)
end)

teste("recusa item inexistente ou de tipo errado", function()
	local estado = { moedas = 1000, inventario = {} }
	local ids: { any } = { "nao_existe", 1, {}, false }
	for _, id in ids do
		assert(not Logica.comprar(estado, catalogo, id, 1).ok)
	end
	assert(not Logica.comprar(estado, catalogo, nil, 1).ok)
end)

teste("adicionar moedas ignora valores negativos", function()
	local estado = Logica.novoEstado(10)
	assert(Logica.adicionarMoedas(estado, 5).moedas == 15)
	assert(Logica.adicionarMoedas(estado, -5).moedas == 10)
	assert(Logica.adicionarMoedas(estado, 0 / 0).moedas == 10)
end)

teste("limpa dados salvos corrompidos", function()
	local lido = Logica.lerDados({ moedas = -50, inventario = { pocao = 999, removido = 2, espada = "x" } }, catalogo, 100)
	assert(lido.moedas == 0)
	assert(lido.inventario.pocao == 3)
	assert(lido.inventario.removido == nil and lido.inventario.espada == nil)
	assert(Logica.lerDados("lixo", catalogo, 100).moedas == 100)
end)

print(`\n{passaram} testes passaram`)
