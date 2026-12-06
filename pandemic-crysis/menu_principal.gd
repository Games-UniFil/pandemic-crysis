extends Control

const CENA_DIFICULDADE: String = "res://selecao_dificuldade.tscn"
const CENA_CONFIGURACOES: String = "res://configuracoes.tscn"

@onready var btn_continuar: Button = $ColorRect/Continuar

func _ready() -> void:
	btn_continuar.visible = GameManager.existe_save()
	_criar_botao_configuracoes()

func _criar_botao_configuracoes() -> void:
	var botao := Button.new()
	botao.text = "Configurações"
	botao.position = Vector2(940, 590)
	botao.size = Vector2(190, 44)
	botao.pressed.connect(_on_configuracoes_pressed)
	$ColorRect.add_child(botao)

func _on_button_pressed() -> void:
	AudioManager.tocar("clique")
	get_tree().change_scene_to_file(CENA_DIFICULDADE)

func _on_continuar_pressed() -> void:
	AudioManager.tocar("clique")
	if GameManager.carregar_partida():
		if GameManager.fase_salva == "loja":
			get_tree().change_scene_to_file("res://LojaDeUpgrades.tscn")
		else:
			get_tree().change_scene_to_file("res://Triagem.tscn")
	else:
		btn_continuar.visible = false

func _on_configuracoes_pressed() -> void:
	AudioManager.tocar("clique")
	get_tree().change_scene_to_file(CENA_CONFIGURACOES)

func _on_sair_pressed() -> void:
	get_tree().quit()
