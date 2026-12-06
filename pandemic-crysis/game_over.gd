extends Control

@onready var rotulo: Label = $ColorRect/Label

func _ready() -> void:
	var linhas: PackedStringArray = []
	if GameManager.motivo_game_over == "quota":
		linhas.append("GAME OVER - Hospital Interditado!")
		linhas.append("Três dias seguidos sem cumprir a meta de diagnósticos.")
	else:
		linhas.append("GAME OVER - O Hospital Faliu!")
		linhas.append("O caixa ficou negativo.")
	linhas.append("")
	linhas.append("Dia %d de %d  |  Diagnósticos corretos: %d" % [
		TimeManager.dias_totais_jogados, TimeManager.LIMITE_DIAS_TOTAIS, GameManager.acertos_totais
	])

	rotulo.text = "\n".join(linhas)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", 26)
	AudioManager.tocar("derrota")

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://menu_principal.tscn")
