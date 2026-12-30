--!strict
-- Carrega, guarda e salva os dados de cada jogador.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Loja.Config)
local Logica = require(ReplicatedStorage.Loja.Logica)

local TENTATIVAS = 3

type Sessao = { estado: Logica.Estado, podeSalvar: boolean }

local Dados = {}
local sessoes: { [Player]: Sessao } = {}
local salvamentosEmAndamento = 0

-- O DataStore pode falhar por alguns segundos, então tentamos de novo com espera maior.
local function tentar<T>(acao: () -> T): (boolean, T?)
	for tentativa = 1, TENTATIVAS do
		local ok, resultado = pcall(acao)
		if ok then
			return true, resultado
		end
		warn(`[Loja] DataStore falhou ({tentativa}/{TENTATIVAS}): {resultado}`)
		if tentativa < TENTATIVAS then
			task.wait(2 ^ tentativa)
		end
	end
	return false, nil
end

-- GetDataStore dá erro em jogo ainda não publicado, por isso o pcall.
local lojaDisponivel, armazenamento = pcall(function()
	return DataStoreService:GetDataStore("SistemaDeLoja_v1")
end)

local function chave(jogador: Player): string
	return `jogador_{jogador.UserId}`
end

function Dados.obter(jogador: Player): Logica.Estado?
	local sessao = sessoes[jogador]
	return if sessao then sessao.estado else nil
end

function Dados.definir(jogador: Player, estado: Logica.Estado)
	local sessao = sessoes[jogador]
	if sessao then
		sessao.estado = estado
	end
end

function Dados.carregar(jogador: Player): Logica.Estado?
	local ok, salvo = false, nil :: unknown
	if lojaDisponivel then
		ok, salvo = tentar(function(): unknown
			return (armazenamento:GetAsync(chave(jogador)))
		end)
	end

	if not ok and not RunService:IsStudio() then
		-- Deixar jogar com dados vazios apagaria o progresso real ao salvar.
		jogador:Kick("Não conseguimos carregar seus dados. Entre de novo em alguns minutos.")
		return nil
	end
	if not jogador:IsDescendantOf(Players) then
		return nil -- saiu enquanto carregava
	end
	if not ok then
		warn("[Loja] Sem DataStore no Studio: os dados desta sessão não serão salvos.")
	end

	local estado = if salvo == nil
		then Logica.novoEstado(Config.moedasIniciais)
		else Logica.lerDados(salvo, Config.catalogo, Config.moedasIniciais)
	sessoes[jogador] = { estado = estado, podeSalvar = ok }
	return estado
end

function Dados.salvar(jogador: Player)
	local sessao = sessoes[jogador]
	if not sessao or not sessao.podeSalvar then
		return
	end
	salvamentosEmAndamento += 1
	tentar(function()
		armazenamento:UpdateAsync(chave(jogador), function()
			return sessao.estado
		end)
		return nil
	end)
	salvamentosEmAndamento -= 1
end

function Dados.sair(jogador: Player)
	Dados.salvar(jogador)
	sessoes[jogador] = nil
end

function Dados.iniciar()
	task.spawn(function()
		while true do
			task.wait(Config.segundosEntreSalvamentos)
			for jogador in table.clone(sessoes) do
				task.spawn(Dados.salvar, jogador)
			end
		end
	end)

	-- Quando o servidor fecha, espera todos os salvamentos terminarem.
	game:BindToClose(function()
		for jogador in table.clone(sessoes) do
			task.spawn(Dados.salvar, jogador)
		end
		while salvamentosEmAndamento > 0 do
			task.wait()
		end
	end)
end

return Dados
