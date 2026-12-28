-- Dinheiro, contas e empréstimo do banco.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Compartilhado.Config)
local Formulas = require(ReplicatedStorage.Compartilhado.Formulas)
local Estado = require(script.Parent.Estado)

local Economia = {}

local divida: { dia: number, valor: number }? = nil
local emprestimoJaOferecido = false
local diaDaOferta = 0
local vendasHoje = 0
local salariosHoje = 0

function Economia.reiniciar(jogadores: number)
	Estado.v.dinheiro = Config.Equipe[jogadores].dinheiro
	Estado.v.emprestimoOferta = false
	Estado.v.divida = 0
	Estado.v.dividaDia = 0
	divida = nil
	emprestimoJaOferecido = false
	vendasHoje = 0
	salariosHoje = 0
end

function Economia.novaManha()
	vendasHoje = 0
	salariosHoje = 0
end

-- Diária de um funcionário. Devolve false se não há dinheiro.
function Economia.pagarSalario(valor: number): boolean
	if not Economia.pagar(valor) then
		return false
	end
	salariosHoje += valor
	return true
end

-- A diária da manhã é cobrada mesmo sem dinheiro: o caixa fica negativo.
function Economia.cobrarSalario(valor: number)
	Estado.v.dinheiro -= valor
	salariosHoje += valor
end

function Economia.vender(sanduiches: number)
	local valor = sanduiches * Formulas.preco()
	Estado.v.dinheiro += valor
	vendasHoje += valor
end

function Economia.gorjeta(valor: number)
	Estado.v.dinheiro += valor
	vendasHoje += valor
end

function Economia.pagar(valor: number): boolean
	if Estado.v.dinheiro < valor then
		return false
	end
	Estado.v.dinheiro -= valor
	return true
end

-- Cobra as contas do dia e devolve os números para o relatório.
function Economia.fecharDia(contas: number)
	Estado.v.dinheiro -= contas

	local pagoAoBanco = 0
	if divida and Estado.v.dia >= divida.dia then
		pagoAoBanco = divida.valor
		Estado.v.dinheiro -= divida.valor
		divida = nil
		Estado.v.divida = 0
	end

	local ofertaNova = Estado.v.dinheiro < 0 and not emprestimoJaOferecido
	if ofertaNova then
		emprestimoJaOferecido = true
		diaDaOferta = Estado.v.dia
		Estado.v.emprestimoOferta = true
	end

	return {
		vendas = vendasHoje,
		contas = contas,
		salarios = salariosHoje,
		banco = pagoAoBanco,
		ofertaNova = ofertaNova,
	}
end

function Economia.responderEmprestimo(aceitou: boolean)
	if not Estado.v.emprestimoOferta then
		return
	end
	Estado.v.emprestimoOferta = false
	if not aceitou then
		return
	end
	Estado.v.dinheiro += Config.Emprestimo.valor
	divida = { dia = diaDaOferta + Config.Emprestimo.prazo, valor = Config.Emprestimo.devolve }
	Estado.v.divida = divida.valor
	Estado.v.dividaDia = divida.dia
end

return Economia
