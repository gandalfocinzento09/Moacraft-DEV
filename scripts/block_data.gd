extends Resource
class_name BlockData

## Dados de um tipo de bloco do MOACRAFT.
## Mantém a identidade própria do projeto: sem copiar nomes/texturas de outros jogos.

@export var type_id: String = ""
@export var name: String = "bloco"
@export var albedo_color: Color = Color(0.5, 0.5, 0.5)
@export var opaque: bool = true
@export var solid: bool = true
## Dureza do bloco (0 = ar, 1 = terra, 2 = pedra, etc.). Uma ferramenta com
## dureza >= bloco.mining_times[tool_id] miner eficientemente.
@export var hardness: float = 1.0
## type_id do item que dropa quando este bloco é quebrado (vazio = nada dropa).
@export var drop_type_id: String = ""
## Tempo de mineração por ferramenta: { tool_id: segundos }.
@export var mining_times: Dictionary = {}
## Tempo de mineração sem nenhuma ferramenta (segundos).
@export var mining_time_without_tool: float = 5.0

func _init(p_type_id: String = "", p_name: String = "", p_color: Color = Color(0.5, 0.5, 0.5), p_opaque: bool = true, p_solid: bool = true, p_hardness: float = 1.0, p_drop_type_id: String = "", p_mining_times: Dictionary = {}, p_mining_time_without_tool: float = 5.0) -> void:
	type_id = p_type_id
	name = p_name
	albedo_color = p_color
	opaque = p_opaque
	solid = p_solid
	hardness = p_hardness
	drop_type_id = p_drop_type_id
	mining_times = p_mining_times
	mining_time_without_tool = p_mining_time_without_tool

## Retorna o tempo de mineração (segundos) para a tool_id informada, ou o tempo sem ferramenta.
func mining_time_for_tool(tool_id: String) -> float:
	if tool_id != "" and mining_times.has(tool_id):
		return mining_times.get(tool_id, mining_time_without_tool)
	return mining_time_without_tool

## Retorna uma cópia dos dados para evitar mutação acidental do registro.
func copy():
	var c = new()
	c.type_id = type_id
	c.name = name
	c.albedo_color = albedo_color
	c.opaque = opaque
	c.solid = solid
	c.hardness = hardness
	c.drop_type_id = drop_type_id
	c.mining_times = mining_times.duplicate()
	c.mining_time_without_tool = mining_time_without_tool
	return c
