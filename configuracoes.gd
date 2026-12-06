extends Control

func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.0627451, 0.078431375, 0.105882354, 1)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.custom_minimum_size = Vector2(520, 0)
	coluna.add_theme_constant_override("separation", 20)
	centro.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "CONFIGURAÇÕES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 40)
	coluna.add_child(titulo)

	var rotulo_volume := Label.new()
	rotulo_volume.add_theme_font_size_override("font_size", 20)
	coluna.add_child(rotulo_volume)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = AudioManager.volume
	slider.custom_minimum_size = Vector2(0, 28)
	coluna.add_child(slider)
	rotulo_volume.text = "Volume: %d%%" % int(round(slider.value * 100.0))
	slider.value_changed.connect(func(valor: float) -> void:
		AudioManager.definir_volume(valor)
		rotulo_volume.text = "Volume: %d%%" % int(round(valor * 100.0))
		AudioManager.tocar("clique"))

	var tela_cheia := CheckButton.new()
	tela_cheia.text = "Tela cheia"
	tela_cheia.button_pressed = AudioManager.tela_cheia
	tela_cheia.add_theme_font_size_override("font_size", 20)
	tela_cheia.toggled.connect(func(ativa: bool) -> void:
		AudioManager.definir_tela_cheia(ativa))
	coluna.add_child(tela_cheia)

	var controles := Label.new()
	controles.text = "Atalhos na triagem:  1 a 9 e 0 = diagnóstico  |  E = exame  |  M = manual  |  Enter = encerrar turno"
	controles.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controles.modulate = Color(0.7, 0.75, 0.8)
	coluna.add_child(controles)

	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size = Vector2(0, 52)
	voltar.add_theme_font_size_override("font_size", 18)
	voltar.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://menu_principal.tscn"))
	coluna.add_child(voltar)
