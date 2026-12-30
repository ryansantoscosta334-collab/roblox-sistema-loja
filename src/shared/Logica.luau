--!strict
-- Regras da loja. Não usa nada do Roblox de propósito:
-- assim dá para testar fora do Studio (veja a pasta tests).

export type Item = {
	id: string,
	nome: string,
	preco: number,
	limite: number, -- quantos o jogador pode ter
}

export type Estado = {
	moedas: number,
	inventario: { [string]: number },
}

export type Resultado = {
	ok: boolean,
	mensagem: string,
	estado: Estado,
}

local MAXIMO_POR_COMPRA = 99
local MAXIMO_DE_MOEDAS = 1_000_000_000

local Logica = {}

-- Um exploiter pode mandar texto, tabela, NaN, número negativo ou quebrado.
-- Só passa número inteiro de 1 até o máximo.
local function quantidadeValida(valor: unknown): number?
	if typeof(valor) ~= "number" then
		return nil
	end
	if valor ~= valor or valor % 1 ~= 0 or valor < 1 or valor > MAXIMO_POR_COMPRA then
		return nil
	end
	return valor
end

local function numeroInteiro(valor: unknown, maximo: number): number
	if typeof(valor) ~= "number" or valor ~= valor then
		return 0
	end
	return math.clamp(math.floor(valor), 0, maximo)
end

function Logica.novoEstado(moedasIniciais: number): Estado
	return { moedas = moedasIniciais, inventario = {} }
end

function Logica.adicionarMoedas(estado: Estado, quantia: number): Estado
	return {
		moedas = numeroInteiro(estado.moedas + numeroInteiro(quantia, MAXIMO_DE_MOEDAS), MAXIMO_DE_MOEDAS),
		inventario = estado.inventario,
	}
end

-- Nunca altera o estado recebido: devolve um novo se a compra deu certo
-- e o mesmo de antes se ela foi recusada.
function Logica.comprar(estado: Estado, catalogo: { Item }, itemId: unknown, quantidade: unknown): Resultado
	local function recusar(mensagem: string): Resultado
		return { ok = false, mensagem = mensagem, estado = estado }
	end

	local quantos = quantidadeValida(quantidade)
	if not quantos then
		return recusar("Quantidade inválida.")
	end

	local item: Item? = nil
	for _, opcao in catalogo do
		if opcao.id == itemId then
			item = opcao
			break
		end
	end
	if not item then
		return recusar("Este item não existe.")
	end

	local jaTem = estado.inventario[item.id] or 0
	if jaTem + quantos > item.limite then
		return recusar(`Você pode ter no máximo {item.limite} de {item.nome}.`)
	end

	local custo = item.preco * quantos
	if estado.moedas < custo then
		return recusar(`Faltam {custo - estado.moedas} moedas.`)
	end

	local inventario = table.clone(estado.inventario)
	inventario[item.id] = jaTem + quantos
	return {
		ok = true,
		mensagem = `Você comprou {quantos}x {item.nome}!`,
		estado = { moedas = estado.moedas - custo, inventario = inventario },
	}
end

-- Limpa o que veio do DataStore antes de usar. Protege contra dado
-- corrompido e contra itens que já saíram do catálogo.
function Logica.lerDados(dados: unknown, catalogo: { Item }, moedasIniciais: number): Estado
	if typeof(dados) ~= "table" then
		return Logica.novoEstado(moedasIniciais)
	end

	local tabela = dados :: { [string]: unknown }
	local inventario: { [string]: number } = {}
	local salvo = tabela.inventario
	if typeof(salvo) == "table" then
		for _, item in catalogo do
			local quantos = numeroInteiro((salvo :: { [string]: unknown })[item.id], item.limite)
			if quantos > 0 then
				inventario[item.id] = quantos
			end
		end
	end
	return { moedas = numeroInteiro(tabela.moedas, MAXIMO_DE_MOEDAS), inventario = inventario }
end

return Logica
