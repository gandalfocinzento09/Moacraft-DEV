extends Resource
class_name Inventory

## Número de slots do inventário.
const SLOT_COUNT: int = 36

## Estrutura de um slot: { type_id: String, amount: int }.
var slots: Array[Dictionary] = []

func _init() -> void:
	for _ in range(SLOT_COUNT):
		slots.append({ "type_id": "", "amount": 0 })

## Retorna uma cópia rasa do slot (evita mutação externa acidental).
func get_slot(index: int) -> Dictionary:
	if index < 0 or index >= SLOT_COUNT:
		return { "type_id": "", "amount": 0 }
	return slots[index].duplicate()

## Retorna a quantidade de um type_id em todo o inventário.
func count(type_id: String) -> int:
	var total: int = 0
	for slot in slots:
		if slot.type_id == type_id:
			total += slot.amount
	return total

## Adiciona `amount` unidades de `type_id` ao inventário. Retorna a quantidade efetivamente adicionada.
func add(type_id: String, amount: int) -> int:
	if type_id == "" or amount <= 0:
		return 0
	var remaining := amount
	# Primeiro empilha em slots existentes do mesmo tipo.
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i].type_id == type_id:
			var space := 64 - slots[i].amount
			if space > 0:
				var add_here := min(remaining, space)
				slots[i].amount += add_here
				remaining -= add_here
	# Depois preenche slots vazios.
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i].type_id == "":
			var add_here := min(remaining, 64)
			slots[i].type_id = type_id
			slots[i].amount = add_here
			remaining -= add_here
	return amount - remaining

## Remove `amount` unidades de `type_id`. Retorna a quantidade efetivamente removida.
func remove(type_id: String, amount: int) -> int:
	if type_id == "" or amount <= 0:
		return 0
	var remaining := amount
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i].type_id == type_id and slots[i].amount > 0:
			var remove_here := min(remaining, slots[i].amount)
			slots[i].amount -= remove_here
			remaining -= remove_here
			if slots[i].amount == 0:
				slots[i].type_id = ""
	return amount - remaining

## Retorna true se há pelo menos `amount` de `type_id`.
func has(type_id: String, amount: int) -> bool:
	return count(type_id) >= amount

## Limpa todos os slots.
func clear() -> void:
	for i in range(SLOT_COUNT):
		slots[i] = { "type_id": "", "amount": 0 }
