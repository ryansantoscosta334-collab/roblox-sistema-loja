--!strict
-- Ponto de entrada do servidor. O cliente só PEDE para comprar;
-- preço, saldo e limite são sempre conferidos aqui.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Loja.Config)
local Logica = require(ReplicatedStorage.Loja.Logica)
local Dados = require(script.Dados)
local LimiteDePedidos = require(script.LimiteDePedidos)

local remotos = Instance.new("Folder")
remotos.Name = "LojaRemotos"

local pedirCompra = Instance.new("RemoteFunction")
pedirCompra.Name = "PedirCompra"
pedirCompra.Parent = remotos

local pedirEstado = Instance.new("RemoteFunction")
pedirEstado.Name = "PedirEstado"
pedirEstado.Parent = remotos

local estadoMudou = Instance.new("RemoteEvent")
estadoMudou.Name = "EstadoMudou"
estadoMudou.Parent = remotos

local limiteDeCompra = LimiteDePedidos.new(Config.pedidosSeguidos, Config.pedidosPorSegundo)

local function atualizar(jogador: Player, estado: Logica.Estado)
	Dados.definir(jogador, estado)
	estadoMudou:FireClient(jogador, estado)
end

-- Os argumentos vêm do cliente, então são "unknown" até a Logica validar.
pedirCompra.OnServerInvoke = function(jogador: Player, itemId: unknown, quantidade: unknown)
	if not limiteDeCompra:permitir(jogador) then
		return { ok = false, mensagem = "Calma! Espere um instante." }
	end
	local estado = Dados.obter(jogador)
	if not estado then
		return { ok = false, mensagem = "Seus dados ainda estão carregando." }
	end

	local resultado = Logica.comprar(estado, Config.catalogo, itemId, quantidade)
	if resultado.ok then
		atualizar(jogador, resultado.estado)
	end
	return { ok = resultado.ok, mensagem = resultado.mensagem }
end

pedirEstado.OnServerInvoke = function(jogador: Player)
	return Dados.obter(jogador)
end

local function aoEntrar(jogador: Player)
	local estado = Dados.carregar(jogador)
	if estado then
		estadoMudou:FireClient(jogador, estado)
	end
end

Dados.iniciar()
Players.PlayerAdded:Connect(aoEntrar)
for _, jogador in Players:GetPlayers() do
	task.spawn(aoEntrar, jogador)
end
Players.PlayerRemoving:Connect(function(jogador)
	limiteDeCompra:esquecer(jogador)
	Dados.sair(jogador)
end)

remotos.Parent = ReplicatedStorage

while true do
	task.wait(60)
	for _, jogador in Players:GetPlayers() do
		local estado = Dados.obter(jogador)
		if estado then
			atualizar(jogador, Logica.adicionarMoedas(estado, Config.moedasPorMinuto))
		end
	end
end
