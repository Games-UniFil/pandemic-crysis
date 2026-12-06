extends Node

const CAMINHO_CONFIG: String = "user://config.cfg"
const TAXA_AMOSTRAGEM: int = 22050

var volume: float = 0.8
var tela_cheia: bool = false
var sons: Dictionary = {}
var jogadores: Array[AudioStreamPlayer] = []

func _ready() -> void:
	_carregar_config()
	aplicar_volume()
	if tela_cheia:
		aplicar_tela_cheia()

	sons = {
		"clique": _criar_som([880.0], 0.05),
		"acerto": _criar_som([523.0, 659.0, 784.0], 0.09),
		"erro": _criar_som([220.0, 165.0], 0.16, true),
		"alerta": _criar_som([660.0, 440.0, 660.0], 0.1),
		"moeda": _criar_som([988.0, 1319.0], 0.08),
		"derrota": _criar_som([392.0, 330.0, 262.0, 196.0], 0.22, true),
		"vitoria": _criar_som([523.0, 659.0, 784.0, 1047.0], 0.16),
	}

	for i in 4:
		var jogador := AudioStreamPlayer.new()
		add_child(jogador)
		jogadores.append(jogador)

func tocar(nome: String) -> void:
	if not sons.has(nome):
		return
	for jogador in jogadores:
		if not jogador.playing:
			jogador.stream = sons[nome]
			jogador.play()
			return
	jogadores[0].stream = sons[nome]
	jogadores[0].play()

func definir_volume(novo_volume: float) -> void:
	volume = clampf(novo_volume, 0.0, 1.0)
	aplicar_volume()
	salvar_config()

func definir_tela_cheia(ativa: bool) -> void:
	tela_cheia = ativa
	aplicar_tela_cheia()
	salvar_config()

func aplicar_volume() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))

func aplicar_tela_cheia() -> void:
	if tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func salvar_config() -> void:
	var config := ConfigFile.new()
	config.set_value("geral", "volume", volume)
	config.set_value("geral", "tela_cheia", tela_cheia)
	config.save(CAMINHO_CONFIG)

func _carregar_config() -> void:
	var config := ConfigFile.new()
	if config.load(CAMINHO_CONFIG) != OK:
		return
	volume = float(config.get_value("geral", "volume", 0.8))
	tela_cheia = bool(config.get_value("geral", "tela_cheia", false))

func _criar_som(notas: Array, duracao_nota: float, serrilhado: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	var amostras_por_nota: int = int(TAXA_AMOSTRAGEM * duracao_nota)
	for nota in notas:
		for i in amostras_por_nota:
			var t: float = float(i) / TAXA_AMOSTRAGEM
			var envelope: float = 1.0 - float(i) / amostras_por_nota
			var fase: float = fmod(t * float(nota), 1.0)
			var onda: float = (fase * 2.0 - 1.0) if serrilhado else sin(TAU * fase)
			var valor: int = int(clampf(onda * envelope * 0.35, -1.0, 1.0) * 32767.0)
			bytes.append(valor & 0xFF)
			bytes.append((valor >> 8) & 0xFF)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = TAXA_AMOSTRAGEM
	stream.stereo = false
	stream.data = bytes
	return stream
