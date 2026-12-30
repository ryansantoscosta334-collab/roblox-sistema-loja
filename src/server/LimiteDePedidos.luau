--!strict
-- Impede que um jogador mande pedidos demais por segundo.
-- Cada jogador tem um "balde" de fichas: cada pedido gasta uma, e elas voltam com o tempo.
local LimiteDePedidos = {}
LimiteDePedidos.__index = LimiteDePedidos

type Balde = { fichas: number, atualizadoEm: number }
type Campos = { capacidade: number, porSegundo: number, baldes: { [Player]: Balde } }
export type LimiteDePedidos = setmetatable<Campos, typeof(LimiteDePedidos)>

function LimiteDePedidos.new(capacidade: number, porSegundo: number): LimiteDePedidos
	local campos: Campos = { capacidade = capacidade, porSegundo = porSegundo, baldes = {} }
	return setmetatable(campos, LimiteDePedidos)
end

function LimiteDePedidos.permitir(self: LimiteDePedidos, jogador: Player): boolean
	local agora = os.clock()
	local balde = self.baldes[jogador] or { fichas = self.capacidade, atualizadoEm = agora }
	balde.fichas = math.min(self.capacidade, balde.fichas + (agora - balde.atualizadoEm) * self.porSegundo)
	balde.atualizadoEm = agora
	self.baldes[jogador] = balde

	if balde.fichas < 1 then
		return false
	end
	balde.fichas -= 1
	return true
end

function LimiteDePedidos.esquecer(self: LimiteDePedidos, jogador: Player)
	self.baldes[jogador] = nil
end

return LimiteDePedidos
