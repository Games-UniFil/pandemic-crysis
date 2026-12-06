extends Control

@onready var btn_leitos: Button = %AmpliarLeitosButton
@onready var btn_treinamento: Button = %TreinarFuncionariosButton
@onready var btn_terminal: Button = %ModernizarTerminalButton

func _ready() -> void:
	for botao: Button in [btn_leitos, btn_treinamento, btn_terminal]:
		botao.add_theme_color_override("font_disabled_color", Color(0.6, 0.62, 0.66))
	_atualizar_tela()

func _atualizar_tela() -> void:
	%Saldo.text = "SALDO: R$ %d     |     LEITOS OCUPADOS: %d / %d" % [
		GameManager.caixa_hospital,
		GameManager.internacoes.size(),
		GameManager.limite_de_leitos
	]

	var custo_leitos: int = GameManager.custo_upgrade("ampliar_leitos")
	if custo_leitos < 0:
		btn_leitos.text = "Ampliar Leitos\ncapacidade máxima atingida (%d leitos)" % GameManager.limite_de_leitos
		btn_leitos.disabled = true
	else:
		btn_leitos.text = "Ampliar Leitos (R$ %d)\nde %d para %d leitos: mais internações ao mesmo tempo" % [
			custo_leitos,
			GameManager.limite_de_leitos,
			GameManager.limite_de_leitos + GameManager.LEITOS_POR_COMPRA
		]
		btn_leitos.disabled = GameManager.caixa_hospital < custo_leitos

	var custo_treino: int = GameManager.custo_upgrade("treinar_funcionarios")
	if custo_treino < 0:
		btn_treinamento.text = "Treinar Funcionários\nequipe no nível máximo (%d de %d)" % [
			GameManager.nivel_treinamento, GameManager.NIVEL_MAXIMO_TREINO
		]
		btn_treinamento.disabled = true
	else:
		btn_treinamento.text = "Treinar Funcionários - nível %d de %d (R$ %d)\nleitos liberam 1 dia antes  |  +%d s por paciente na pandemia" % [
			GameManager.nivel_treinamento + 1,
			GameManager.NIVEL_MAXIMO_TREINO,
			custo_treino,
			int(GameManager.TEMPO_POR_NIVEL_TREINO)
		]
		btn_treinamento.disabled = GameManager.caixa_hospital < custo_treino

	if GameManager.terminal_modernizado:
		btn_terminal.text = "Terminal Modernizado\njá adquirido"
		btn_terminal.disabled = true
	else:
		btn_terminal.text = "Modernizar Terminal (R$ %d)\nrevela 1 sintoma a mais em cada ficha" % GameManager.CUSTO_TERMINAL
		btn_terminal.disabled = GameManager.caixa_hospital < GameManager.CUSTO_TERMINAL

func _comprar(tipo: String) -> void:
	if GameManager.comprar_upgrade(tipo):
		AudioManager.tocar("moeda")
		GameManager.salvar_partida("loja")
		_atualizar_tela()
	else:
		AudioManager.tocar("erro")

func _on_ampliar_leitos_button_pressed() -> void:
	_comprar("ampliar_leitos")

func _on_treinar_funcionarios_button_pressed() -> void:
	_comprar("treinar_funcionarios")

func _on_modernizar_terminal_button_pressed() -> void:
	_comprar("modernizar_terminal")

func _on_proximo_dia_pressed() -> void:
	AudioManager.tocar("clique")
	GameManager.iniciar_proximo_dia()
