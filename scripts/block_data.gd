extends Resource
class_name BlockData

## Dados de um tipo de bloco do MOACRAFT.
## Mantém a identidade própria do projeto: sem copiar nomes/texturas de outros jogos.

@export var type_id: String = ""
@export var name: String = "bloco"
@export var albedo_color: Color = Color(0.5, 0.5, 0.5)
@export var opaque: bool = true
@export var solid: bool = true

func _init(p_type_id: String = "", p_name: String = "", p_color: Color = Color(0.5, 0.5, 0.5), p_opaque: bool = true, p_solid: bool = true) -> void:
	type_id = p_type_id
	name = p_name
	albedo_color = p_color
	opaque = p_opaque
	solid = p_solid

## Retorna uma cópia dos dados para evitar mutação acidental do registro.
func copy() -> BlockData:
	var c := BlockData.new(type_id, name, albedo_color, opaque, solid)
	return c
