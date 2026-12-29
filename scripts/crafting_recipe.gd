extends Resource
class_name CraftingRecipe

## Receita de crafting do MOACRAFT.
## inputs: { type_id: quantidade } — itens consumidos.
## outputs: { type_id: quantidade } — itens produzidos.

@export var id: String = ""
@export var name: String = "receita"
@export var inputs: Dictionary = {}
@export var outputs: Dictionary = {}

func _init(p_id: String = "", p_name: String = "", p_inputs: Dictionary = {}, p_outputs: Dictionary = {}) -> void:
	id = p_id
	name = p_name
	inputs = p_inputs
	outputs = p_outputs

## Retorna uma cópia dos dados para evitar mutação acidental do registro.
func copy():
	var c = new()
	c.id = id
	c.name = name
	c.inputs = inputs.duplicate()
	c.outputs = outputs.duplicate()
	return c
