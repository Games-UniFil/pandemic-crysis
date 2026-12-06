extends Resource
class_name Doenca

@export var nome: String
@export var sintomas: Array[String]
@export var recompensa_financeira: int
@export var semana_de_aparicao: int
@export var exige_internacao: bool = false
@export var dias_internacao: int = 0
@export var candidata_pandemia: bool = false
@export_multiline var descricao: String = ""
