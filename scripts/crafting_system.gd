extends Node
class_name CraftingSystem

## Sinal emitido quando uma receita é fabricada com sucesso.
signal recipe_crafted(recipe_id, outputs)
## Sinal emitido quando a fabricação falha.
signal crafting_failed(recipe_id, reason)

## Receitas registradas: id -> { name: String, inputs: Dictionary, outputs: Dictionary }.
var recipes = {}

## Registra uma receita a partir de um dicionário.
func register_recipe_dict(id: String, name: String, inputs: Dictionary, outputs: Dictionary) -> void:
	if id == "":
		push_warning("receita invalida ou sem id, ignorada")
		return
	recipes[id] = { "name": name, "inputs": inputs, "outputs": outputs }

## Registra uma receita a partir de um objeto CraftingRecipe (se disponível).
func register_recipe(recipe) -> void:
	if recipe == null:
		return
	var id = recipe.id if recipe.has("id") else ""
	var name = recipe.name if recipe.has("name") else ""
	var inputs = recipe.inputs if recipe.has("inputs") else {}
	var outputs = recipe.outputs if recipe.has("outputs") else {}
	register_recipe_dict(id, name, inputs, outputs)

## Retorna a receita pelo id, ou null se não existir.
func get_recipe(id: String):
	return recipes.get(id, null)

## Retorna todas as receitas registradas.
func get_all_recipes() -> Array:
	return recipes.values()

## Verifica se a receita pode ser fabricada com o inventário informado.
func can_craft(recipe_id: String, inventory) -> Dictionary:
	var recipe = get_recipe(recipe_id)
	if recipe == null:
		return { "ok": false, "reason": "receita invalida" }
	var inputs = recipe.inputs
	for type_id in inputs.keys():
		var need = inputs[type_id]
		if not inventory.has(type_id, need):
			var have = inventory.count(type_id)
			return { "ok": false, "reason": "faltam " + str(type_id) + " (tem " + str(have) + ", precisa " + str(need) + ")" }
	if not _outputs_fit(recipe, inventory):
		return { "ok": false, "reason": "sem espaco no inventario para as saidas" }
	return { "ok": true, "reason": "" }

## Simula consumo e saídas para validar a capacidade real do inventário.
func _outputs_fit(recipe, inventory) -> bool:
	var simulated_slots = []
	for i in range(36):
		simulated_slots.append(inventory.get_slot(i))

	var inputs = recipe.inputs
	for type_id in inputs.keys():
		var remaining = inputs[type_id]
		for i in range(simulated_slots.size()):
			var slot = simulated_slots[i]
			if slot.type_id != type_id:
				continue
			var removed = min(remaining, slot.amount)
			slot.amount -= removed
			remaining -= removed
			if slot.amount == 0:
				slot.type_id = ""
			simulated_slots[i] = slot
			if remaining == 0:
				break
		if remaining > 0:
			return false

	var outputs = recipe.outputs
	for type_id in outputs.keys():
		var remaining = outputs[type_id]
		for i in range(simulated_slots.size()):
			var slot = simulated_slots[i]
			if slot.type_id != type_id:
				continue
			var added = min(remaining, 64 - slot.amount)
			slot.amount += added
			remaining -= added
			simulated_slots[i] = slot
			if remaining == 0:
				break
		for i in range(simulated_slots.size()):
			if remaining == 0:
				break
			var slot = simulated_slots[i]
			if slot.type_id != "":
				continue
			var added = min(remaining, 64)
			simulated_slots[i] = { "type_id": type_id, "amount": added }
			remaining -= added
		if remaining > 0:
			return false
	return true

## Executa a fabricação de forma atômica.
func craft(recipe_id: String, inventory) -> Dictionary:
	var recipe = get_recipe(recipe_id)
	if recipe == null:
		return { "ok": false, "reason": "receita nao encontrada: " + recipe_id, "outputs": {} }
	var check = can_craft(recipe_id, inventory)
	if not check.ok:
		crafting_failed.emit(recipe_id, check.reason)
		return { "ok": false, "reason": check.reason, "outputs": {} }
	var inputs = recipe.inputs
	var snapshot = []
	for i in range(36):
		var slot = inventory.get_slot(i)
		snapshot.append({ "type_id": slot.type_id, "amount": slot.amount })
	for type_id in inputs.keys():
		var need = inputs[type_id]
		var removed = inventory.remove(type_id, need)
		if removed < need:
			_restore_snapshot(inventory, snapshot)
			crafting_failed.emit(recipe_id, "falha ao consumir ingredientes")
			return { "ok": false, "reason": "falha ao consumir ingredientes", "outputs": {} }
	var outputs = {}
	var recipe_outputs = recipe.outputs
	for type_id in recipe_outputs.keys():
		var amount = recipe_outputs[type_id]
		# inventory.add retorna a quantidade efetivamente adicionada.
		var added = inventory.add(type_id, amount)
		if added < amount:
			_restore_snapshot(inventory, snapshot)
			crafting_failed.emit(recipe_id, "sem espaco para saidas")
			return { "ok": false, "reason": "sem espaco para saidas", "outputs": {} }
		outputs[type_id] = amount
	recipe_crafted.emit(recipe_id, outputs)
	return { "ok": true, "reason": "", "outputs": outputs }

## Restaura um snapshot de slots no inventário (rollback).
func _restore_snapshot(inventory, snapshot) -> void:
	inventory.clear()
	for slot in snapshot:
		if slot.type_id != "" and slot.amount > 0:
			inventory.add(slot.type_id, slot.amount)
