extends Resource
class_name ItemData

## Dados de um item do MOACRAFT (bloco solto, recurso, ferramenta, etc.).
## Usado pelo inventário e pelo sistema de crafting.

@export var type_id: String = ""
@export var name: String = "item"
@export var max_stack: int = 64
@export var albedo_color: Color = Color(0.5, 0.5, 0.5)

func _init(p_type_id: String = "", p_name: String = "", p_max_stack: int = 64, p_color: Color = Color(0.5, 0.5, 0.5)) -> void:
	type_id = p_type_id
	name = p_name
	max_stack = p_max_stack
	albedo_color = p_color

## Retorna uma cópia dos dados para evitar mutação acidental do registro.
func copy():
	var c = new()
	c.type_id = type_id
	c.name = name
	c.max_stack = max_stack
	c.albedo_color = albedo_color
	return c
