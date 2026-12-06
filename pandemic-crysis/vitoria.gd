extends Control

const PRECISAO_EXCELENTE: float = 0.85
const PRECISAO_PANDEMIA_EXCELENTE: float = 0.75
const PRECISAO_BOA: float = 0.70
const PRECISAO_PANDEMIA_BOA: float = 0.55

@onready var lbl_titulo: Label = %LblTitulo
@onready var lbl_resumo: Label = %LblResumo
@onready var lbl_avaliacao: Label = %LblAvaliacao
@onready var btn_menu: Button = %BtnMenu

func _ready() -> void:
	btn_menu.pressed.connect(_ao_voltar_ao_menu)

	var precisao: float = _razao(GameManager.acertos_totais, GameManager.acertos_totais + GameManager.erros_totais)
	var precisao_pandemia: float = _razao(GameManager.acertos_pandemia, GameManager.acertos_pandemia + GameManager.erros_pandemia)
	var crise: String = GameManager.nome_doenca_crise if GameManager.nome_doenca_crise != "" else "uma doença desconhecida"

	lbl_titulo.text = "CAMPANHA CONCLUÍDA"
	lbl_resumo.add_theme_font_size_override("font_size", 20)
	lbl_resumo.text = "O hospital resistiu aos %d dias de crise.\nDiagnósticos corretos: %d de %d (%d%%)   |   Na pandemia: %d%%\nDias com a meta cumprida: %d de %d   |   Pacientes transferidos sem leito: %d\nCaixa final: R$ %d" % [
		TimeManager.LIMITE_DIAS_TOTAIS,
		GameManager.acertos_totais,
		GameManager.acertos_totais + GameManager.erros_totais,
		int(round(precisao * 100.0)),
		int(round(precisao_pandemia * 100.0)),
		GameManager.dias_meta_cumprida,
		TimeManager.LIMITE_DIAS_TOTAIS,
		GameManager.transferencias_sem_leito,
		GameManager.caixa_hospital
	]

	lbl_avaliacao.add_theme_font_size_override("font_size", 18)
	if precisao >= PRECISAO_EXCELENTE and precisao_pandemia >= PRECISAO_PANDEMIA_EXCELENTE:
		lbl_avaliacao.text = "FINAL EXCELENTE - HOSPITAL DE REFERÊNCIA\nA pandemia de %s foi contida e a sua unidade virou modelo para a rede pública. O preparo prévio e as boas decisões salvaram vidas, e a prefeitura destinou verba permanente para ampliar o hospital." % crise
		lbl_avaliacao.modulate = Color(0.45, 0.95, 0.55)
	elif precisao >= PRECISAO_BOA and precisao_pandemia >= PRECISAO_PANDEMIA_BOA:
		lbl_avaliacao.text = "FINAL BOM - O HOSPITAL RESISTIU\nA unidade atravessou a pandemia de %s com perdas, mas manteve as portas abertas. A experiência mostrou onde investir antes da próxima crise." % crise
		lbl_avaliacao.modulate = Color(0.85, 0.9, 1.0)
	else:
		lbl_avaliacao.text = "FINAL AMARGO - SOBREVIVÊNCIA NO LIMITE\nO hospital chegou ao fim da crise de %s por pouco. Faltaram preparo e recursos: muitos pacientes não tiveram o diagnóstico certo a tempo." % crise
		lbl_avaliacao.modulate = Color(1.0, 0.85, 0.4)

	AudioManager.tocar("vitoria")
	GameManager.apagar_save()

func _razao(parte: int, total: int) -> float:
	if total <= 0:
		return 0.0
	return float(parte) / float(total)

func _ao_voltar_ao_menu() -> void:
	get_tree().change_scene_to_file("res://menu_principal.tscn")
