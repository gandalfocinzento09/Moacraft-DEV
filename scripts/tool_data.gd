extends Resource
class_name ToolData

## Dados de uma ferramenta de mineração do MOACRAFT.
## Mantém a identidade própria do projeto: nomes próprios, sem copiar outros jogos.

@export var type_id: String = ""
@export var name: String = "ferramenta"
@export var tool_type: String = "none"  # "pickaxe", "axe", "hoe" ou "none"
@export var hardness: float = 1.0  # dureza máxima que esta ferramenta miner com eficiência
@export var albedo_color: Color = Color(0.5, 0.5, 0.5)

func _init(p_type_id: String = "", p_name: String = "", p_tool_type: String = "none", p_hardness: float = 1.0, p_color: Color = Color(0.5, 0.5, 0.5)) -> void:
	type_id = p_type_id
	name = p_name
	tool_type = p_tool_type
	hardness = p_hardness
	albedo_color = p_color

## Retorna uma cópia dos dados para evitar mutação acidental do registro.
func copy():
	var c = new()
	c.type_id = type_id
	c.name = name
	c.tool_type = tool_type
	c.hardness = hardness
	c.albedo_color = albedo_color
	return c
