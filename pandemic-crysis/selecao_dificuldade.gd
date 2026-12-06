extends Control

const DESCRICOES: Array[String] = [
	"Mais caixa, contas menores e mais tempo por paciente.",
	"A experiência pensada pela equipe.",
	"Pouco caixa, contas altas, multas pesadas e pouco tempo.",
]

func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.0627451, 0.078431375, 0.105882354, 1)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size = Vector2(620, 0)
	coluna.add_theme_constant_override("separation", 16)
	centro.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "SELECIONE A DIFICULDADE"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 40)
	coluna.add_child(titulo)

	for i in GameManager.DIFICULDADES.size():
		var config: Dictionary = GameManager.DIFICULDADES[i]
		var botao := Button.new()
		botao.text = "%s\n%s" % [config["nome"], DESCRICOES[i]]
		botao.custom_minimum_size = Vector2(0, 84)
		botao.add_theme_font_size_override("font_size", 20)
		botao.pressed.connect(_ao_escolher.bind(i))
		coluna.add_child(botao)

	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size = Vector2(0, 52)
	voltar.add_theme_font_size_override("font_size", 18)
	voltar.pressed.connect(_ao_voltar)
	coluna.add_child(voltar)

func _ao_escolher(indice: int) -> void:
	AudioManager.tocar("clique")
	GameManager.dificuldade = indice
	GameManager.apagar_save()
	GameManager.reiniciar_jogo()
	TimeManager.reiniciar_tempo()
	get_tree().change_scene_to_file("res://Triagem.tscn")

func _ao_voltar() -> void:
	get_tree().change_scene_to_file("res://menu_principal.tscn")
