extends Control

const CENA_RELATORIO: String = "res://RelatorioDiario.tscn"
const CENA_GAME_OVER: String = "res://game_over.tscn"
const CENA_MENU: String = "res://menu_principal.tscn"

const CHANCE_RUIDO: float = 0.45

const COR_BOTAO: Color = Color(0.16, 0.28, 0.32)
const COR_BOTAO_HOVER: Color = Color(0.22, 0.40, 0.45)
const COR_BOTAO_PRESS: Color = Color(0.10, 0.20, 0.24)
const COR_BOTAO_OFF: Color = Color(0.14, 0.16, 0.18)
const COR_PAINEL: Color = Color(0.11, 0.14, 0.17)
const COR_BORDA: Color = Color(0.24, 0.38, 0.42)
const COR_ALERTA: Color = Color(1.0, 0.45, 0.4)
const COR_OK: Color = Color(0.45, 0.95, 0.55)

const NOMES: Array[String] = [
	"Ana", "Bruno", "Carla", "Diego", "Eliane", "Fábio", "Gisele", "Heitor",
	"Isabel", "João", "Karina", "Lucas", "Marta", "Nelson", "Olívia", "Paulo",
	"Renata", "Sérgio", "Tatiana", "Vitor"
]
const SOBRENOMES: Array[String] = [
	"Almeida", "Barbosa", "Cardoso", "Duarte", "Esteves", "Ferreira",
	"Gomes", "Henriques", "Junqueira", "Lima", "Moreira", "Nogueira",
	"Oliveira", "Pereira", "Queiroz", "Ramos", "Santos", "Teixeira"
]
const RUIDOS: Array[String] = [
	"Dor de cabeça", "Cansaço", "Mal-estar", "Calafrios", "Tontura"
]

@onready var lbl_dia: Label = %LblDia
@onready var lbl_dinheiro: Label = %LblDinheiro
@onready var lbl_pacientes: Label = %LblPacientes
@onready var lbl_placar: Label = %LblPlacar
@onready var lbl_paciente_nome: Label = %LblPacienteNome
@onready var lbl_sintomas: Label = %LblSintomas
@onready var grid_diagnosticos: GridContainer = %GridDiagnosticos
@onready var lbl_feedback: Label = %LblFeedback
@onready var btn_encerrar: Button = %BtnEncerrarTurno
@onready var btn_sair: Button = %BtnSair
@onready var btn_exame: Button = %BtnExame
@onready var btn_manual: Button = %BtnManual
@onready var painel_prontuario: PanelContainer = %PainelProntuario
@onready var painel_diagnostico: PanelContainer = %PainelDiagnostico

var paciente_atual: Doenca = null
var doencas_disponiveis: Array[Doenca] = []
var sintomas_do_paciente: Array = []
var sintomas_revelados: int = 0
var ruido_do_paciente: String = ""
var posicao_ruido: int = 0
var turno_encerrado: bool = false
var jogo_acabou: bool = false
var saida_confirmando: bool = false
var tempo_restante: float = 0.0
var tempo_total: float = 1.0

var dialogo_manual: AcceptDialog = null
var texto_guia: RichTextLabel = null
var texto_caderno: RichTextLabel = null
var lbl_leitos: Label = null
var lbl_tempo: Label = null
var barra_tempo: ProgressBar = null
var estilo_barra: StyleBoxFlat = null

func _ready() -> void:
	GameManager.game_over_acionado.connect(_ao_acionar_game_over)
	btn_encerrar.pressed.connect(_ao_encerrar_turno)
	btn_sair.pressed.connect(_ao_clicar_sair)
	btn_exame.pressed.connect(_ao_solicitar_exame)
	btn_manual.pressed.connect(_abrir_manual)

	GameManager.atualizar_dificuldade_da_semana(TimeManager.semana_atual)

	_criar_elementos_extras()
	_criar_manual()
	grid_diagnosticos.show()

	_aplicar_estilo()
	_atualizar_doencas_disponiveis()
	_montar_botoes_diagnostico()
	_mostrar_boletim()
	_chamar_proximo_paciente()
	_atualizar_hud()

	GameManager.salvar_partida()

func _process(delta: float) -> void:
	if not TimeManager.pandemia_ativa or turno_encerrado or jogo_acabou or paciente_atual == null:
		return
	if dialogo_manual.visible:
		return
	tempo_restante -= delta
	_atualizar_barra_tempo()
	if tempo_restante <= 0.0:
		_ao_esgotar_tempo()

func _unhandled_input(event: InputEvent) -> void:
	if turno_encerrado or jogo_acabou or not (event is InputEventKey):
		return
	if not event.pressed or event.echo:
		return

	var tecla: int = event.keycode

	var indice_tecla: int = -1
	if tecla >= KEY_1 and tecla <= KEY_9:
		indice_tecla = tecla - KEY_1
	elif tecla == KEY_0:
		indice_tecla = 9

	if indice_tecla >= 0:
		var botoes: Array = grid_diagnosticos.get_children()
		if grid_diagnosticos.visible and indice_tecla < botoes.size():
			botoes[indice_tecla].pressed.emit()
			accept_event()
	elif tecla == KEY_M:
		_abrir_manual()
		accept_event()
	elif tecla == KEY_E:
		_ao_solicitar_exame()
		accept_event()
	elif tecla == KEY_ENTER or tecla == KEY_KP_ENTER:
		if not btn_encerrar.disabled:
			_ao_encerrar_turno()
			accept_event()

func _criar_elementos_extras() -> void:
	var cabecalho: HBoxContainer = lbl_dia.get_parent()
	cabecalho.add_theme_constant_override("separation", 16)
	for rotulo: Label in [lbl_dia, lbl_pacientes, lbl_placar, lbl_dinheiro]:
		rotulo.add_theme_font_size_override("font_size", 17)

	lbl_leitos = Label.new()
	lbl_leitos.add_theme_font_size_override("font_size", 17)
	cabecalho.add_child(lbl_leitos)
	cabecalho.move_child(lbl_leitos, lbl_dinheiro.get_index())

	var coluna: VBoxContainer = btn_exame.get_parent()
	lbl_tempo = Label.new()
	lbl_tempo.add_theme_font_size_override("font_size", 16)
	barra_tempo = ProgressBar.new()
	barra_tempo.show_percentage = false
	barra_tempo.custom_minimum_size = Vector2(0, 16)
	estilo_barra = StyleBoxFlat.new()
	estilo_barra.bg_color = COR_OK
	barra_tempo.add_theme_stylebox_override("fill", estilo_barra)
	coluna.add_child(lbl_tempo)
	coluna.add_child(barra_tempo)
	coluna.move_child(lbl_tempo, btn_exame.get_index())
	coluna.move_child(barra_tempo, btn_exame.get_index())
	lbl_tempo.hide()
	barra_tempo.hide()

func _criar_estilo(cor: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(6)
	estilo.set_content_margin_all(10)
	estilo.set_border_width_all(1)
	estilo.border_color = COR_BORDA
	return estilo

func _estilizar_botao(botao: Button) -> void:
	botao.add_theme_stylebox_override("normal", _criar_estilo(COR_BOTAO))
	botao.add_theme_stylebox_override("hover", _criar_estilo(COR_BOTAO_HOVER))
	botao.add_theme_stylebox_override("pressed", _criar_estilo(COR_BOTAO_PRESS))
	botao.add_theme_stylebox_override("disabled", _criar_estilo(COR_BOTAO_OFF))
	botao.add_theme_stylebox_override("focus", _criar_estilo(COR_BOTAO_HOVER))

func _aplicar_estilo() -> void:
	painel_prontuario.add_theme_stylebox_override("panel", _criar_estilo(COR_PAINEL))
	painel_diagnostico.add_theme_stylebox_override("panel", _criar_estilo(COR_PAINEL))
	_estilizar_botao(btn_encerrar)
	_estilizar_botao(btn_sair)
	_estilizar_botao(btn_exame)
	_estilizar_botao(btn_manual)

func _atualizar_hud() -> void:
	lbl_dia.text = "Dia %d  |  Semana %d" % [TimeManager.dia_atual, TimeManager.semana_atual]
	lbl_dia.modulate = COR_ALERTA if TimeManager.pandemia_ativa else Color(1, 1, 1)
	lbl_dinheiro.text = "Caixa: R$ %d" % GameManager.caixa_hospital

	lbl_pacientes.text = "Meta: %d/%d" % [
		GameManager.diagnosticos_corretos_hoje,
		GameManager.meta_pacientes_dia
	]
	var meta_cumprida: bool = GameManager.diagnosticos_corretos_hoje >= GameManager.meta_pacientes_dia
	lbl_pacientes.modulate = COR_OK if meta_cumprida else Color(1, 1, 1)

	lbl_placar.text = "Acertos: %d  |  Erros: %d" % [
		GameManager.diagnosticos_corretos_hoje,
		GameManager.erros_cometidos_hoje
	]
	var falhas: int = GameManager.dias_consecutivos_falhando_quota
	if falhas > 0:
		lbl_placar.text += "  |  Falhas: %d/%d" % [falhas, GameManager.FALHAS_PARA_INTERDICAO]
		lbl_placar.modulate = Color(1.0, 0.55, 0.4)
	else:
		lbl_placar.modulate = Color(1, 1, 1)

	lbl_leitos.text = "Leitos: %d/%d" % [GameManager.internacoes.size(), GameManager.limite_de_leitos]
	lbl_leitos.modulate = COR_ALERTA if GameManager.leitos_livres() <= 0 else Color(1, 1, 1)

	_atualizar_botao_encerrar()

func _atualizar_doencas_disponiveis() -> void:
	doencas_disponiveis = GameManager.doencas_da_semana(TimeManager.semana_atual)

func _mostrar_boletim() -> void:
	var crise: String = GameManager.nome_doenca_crise
	lbl_feedback.modulate = Color(0.75, 0.85, 1.0)
	if TimeManager.dia_atual == 1 and crise != "":
		match TimeManager.semana_atual:
			2:
				lbl_feedback.text = "Boletim: casos isolados de %s foram notificados na região." % crise
				return
			3:
				lbl_feedback.text = "ALERTA: surto local de %s! Prepare leitos e equipe." % crise
				lbl_feedback.modulate = Color(1.0, 0.75, 0.4)
				AudioManager.tocar("alerta")
				return
			4:
				lbl_feedback.text = "PANDEMIA GLOBAL de %s! Cada paciente agora tem tempo limite." % crise
				lbl_feedback.modulate = COR_ALERTA
				AudioManager.tocar("alerta")
				return
	lbl_feedback.text = "Selecione o diagnóstico correto para o paciente."

func _chamar_proximo_paciente() -> void:
	if GameManager.pacientes_atendidos_hoje >= GameManager.teto_de_atendimentos():
		lbl_paciente_nome.text = "Sala de espera vazia"
		lbl_sintomas.text = "-  Todos os pacientes do dia foram atendidos."
		paciente_atual = null
		grid_diagnosticos.hide()
		lbl_tempo.hide()
		barra_tempo.hide()
		_atualizar_botao_exame()
		_encerrar_automaticamente()
		return

	if doencas_disponiveis.is_empty():
		lbl_paciente_nome.text = "Nenhuma doença cadastrada no banco (.tres)"
		lbl_sintomas.text = ""
		paciente_atual = null
		_atualizar_botao_exame()
		return

	paciente_atual = GameManager.sortear_doenca(TimeManager.semana_atual)
	lbl_paciente_nome.text = "Ficha #%03d  -  %s, %d anos" % [
		GameManager.pacientes_atendidos_hoje + 1, _gerar_nome_paciente(), randi_range(18, 89)
	]
	_sortear_relato_do_paciente()
	_iniciar_cronometro()
	_atualizar_prontuario()

func _iniciar_cronometro() -> void:
	var ativo: bool = TimeManager.pandemia_ativa
	lbl_tempo.visible = ativo
	barra_tempo.visible = ativo
	if not ativo:
		return
	tempo_total = GameManager.tempo_por_paciente()
	tempo_restante = tempo_total
	barra_tempo.max_value = tempo_total
	_atualizar_barra_tempo()

func _atualizar_barra_tempo() -> void:
	var restante: float = maxf(tempo_restante, 0.0)
	barra_tempo.value = restante
	lbl_tempo.text = "Tempo para decidir: %d s" % int(ceil(restante))
	var proporcao: float = restante / tempo_total
	if proporcao > 0.5:
		estilo_barra.bg_color = COR_OK
	elif proporcao > 0.25:
		estilo_barra.bg_color = Color(1.0, 0.8, 0.3)
	else:
		estilo_barra.bg_color = COR_ALERTA

func _ao_esgotar_tempo() -> void:
	var real: Doenca = paciente_atual
	var resultado: Dictionary = GameManager.registrar_tempo_esgotado(real)
	if jogo_acabou:
		return
	lbl_feedback.text = "Tempo esgotado! O paciente deixou o hospital sem diagnóstico.  (-R$ %d)" % resultado["multa"]
	lbl_feedback.modulate = COR_ALERTA
	AudioManager.tocar("erro")
	GameManager.salvar_partida()
	_atualizar_hud()
	_chamar_proximo_paciente()

func _criar_manual() -> void:
	dialogo_manual = AcceptDialog.new()
	dialogo_manual.title = "Manual Clínico"
	dialogo_manual.ok_button_text = "Fechar"
	dialogo_manual.min_size = Vector2i(700, 500)

	var abas := TabContainer.new()
	abas.custom_minimum_size = Vector2(680, 420)

	texto_guia = RichTextLabel.new()
	texto_guia.name = "Guia"
	texto_guia.bbcode_enabled = true
	texto_guia.scroll_active = true

	texto_caderno = RichTextLabel.new()
	texto_caderno.name = "Caderno de Casos"
	texto_caderno.bbcode_enabled = true
	texto_caderno.scroll_active = true

	abas.add_child(texto_guia)
	abas.add_child(texto_caderno)
	dialogo_manual.add_child(abas)
	add_child(dialogo_manual)

func _abrir_manual() -> void:
	texto_guia.text = _montar_guia()
	texto_caderno.text = _montar_caderno()
	AudioManager.tocar("clique")
	dialogo_manual.popup_centered()

func _montar_guia() -> String:
	var linhas: PackedStringArray = []
	linhas.append("[b]OBJETIVO[/b]")
	linhas.append("Você administra um hospital público com poucos recursos. Diagnostique os pacientes, mantenha o caixa no azul e prepare a unidade para a crise sanitária que se aproxima. A campanha dura %d dias (4 semanas)." % TimeManager.LIMITE_DIAS_TOTAIS)
	linhas.append("")
	linhas.append("[b]ATENDIMENTO[/b]")
	linhas.append("-  Leia o prontuário: o paciente relata só parte dos sintomas e, às vezes, queixas sem relação com a doença.")
	linhas.append("-  Exame (E): revela mais um sintoma por R$ %d." % GameManager.CUSTO_EXAME)
	linhas.append("-  Diagnóstico: clique no botão ou use as teclas numéricas (1 a 9 e 0 para o décimo botão). Acertar rende dinheiro; errar gera multa proporcional à gravidade da doença.")
	linhas.append("-  Você pode encerrar o turno (Enter) quando quiser, mas a fila diária de pacientes é limitada.")
	linhas.append("")
	linhas.append("[b]DINHEIRO E METAS[/b]")
	linhas.append("-  A meta do dia é um número mínimo de diagnósticos corretos. Três dias seguidos sem cumpri-la levam o hospital à interdição.")
	linhas.append("-  Todo dia o hospital paga a manutenção. Caixa negativo significa falência.")
	linhas.append("")
	linhas.append("[b]LEITOS E INTERNAÇÃO[/b]")
	linhas.append("Algumas doenças exigem internação: o paciente ocupa um leito por alguns dias. Sem leito livre, ele é transferido e você recebe só metade da recompensa.")
	linhas.append("")
	linhas.append("[b]MELHORIAS[/b]")
	linhas.append("-  Ampliar Leitos: mais internações ao mesmo tempo.")
	linhas.append("-  Treinar Funcionários: os leitos são liberados mais cedo e cada paciente ganha mais tempo na pandemia.")
	linhas.append("-  Modernizar Terminal: cada ficha já chega com um sintoma a mais.")
	linhas.append("")
	linhas.append("[b]CRISE SANITÁRIA[/b]")
	linhas.append("Fique de olho nos boletins do primeiro dia de cada semana. Quando a crise chegar ao auge, cada paciente terá tempo limite para o diagnóstico.")
	linhas.append("")
	linhas.append("[b]CADERNO DE CASOS[/b]")
	linhas.append("Registra automaticamente os sintomas que você observou em cada doença atendida. Ele guarda só o que você já viu, nunca a lista completa.")
	return "\n".join(linhas)

func _montar_caderno() -> String:
	var linhas: PackedStringArray = []
	linhas.append("[b]Doenças já atendidas: %d de %d[/b]" % [
		GameManager.casos_catalogados.size(), GameManager.banco_de_doencas.size()
	])
	linhas.append("[i]Anotações feitas a partir dos pacientes que você atendeu.[/i]")
	linhas.append("")
	for doenca in doencas_disponiveis:
		var casos: int = GameManager.casos_registrados(doenca)
		if casos == 0:
			linhas.append("[b]%s[/b]  -  nenhum paciente atendido ainda" % doenca.nome)
			linhas.append("")
			continue
		linhas.append("[b]%s[/b]  -  %d %s" % [doenca.nome, casos, "caso" if casos == 1 else "casos"])
		linhas.append("    Sintomas observados: " + ", ".join(PackedStringArray(GameManager.sintomas_anotados(doenca))))
		if doenca.exige_internacao:
			linhas.append("    Exige internação (%d dia(s) de leito)." % GameManager.dias_de_internacao(doenca))
		linhas.append("    [i]" + doenca.descricao + "[/i]")
		linhas.append("")
	return "\n".join(linhas)

func _gerar_nome_paciente() -> String:
	return "%s %s" % [NOMES.pick_random(), SOBRENOMES.pick_random()]

func _sortear_relato_do_paciente() -> void:
	sintomas_do_paciente = paciente_atual.sintomas.duplicate()
	sintomas_do_paciente.shuffle()

	var total: int = sintomas_do_paciente.size()
	sintomas_revelados = randi_range(1, maxi(1, total - 2))
	if GameManager.terminal_modernizado:
		sintomas_revelados += 1
	sintomas_revelados = mini(sintomas_revelados, total)

	ruido_do_paciente = ""
	if randf() < CHANCE_RUIDO:
		ruido_do_paciente = RUIDOS.pick_random()
		posicao_ruido = randi_range(0, sintomas_revelados)

func _atualizar_prontuario() -> void:
	var linhas: PackedStringArray = []
	for i in range(sintomas_revelados):
		if ruido_do_paciente != "" and i == posicao_ruido:
			linhas.append("-  " + ruido_do_paciente)
		linhas.append("-  " + str(sintomas_do_paciente[i]))
	if ruido_do_paciente != "" and posicao_ruido >= sintomas_revelados:
		linhas.append("-  " + ruido_do_paciente)

	if linhas.is_empty():
		lbl_sintomas.text = "-  Paciente não relatou sintomas."
	else:
		lbl_sintomas.text = "\n".join(linhas)

	_atualizar_botao_exame()

func _atualizar_botao_exame() -> void:
	var custo: int = GameManager.CUSTO_EXAME
	if paciente_atual == null or turno_encerrado:
		btn_exame.disabled = true
		btn_exame.text = "Solicitar exame (R$ %d)" % custo
		return

	if sintomas_revelados >= sintomas_do_paciente.size():
		btn_exame.disabled = true
		btn_exame.text = "Exames concluídos"
	else:
		btn_exame.disabled = GameManager.caixa_hospital < custo
		btn_exame.text = "Solicitar exame (R$ %d)" % custo

func _ao_solicitar_exame() -> void:
	if turno_encerrado or jogo_acabou or paciente_atual == null:
		return
	if sintomas_revelados >= sintomas_do_paciente.size():
		return
	if not GameManager.cobrar_exame():
		lbl_feedback.text = "Caixa insuficiente para pedir exames."
		lbl_feedback.modulate = Color(1.0, 0.85, 0.4)
		AudioManager.tocar("erro")
		return

	sintomas_revelados += 1

	lbl_feedback.text = "Exame realizado (-R$ %d). Um novo sintoma foi registrado no prontuário." % GameManager.CUSTO_EXAME
	lbl_feedback.modulate = Color(0.75, 0.85, 1.0)
	AudioManager.tocar("clique")

	_atualizar_prontuario()
	_atualizar_hud()
	GameManager.salvar_partida()

func _montar_botoes_diagnostico() -> void:
	for filho in grid_diagnosticos.get_children():
		filho.queue_free()

	var indice: int = 1
	for doenca in doencas_disponiveis:
		var botao := Button.new()
		if indice <= 9:
			botao.text = "%d. %s" % [indice, doenca.nome]
		elif indice == 10:
			botao.text = "0. %s" % doenca.nome
		else:
			botao.text = doenca.nome
		botao.custom_minimum_size = Vector2(0, 44)
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_estilizar_botao(botao)
		botao.pressed.connect(_ao_escolher_diagnostico.bind(doenca))
		grid_diagnosticos.add_child(botao)
		indice += 1

func _ao_escolher_diagnostico(escolha: Doenca) -> void:
	if turno_encerrado or jogo_acabou or paciente_atual == null:
		return

	var real: Doenca = paciente_atual
	var vistos: Array = sintomas_do_paciente.slice(0, sintomas_revelados)
	var resultado: Dictionary = GameManager.processar_diagnostico(escolha, real, vistos)

	if jogo_acabou:
		return

	if resultado["acertou"]:
		var texto: String = "Diagnóstico correto: %s  (+R$ %d)" % [real.nome, resultado["recompensa"]]
		if resultado["internado"]:
			texto += "  -  paciente internado"
			AudioManager.tocar("acerto")
			lbl_feedback.modulate = COR_OK
		elif resultado["sem_leito"]:
			texto += "  -  sem leito livre: paciente transferido, recompensa pela metade"
			AudioManager.tocar("alerta")
			lbl_feedback.modulate = Color(1.0, 0.8, 0.4)
		else:
			AudioManager.tocar("acerto")
			lbl_feedback.modulate = COR_OK
		lbl_feedback.text = texto
	else:
		lbl_feedback.text = "Diagnóstico errado! O paciente tinha %s, mas você marcou %s.  (-R$ %d)" % [
			real.nome, escolha.nome, resultado["multa"]
		]
		lbl_feedback.modulate = COR_ALERTA
		AudioManager.tocar("erro")

	GameManager.salvar_partida()
	_atualizar_hud()
	_chamar_proximo_paciente()

func _ao_encerrar_turno() -> void:
	if turno_encerrado or jogo_acabou:
		return
	turno_encerrado = true
	btn_encerrar.disabled = true
	grid_diagnosticos.hide()
	_atualizar_botao_exame()

	GameManager.realizar_fechamento_de_caixa()

	if jogo_acabou:
		return

	_atualizar_hud()
	_ir_para_relatorio()

func _encerrar_automaticamente() -> void:
	if turno_encerrado:
		return
	btn_encerrar.disabled = true
	await get_tree().create_timer(1.5).timeout
	if not turno_encerrado and not jogo_acabou:
		btn_encerrar.disabled = false
		_ao_encerrar_turno()

func _atualizar_botao_encerrar() -> void:
	if turno_encerrado:
		return
	var cumpriu: bool = GameManager.diagnosticos_corretos_hoje >= GameManager.meta_pacientes_dia
	if cumpriu:
		btn_encerrar.text = "Encerrar Turno  (meta cumprida)  -  manutenção R$ %d" % GameManager.custo_manutencao_diaria
	else:
		btn_encerrar.text = "Encerrar Turno  -  manutenção R$ %d" % GameManager.custo_manutencao_diaria

func _ir_para_relatorio() -> void:
	get_tree().change_scene_to_file(CENA_RELATORIO)

func _ao_clicar_sair() -> void:
	if not saida_confirmando:
		saida_confirmando = true
		btn_sair.text = "Sair e salvar?"
		return
	GameManager.salvar_partida()
	get_tree().change_scene_to_file(CENA_MENU)

func _ao_acionar_game_over(_motivo: String) -> void:
	jogo_acabou = true
	turno_encerrado = true
	btn_encerrar.disabled = true
	get_tree().change_scene_to_file(CENA_GAME_OVER)
