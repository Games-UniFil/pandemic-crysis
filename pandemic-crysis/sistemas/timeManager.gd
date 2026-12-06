extends Node

signal novo_dia_iniciado(dia, semana)
signal semana_alterada(nova_semana)
signal pandemia_iniciada

const LIMITE_DIAS_TOTAIS: int = 28
const DIAS_POR_SEMANA: int = 7
const SEMANA_DA_PANDEMIA: int = 4

var dia_atual: int = 1
var semana_atual: int = 1
var dias_totais_jogados: int = 1
var pandemia_ativa: bool = false

func reiniciar_tempo() -> void:
	dia_atual = 1
	semana_atual = 1
	dias_totais_jogados = 1
	pandemia_ativa = false

func campanha_concluida() -> bool:
	return dias_totais_jogados > LIMITE_DIAS_TOTAIS

func avancar_dia() -> void:
	dia_atual += 1
	dias_totais_jogados += 1

	if campanha_concluida():
		return

	if dia_atual > DIAS_POR_SEMANA:
		dia_atual = 1
		semana_atual += 1
		semana_alterada.emit(semana_atual)

		if semana_atual >= SEMANA_DA_PANDEMIA and not pandemia_ativa:
			pandemia_ativa = true
			pandemia_iniciada.emit()

	novo_dia_iniciado.emit(dia_atual, semana_atual)
