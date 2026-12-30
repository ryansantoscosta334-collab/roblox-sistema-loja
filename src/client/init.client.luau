--!strict
-- Desenha a loja e mostra o que o servidor manda. Não decide nada sozinho.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Loja"):WaitForChild("Config")) :: any
local Logica = require(ReplicatedStorage.Loja.Logica)

local remotos = ReplicatedStorage:WaitForChild("LojaRemotos")
local pedirCompra = remotos:WaitForChild("PedirCompra") :: RemoteFunction
local pedirEstado = remotos:WaitForChild("PedirEstado") :: RemoteFunction
local estadoMudou = remotos:WaitForChild("EstadoMudou") :: RemoteEvent

local FUNDO = Color3.fromRGB(28, 32, 48)
local LINHA = Color3.fromRGB(43, 49, 71)
local DESTAQUE = Color3.fromRGB(255, 203, 71)
local TEXTO = Color3.fromRGB(240, 243, 250)

local function arredondar(pai: GuiObject)
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0, 8)
	canto.Parent = pai
end

local function criarTexto(pai: Instance, tamanho: number, fonte: Enum.Font): TextLabel
	local rotulo = Instance.new("TextLabel")
	rotulo.BackgroundTransparency = 1
	rotulo.Font = fonte
	rotulo.TextSize = tamanho
	rotulo.TextColor3 = TEXTO
	rotulo.TextXAlignment = Enum.TextXAlignment.Left
	rotulo.TextWrapped = true
	rotulo.Parent = pai
	return rotulo
end

local tela = Instance.new("ScreenGui")
tela.Name = "Loja"
tela.ResetOnSpawn = false

local botaoAbrir = Instance.new("TextButton")
botaoAbrir.AnchorPoint = Vector2.new(0, 0.5)
botaoAbrir.Position = UDim2.new(0, 16, 0.5, 0)
botaoAbrir.Size = UDim2.fromOffset(96, 48)
botaoAbrir.BackgroundColor3 = DESTAQUE
botaoAbrir.TextColor3 = FUNDO
botaoAbrir.Font = Enum.Font.GothamBold
botaoAbrir.TextSize = 18
botaoAbrir.Text = "Loja"
botaoAbrir.Parent = tela
arredondar(botaoAbrir)

local painel = Instance.new("Frame")
painel.AnchorPoint = Vector2.new(0.5, 0.5)
painel.Position = UDim2.fromScale(0.5, 0.5)
painel.Size = UDim2.new(0.9, 0, 0, 376)
painel.BackgroundColor3 = FUNDO
painel.Visible = false
painel.Parent = tela
arredondar(painel)

local larguraMaxima = Instance.new("UISizeConstraint")
larguraMaxima.MaxSize = Vector2.new(420, 376)
larguraMaxima.Parent = painel

local moedas = criarTexto(painel, 20, Enum.Font.GothamBold)
moedas.Position = UDim2.fromOffset(16, 12)
moedas.Size = UDim2.new(1, -32, 0, 28)
moedas.TextColor3 = DESTAQUE
moedas.Text = "Carregando..."

local lista = Instance.new("ScrollingFrame")
lista.Position = UDim2.fromOffset(16, 48)
lista.Size = UDim2.new(1, -32, 1, -100)
lista.BackgroundTransparency = 1
lista.BorderSizePixel = 0
lista.ScrollBarThickness = 4
lista.CanvasSize = UDim2.new()
lista.AutomaticCanvasSize = Enum.AutomaticSize.Y
lista.Parent = painel

local organizador = Instance.new("UIListLayout")
organizador.Padding = UDim.new(0, 8)
organizador.SortOrder = Enum.SortOrder.LayoutOrder
organizador.Parent = lista

local aviso = criarTexto(painel, 15, Enum.Font.Gotham)
aviso.AnchorPoint = Vector2.new(0, 1)
aviso.Position = UDim2.new(0, 16, 1, -8)
aviso.Size = UDim2.new(1, -32, 0, 36)
aviso.Text = ""

local descricoes: { [string]: TextLabel } = {}

for ordem, item: Logica.Item in Config.catalogo do
	local linha = Instance.new("Frame")
	linha.Size = UDim2.new(1, -8, 0, 60)
	linha.BackgroundColor3 = LINHA
	linha.LayoutOrder = ordem
	linha.Parent = lista
	arredondar(linha)

	local nome = criarTexto(linha, 16, Enum.Font.GothamBold)
	nome.Position = UDim2.fromOffset(12, 8)
	nome.Size = UDim2.new(1, -136, 0, 22)
	nome.Text = item.nome

	local descricao = criarTexto(linha, 14, Enum.Font.Gotham)
	descricao.Position = UDim2.fromOffset(12, 30)
	descricao.Size = UDim2.new(1, -136, 0, 20)
	descricoes[item.id] = descricao

	local comprar = Instance.new("TextButton")
	comprar.AnchorPoint = Vector2.new(1, 0.5)
	comprar.Position = UDim2.new(1, -8, 0.5, 0)
	comprar.Size = UDim2.fromOffset(104, 44)
	comprar.BackgroundColor3 = DESTAQUE
	comprar.TextColor3 = FUNDO
	comprar.Font = Enum.Font.GothamBold
	comprar.TextSize = 15
	comprar.Text = "Comprar"
	comprar.Parent = linha
	arredondar(comprar)

	comprar.Activated:Connect(function()
		if not comprar.Active then
			return
		end
		comprar.Active = false
		local ok, resposta = pcall(function(): any
			return pedirCompra:InvokeServer(item.id, 1)
		end)
		aviso.Text = if ok then resposta.mensagem else "Sem resposta do servidor. Tente de novo."
		comprar.Active = true
	end)
end

local function mostrar(estado: Logica.Estado)
	moedas.Text = `{estado.moedas} moedas`
	for _, item: Logica.Item in Config.catalogo do
		descricoes[item.id].Text = `{item.preco} moedas, você tem {estado.inventario[item.id] or 0}/{item.limite}`
	end
end

botaoAbrir.Activated:Connect(function()
	painel.Visible = not painel.Visible
end)

estadoMudou.OnClientEvent:Connect(mostrar)
tela.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Se os dados carregaram antes desta interface existir, busca o estado atual.
local estadoInicial = pedirEstado:InvokeServer() :: Logica.Estado?
if estadoInicial then
	mostrar(estadoInicial)
end
