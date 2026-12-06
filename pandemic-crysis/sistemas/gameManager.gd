extends Node

signal relatorio_diario_emitido(saldo, acertos, erros, cumpriu_meta)
signal game_over_acionado(motivo)

const CAMINHO_SAVE: String = "user://partida.save"

const DIFICULDADES: Array = [
	{"nome": "Fácil", "caixa": 1600, "manutencao": 0.8, "penalidade": 0.75, "tempo": 1.3},
	{"nome": "Normal", "caixa": 1200, "manutencao": 1.0, "penalidade": 1.0, "tempo": 1.0},
	{"nome": "Difícil", "caixa": 900, "manutencao": 1.2, "penalidade": 1.25, "tempo": 0.8},
]

const LEITOS_INICIAIS: int = 4
const LEITOS_POR_COMPRA: int = 2
const LIMITE_MAXIMO_LEITOS: int = 10
const NIVEL_MAXIMO_TREINO: int = 3

const CUSTO_EXAME: int = 30
const CUSTOS_LEITOS: Array = [600, 900, 1300]
const CUSTOS_TREINO: Array = [700, 1000, 1400]
const CUSTO_TERMINAL: int = 1200

const METAS_POR_SEMANA: Array = [4, 5, 6, 9]
const MANUTENCAO_POR_SEMANA: Array = [120, 180, 260, 380]
const FOLGA_POR_SEMANA: Array = [4, 4, 4, 6]
const CHANCE_CRISE_POR_SEMANA: Array = [0.0, 0.10, 0.22, 0.40]

const PENALIDADE_BASE: int = 40
const PENALIDADE_FRACAO: float = 0.8
const FATOR_SEM_LEITO: float = 0.5
const FALHAS_PARA_INTERDICAO: int = 3

const TEMPO_BASE_PACIENTE: float = 30.0
const TEMPO_POR_NIVEL_TREINO: float = 6.0

var dificuldade: int = 1

var caixa_hospital: int = 1000
var custo_manutencao_diaria: int = 120
var limite_de_leitos: int = LEITOS_INICIAIS
var nivel_treinamento: int = 0
var terminal_modernizado: bool = false
var internacoes: Array = []

var nome_doenca_crise: String = ""
var casos_catalogados: Dictionary = {}

var pacientes_atendidos_hoje: int = 0
var diagnosticos_corretos_hoje: int = 0
var erros_cometidos_hoje: int = 0
var receita_hoje: int = 0
var gasto_exames_hoje: int = 0
var multas_hoje: int = 0
var meta_pacientes_dia: int = 4
var dias_consecutivos_falhando_quota: int = 0

var acertos_totais: int = 0
var erros_totais: int = 0
var acertos_pandemia: int = 0
var erros_pandemia: int = 0
var dias_meta_cumprida: int = 0
var transferencias_sem_leito: int = 0

var motivo_game_over: String = ""
var fase_salva: String = "triagem"
var relatorio_do_dia: Dictionary = {}

var banco_de_doencas: Array[Doenca] = []

func _ready() -> void:
	carregar_banco_de_doencas()

func config_dificuldade() -> Dictionary:
	return DIFICULDADES[clampi(dificuldade, 0, DIFICULDADES.size() - 1)]

func reiniciar_jogo() -> void:
	var config: Dictionary = config_dificuldade()
	caixa_hospital = int(config["caixa"])
	limite_de_leitos = LEITOS_INICIAIS
	nivel_treinamento = 0
	terminal_modernizado = false
	internacoes = []
	casos_catalogados = {}

	pacientes_atendidos_hoje = 0
	diagnosticos_corretos_hoje = 0
	erros_cometidos_hoje = 0
	receita_hoje = 0
	gasto_exames_hoje = 0
	multas_hoje = 0
	dias_consecutivos_falhando_quota = 0

	acertos_totais = 0
	erros_totais = 0
	acertos_pandemia = 0
	erros_pandemia = 0
	dias_meta_cumprida = 0
	transferencias_sem_leito = 0

	motivo_game_over = ""
	fase_salva = "triagem"
	relatorio_do_dia = {}

	var candidatas: Array[String] = []
	for doenca in banco_de_doencas:
		if doenca.candidata_pandemia:
			candidatas.append(doenca.nome)
	nome_doenca_crise = candidatas.pick_random() if not candidatas.is_empty() else ""

	atualizar_dificuldade_da_semana(1)

func indice_da_semana(semana: int) -> int:
	return clampi(semana - 1, 0, METAS_POR_SEMANA.size() - 1)

func atualizar_dificuldade_da_semana(semana: int) -> void:
	var indice: int = indice_da_semana(semana)
	var config: Dictionary = config_dificuldade()
	meta_pacientes_dia = int(METAS_POR_SEMANA[indice])
	custo_manutencao_diaria = int(round(float(MANUTENCAO_POR_SEMANA[indice]) * float(config["manutencao"])))

func teto_de_atendimentos() -> int:
	return meta_pacientes_dia + int(FOLGA_POR_SEMANA[indice_da_semana(TimeManager.semana_atual)])

func tempo_por_paciente() -> float:
	var config: Dictionary = config_dificuldade()
	return (TEMPO_BASE_PACIENTE + TEMPO_POR_NIVEL_TREINO * nivel_treinamento) * float(config["tempo"])

func leitos_livres() -> int:
	return limite_de_leitos - internacoes.size()

func dias_de_internacao(doenca: Doenca) -> int:
	return maxi(1, doenca.dias_internacao - nivel_treinamento)

func penalidade_por_erro(doenca: Doenca) -> int:
	var config: Dictionary = config_dificuldade()
	var base: float = PENALIDADE_BASE + PENALIDADE_FRACAO * doenca.recompensa_financeira
	return int(round(base * float(config["penalidade"])))

func carregar_banco_de_doencas() -> void:
	banco_de_doencas.clear()
	var caminho_pasta: String = "res://resources/doencas/"
	var diretorio := DirAccess.open(caminho_pasta)
	if diretorio == null:
		push_error("Não foi possível acessar a pasta de doenças.")
		return
	var vistos: Array[String] = []
	var arquivos: PackedStringArray = diretorio.get_files()
	for nome_arquivo in arquivos:
		var nome: String = nome_arquivo.trim_suffix(".remap")
		if not (nome.ends_with(".tres") or nome.ends_with(".res")):
			continue
		if vistos.has(nome):
			continue
		vistos.append(nome)
		var doenca := load(caminho_pasta + nome) as Doenca
		if doenca:
			banco_de_doencas.append(doenca)
	banco_de_doencas.sort_custom(func(a: Doenca, b: Doenca) -> bool:
		if a.semana_de_aparicao != b.semana_de_aparicao:
			return a.semana_de_aparicao < b.semana_de_aparicao
		return a.nome < b.nome)
	print("Banco carregado. Doenças cadastradas: ", banco_de_doencas.size())

func doenca_por_nome(nome: String) -> Doenca:
	for doenca in banco_de_doencas:
		if doenca.nome == nome:
			return doenca
	return null

func doenca_da_crise() -> Doenca:
	return doenca_por_nome(nome_doenca_crise)

func doencas_da_semana(semana: int) -> Array[Doenca]:
	var lista: Array[Doenca] = []
	var crise: Doenca = doenca_da_crise()
	for doenca in banco_de_doencas:
		if doenca == crise:
			if semana >= 2:
				lista.append(doenca)
		elif doenca.semana_de_aparicao <= semana:
			lista.append(doenca)
	if lista.is_empty():
		lista.assign(banco_de_doencas)
	return lista

func sortear_doenca(semana: int) -> Doenca:
	var lista: Array[Doenca] = doencas_da_semana(semana)
	var crise: Doenca = doenca_da_crise()
	var chance: float = float(CHANCE_CRISE_POR_SEMANA[indice_da_semana(semana)])
	if crise != null and lista.has(crise) and randf() < chance:
		return crise
	var comuns: Array[Doenca] = []
	for doenca in lista:
		if doenca != crise:
			comuns.append(doenca)
	if comuns.is_empty():
		return lista.pick_random()
	return comuns.pick_random()

func catalogar_caso(doenca: Doenca, sintomas_vistos: Array) -> void:
	if not casos_catalogados.has(doenca.nome):
		casos_catalogados[doenca.nome] = {"casos": 0, "sintomas": []}
	var registro: Dictionary = casos_catalogados[doenca.nome]
	registro["casos"] = int(registro["casos"]) + 1
	var vistos: Array = registro["sintomas"]
	for sintoma in sintomas_vistos:
		if doenca.sintomas.has(str(sintoma)) and not vistos.has(str(sintoma)):
			vistos.append(str(sintoma))

func sintomas_anotados(doenca: Doenca) -> Array:
	if not casos_catalogados.has(doenca.nome):
		return []
	var vistos: Array = casos_catalogados[doenca.nome]["sintomas"]
	var ordenados: Array = []
	for sintoma in doenca.sintomas:
		if vistos.has(sintoma):
			ordenados.append(sintoma)
	return ordenados

func casos_registrados(doenca: Doenca) -> int:
	if not casos_catalogados.has(doenca.nome):
		return 0
	return int(casos_catalogados[doenca.nome]["casos"])

func cobrar_exame() -> bool:
	if caixa_hospital < CUSTO_EXAME:
		return false
	caixa_hospital -= CUSTO_EXAME
	gasto_exames_hoje += CUSTO_EXAME
	return true

func processar_diagnostico(doenca_selecionada: Doenca, doenca_real: Doenca, sintomas_vistos: Array = []) -> Dictionary:
	pacientes_atendidos_hoje += 1
	catalogar_caso(doenca_real, sintomas_vistos)

	var resultado: Dictionary = {
		"acertou": false,
		"recompensa": 0,
		"multa": 0,
		"internado": false,
		"sem_leito": false,
	}

	if doenca_selecionada.nome == doenca_real.nome:
		diagnosticos_corretos_hoje += 1
		acertos_totais += 1
		if TimeManager.pandemia_ativa:
			acertos_pandemia += 1

		var recompensa: int = doenca_real.recompensa_financeira
		if doenca_real.exige_internacao:
			if leitos_livres() > 0:
				internacoes.append(dias_de_internacao(doenca_real))
				resultado["internado"] = true
			else:
				recompensa = int(round(recompensa * FATOR_SEM_LEITO))
				transferencias_sem_leito += 1
				resultado["sem_leito"] = true

		caixa_hospital += recompensa
		receita_hoje += recompensa
		resultado["acertou"] = true
		resultado["recompensa"] = recompensa
	else:
		_registrar_erro(doenca_real, resultado)

	return resultado

func registrar_tempo_esgotado(doenca_real: Doenca) -> Dictionary:
	pacientes_atendidos_hoje += 1
	var resultado: Dictionary = {"acertou": false, "multa": 0}
	_registrar_erro(doenca_real, resultado)
	return resultado

func _registrar_erro(doenca_real: Doenca, resultado: Dictionary) -> void:
	var multa: int = penalidade_por_erro(doenca_real)
	erros_cometidos_hoje += 1
	erros_totais += 1
	if TimeManager.pandemia_ativa:
		erros_pandemia += 1
	caixa_hospital -= multa
	multas_hoje += multa
	resultado["multa"] = multa
	verificar_falencia()

func nivel_leitos() -> int:
	return int((limite_de_leitos - LEITOS_INICIAIS) / float(LEITOS_POR_COMPRA))

func upgrade_disponivel(tipo_upgrade: String) -> bool:
	return custo_upgrade(tipo_upgrade) >= 0

func custo_upgrade(tipo_upgrade: String) -> int:
	match tipo_upgrade:
		"ampliar_leitos":
			if limite_de_leitos >= LIMITE_MAXIMO_LEITOS:
				return -1
			return int(CUSTOS_LEITOS[nivel_leitos()])
		"treinar_funcionarios":
			if nivel_treinamento >= NIVEL_MAXIMO_TREINO:
				return -1
			return int(CUSTOS_TREINO[nivel_treinamento])
		"modernizar_terminal":
			if terminal_modernizado:
				return -1
			return CUSTO_TERMINAL
	return -1

func comprar_upgrade(tipo_upgrade: String) -> bool:
	var custo: int = custo_upgrade(tipo_upgrade)
	if custo < 0 or caixa_hospital < custo:
		return false
	caixa_hospital -= custo
	match tipo_upgrade:
		"ampliar_leitos":
			limite_de_leitos = mini(limite_de_leitos + LEITOS_POR_COMPRA, LIMITE_MAXIMO_LEITOS)
		"treinar_funcionarios":
			nivel_treinamento += 1
			for i in internacoes.size():
				internacoes[i] = maxi(1, int(internacoes[i]) - 1)
		"modernizar_terminal":
			terminal_modernizado = true
	return true

func iniciar_proximo_dia() -> void:
	TimeManager.avancar_dia()
	passar_dia_hospital()
	if TimeManager.campanha_concluida():
		get_tree().change_scene_to_file("res://Vitoria.tscn")
		return
	salvar_partida("triagem")
	get_tree().change_scene_to_file("res://Triagem.tscn")

func passar_dia_hospital() -> void:
	var restantes: Array = []
	for dias in internacoes:
		if int(dias) - 1 > 0:
			restantes.append(int(dias) - 1)
	internacoes = restantes

func verificar_falencia() -> bool:
	if caixa_hospital < 0:
		_acionar_game_over("falencia")
		return true
	return false

func _acionar_game_over(motivo: String) -> void:
	motivo_game_over = motivo
	apagar_save()
	game_over_acionado.emit(motivo)

func realizar_fechamento_de_caixa() -> void:
	caixa_hospital -= custo_manutencao_diaria

	if verificar_falencia():
		return

	var cumpriu_quota: bool = diagnosticos_corretos_hoje >= meta_pacientes_dia
	if cumpriu_quota:
		dias_consecutivos_falhando_quota = 0
		dias_meta_cumprida += 1
	else:
		dias_consecutivos_falhando_quota += 1
		if dias_consecutivos_falhando_quota >= FALHAS_PARA_INTERDICAO:
			_acionar_game_over("quota")
			return

	relatorio_do_dia = {
		"saldo": caixa_hospital,
		"pacientes": pacientes_atendidos_hoje,
		"acertos": diagnosticos_corretos_hoje,
		"erros": erros_cometidos_hoje,
		"cumpriu_meta": cumpriu_quota,
		"manutencao": custo_manutencao_diaria,
		"meta": meta_pacientes_dia,
		"falhas_seguidas": dias_consecutivos_falhando_quota,
		"receita": receita_hoje,
		"exames": gasto_exames_hoje,
		"multas": multas_hoje,
		"leitos_ocupados": internacoes.size(),
		"leitos_total": limite_de_leitos,
	}

	relatorio_diario_emitido.emit(caixa_hospital, diagnosticos_corretos_hoje, erros_cometidos_hoje, cumpriu_quota)

	pacientes_atendidos_hoje = 0
	diagnosticos_corretos_hoje = 0
	erros_cometidos_hoje = 0
	receita_hoje = 0
	gasto_exames_hoje = 0
	multas_hoje = 0

	salvar_partida("loja")

func salvar_partida(fase: String = "triagem") -> void:
	fase_salva = fase
	var dados: Dictionary = {
		"dificuldade": dificuldade,
		"fase": fase,
		"caixa_hospital": caixa_hospital,
		"limite_de_leitos": limite_de_leitos,
		"nivel_treinamento": nivel_treinamento,
		"terminal_modernizado": terminal_modernizado,
		"internacoes": internacoes,
		"nome_doenca_crise": nome_doenca_crise,
		"casos_catalogados": casos_catalogados,
		"pacientes_atendidos_hoje": pacientes_atendidos_hoje,
		"diagnosticos_corretos_hoje": diagnosticos_corretos_hoje,
		"erros_cometidos_hoje": erros_cometidos_hoje,
		"receita_hoje": receita_hoje,
		"gasto_exames_hoje": gasto_exames_hoje,
		"multas_hoje": multas_hoje,
		"dias_consecutivos_falhando_quota": dias_consecutivos_falhando_quota,
		"acertos_totais": acertos_totais,
		"erros_totais": erros_totais,
		"acertos_pandemia": acertos_pandemia,
		"erros_pandemia": erros_pandemia,
		"dias_meta_cumprida": dias_meta_cumprida,
		"transferencias_sem_leito": transferencias_sem_leito,
		"dia_atual": TimeManager.dia_atual,
		"semana_atual": TimeManager.semana_atual,
		"dias_totais_jogados": TimeManager.dias_totais_jogados,
	}

	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.WRITE)
	if arquivo == null:
		push_warning("Não foi possível gravar o save.")
		return
	arquivo.store_string(JSON.stringify(dados))
	arquivo.close()

func existe_save() -> bool:
	return FileAccess.file_exists(CAMINHO_SAVE)

func carregar_partida() -> bool:
	if not existe_save():
		return false

	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.READ)
	if arquivo == null:
		return false
	var conteudo: String = arquivo.get_as_text()
	arquivo.close()

	var dados = JSON.parse_string(conteudo)
	if typeof(dados) != TYPE_DICTIONARY:
		push_warning("Save corrompido: começando partida nova.")
		apagar_save()
		return false

	dificuldade = int(dados.get("dificuldade", 1))
	fase_salva = str(dados.get("fase", "triagem"))
	var config: Dictionary = config_dificuldade()
	caixa_hospital = int(dados.get("caixa_hospital", int(config["caixa"])))
	limite_de_leitos = int(dados.get("limite_de_leitos", LEITOS_INICIAIS))
	nivel_treinamento = int(dados.get("nivel_treinamento", 0))
	terminal_modernizado = bool(dados.get("terminal_modernizado", false))

	internacoes = []
	for dias in dados.get("internacoes", []):
		internacoes.append(int(dias))

	nome_doenca_crise = str(dados.get("nome_doenca_crise", ""))
	casos_catalogados = {}
	var salvos = dados.get("casos_catalogados", {})
	if typeof(salvos) == TYPE_DICTIONARY:
		for nome in salvos:
			var registro: Dictionary = salvos[nome]
			var sintomas: Array = []
			for sintoma in registro.get("sintomas", []):
				sintomas.append(str(sintoma))
			casos_catalogados[str(nome)] = {"casos": int(registro.get("casos", 1)), "sintomas": sintomas}

	pacientes_atendidos_hoje = int(dados.get("pacientes_atendidos_hoje", 0))
	diagnosticos_corretos_hoje = int(dados.get("diagnosticos_corretos_hoje", 0))
	erros_cometidos_hoje = int(dados.get("erros_cometidos_hoje", 0))
	receita_hoje = int(dados.get("receita_hoje", 0))
	gasto_exames_hoje = int(dados.get("gasto_exames_hoje", 0))
	multas_hoje = int(dados.get("multas_hoje", 0))
	dias_consecutivos_falhando_quota = int(dados.get("dias_consecutivos_falhando_quota", 0))

	acertos_totais = int(dados.get("acertos_totais", 0))
	erros_totais = int(dados.get("erros_totais", 0))
	acertos_pandemia = int(dados.get("acertos_pandemia", 0))
	erros_pandemia = int(dados.get("erros_pandemia", 0))
	dias_meta_cumprida = int(dados.get("dias_meta_cumprida", 0))
	transferencias_sem_leito = int(dados.get("transferencias_sem_leito", 0))

	relatorio_do_dia = {}
	motivo_game_over = ""

	TimeManager.dia_atual = int(dados.get("dia_atual", 1))
	TimeManager.semana_atual = int(dados.get("semana_atual", 1))
	TimeManager.dias_totais_jogados = int(dados.get("dias_totais_jogados", 1))
	TimeManager.pandemia_ativa = TimeManager.semana_atual >= TimeManager.SEMANA_DA_PANDEMIA

	atualizar_dificuldade_da_semana(TimeManager.semana_atual)
	return true

func apagar_save() -> void:
	if existe_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO_SAVE))
