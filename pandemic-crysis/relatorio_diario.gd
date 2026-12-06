extends Control

func _ready() -> void:
	var dados: Dictionary = GameManager.relatorio_do_dia

	var meta: int = int(dados.get("meta", GameManager.meta_pacientes_dia))
	var pacientes: int = int(dados.get("pacientes", 0))
	var acertos: int = int(dados.get("acertos", 0))
	var erros: int = int(dados.get("erros", 0))
	var cumpriu: bool = bool(dados.get("cumpriu_meta", false))
	var falhas: int = int(dados.get("falhas_seguidas", 0))
	var ocupados: int = int(dados.get("leitos_ocupados", 0))
	var total_leitos: int = int(dados.get("leitos_total", GameManager.limite_de_leitos))

	var dia_atual: int = TimeManager.dias_totais_jogados
	var limite: int = TimeManager.LIMITE_DIAS_TOTAIS
	%Progresso.text = "Campanha: dia %d de %d  (semana %d)" % [dia_atual, limite, TimeManager.semana_atual]
	_criar_barra_de_progresso(dia_atual, limite)
	_criar_botao_pular_loja(dia_atual, limite)

	%Pacientes.text = "Meta do dia: %d de %d diagnósticos corretos" % [acertos, meta]
	if cumpriu:
		%Pacientes.modulate = Color(0.45, 0.95, 0.55)
	else:
		%Pacientes.text += "  (meta não cumprida)"
		%Pacientes.modulate = Color(1.0, 0.55, 0.4)

	%Acertos.text = "Pacientes atendidos: %d   |   Acertos: %d" % [pacientes, acertos]
	%Erros.text = "Diagnósticos errados: %d" % erros

	%Saldo.text = "Receita: +R$ %d   |   Exames: -R$ %d   |   Multas: -R$ %d   |   Manutenção: -R$ %d\nSaldo em caixa: R$ %d" % [
		int(dados.get("receita", 0)),
		int(dados.get("exames", 0)),
		int(dados.get("multas", 0)),
		int(dados.get("manutencao", 0)),
		GameManager.caixa_hospital
	]

	%Leitos.text = "Leitos ocupados: %d de %d" % [ocupados, total_leitos]
	if ocupados >= total_leitos:
		%Leitos.text += "  (lotação máxima)"
		%Leitos.modulate = Color(1.0, 0.55, 0.4)

	if falhas > 0:
		%Alerta.text = "Atenção: %d de %d dias seguidos sem cumprir a meta. Ao chegar em %d, o hospital é interditado." % [
			falhas, GameManager.FALHAS_PARA_INTERDICAO, GameManager.FALHAS_PARA_INTERDICAO
		]
		%Alerta.modulate = Color(1.0, 0.55, 0.4)

func _criar_barra_de_progresso(dia_atual: int, limite: int) -> void:
	var barra := ProgressBar.new()
	barra.min_value = 0
	barra.max_value = limite
	barra.value = dia_atual
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 12)
	var coluna: VBoxContainer = %Progresso.get_parent()
	coluna.add_child(barra)
	coluna.move_child(barra, %Progresso.get_index() + 1)

func _criar_botao_pular_loja(dia_atual: int, limite: int) -> void:
	var botao := Button.new()
	botao.custom_minimum_size = Vector2(0, 48)
	botao.add_theme_font_size_override("font_size", 18)
	if dia_atual >= limite:
		botao.text = "Concluir a campanha"
	else:
		botao.text = "Pular a loja e começar o dia %d" % (dia_atual + 1)
	botao.pressed.connect(_ao_pular_loja)
	var coluna: VBoxContainer = %Progresso.get_parent()
	coluna.add_child(botao)

func _ao_pular_loja() -> void:
	AudioManager.tocar("clique")
	GameManager.iniciar_proximo_dia()

func _on_avancar_dia_button_pressed() -> void:
	AudioManager.tocar("clique")
	get_tree().change_scene_to_file("res://LojaDeUpgrades.tscn")
