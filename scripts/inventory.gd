extends Resource
class_name Inventory

## Número de slots do inventário.
const SLOT_COUNT := 36

## Estrutura de um slot: { type_id: String, amount: int }.
var slots := []

func _init() -> void:
	slots = []
	for i in range(SLOT_COUNT):
		slots.append({ "type_id": "", "amount": 0 })

## Retorna uma cópia rasa do slot (evita mutação externa acidental).
func get_slot(index):
	if index < 0 or index >= SLOT_COUNT:
		return { "type_id": "", "amount": 0 }
	return slots[index].duplicate()

## Retorna a quantidade de um type_id em todo o inventário.
func count(type_id) -> int:
	var total: int = 0
	for slot in slots:
		if slot.type_id == type_id:
			total = total + slot.amount
	return total

## Adiciona `amount` unidades de `type_id` ao inventário. Retorna a quantidade efetivamente adicionada.
func add(type_id, amount: int) -> int:
	if type_id == "" or amount <= 0:
		return 0
	var remaining: int = amount
	# Primeiro empilha em slots existentes do mesmo tipo.
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i].type_id == type_id:
			var space: int = 64 - slots[i].amount
			if space > 0:
				var add_here: int = min(remaining, space)
				slots[i].amount = slots[i].amount + add_here
				remaining = remaining - add_here
	# Depois preenche slots vazios.
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i].type_id == "":
			var add_here: int = min(remaining, 64)
			slots[i].type_id = type_id
			slots[i].amount = add_here
			remaining = remaining - add_here
	var added := amount - remaining
	if added > 0:
		emit_changed()
	return added

## Remove `amount` unidades de `type_id`. Retorna a quantidade efetivamente removida.
func remove(type_id, amount: int) -> int:
	if type_id == "" or amount <= 0:
		return 0
	var remaining: int = amount
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i].type_id == type_id and slots[i].amount > 0:
			var remove_here: int = min(remaining, slots[i].amount)
			slots[i].amount = slots[i].amount - remove_here
			remaining = remaining - remove_here
			if slots[i].amount == 0:
				slots[i].type_id = ""
	var removed := amount - remaining
	if removed > 0:
		emit_changed()
	return removed

## Define o conteúdo de um slot específico.
func set_slot(index: int, type_id: String, amount: int) -> bool:
	if index < 0 or index >= SLOT_COUNT or amount < 0 or amount > 64:
		return false
	if type_id == "" and amount > 0:
		return false
	if amount == 0:
		type_id = ""
	slots[index] = { "type_id": type_id, "amount": amount }
	emit_changed()
	return true

## Adiciona itens diretamente a um slot, sem distribuir o excedente.
func add_to_slot(index: int, type_id: String, amount: int) -> int:
	if index < 0 or index >= SLOT_COUNT or type_id == "" or amount <= 0:
		return 0
	var slot = slots[index]
	if slot.type_id != "" and slot.type_id != type_id:
		return 0
	var added: int = mini(amount, 64 - slot.amount)
	if added <= 0:
		return 0
	slot.type_id = type_id
	slot.amount += added
	slots[index] = slot
	emit_changed()
	return added

## Remove itens diretamente de um slot.
func remove_from_slot(index: int, amount: int) -> int:
	if index < 0 or index >= SLOT_COUNT or amount <= 0:
		return 0
	var slot = slots[index]
	if slot.type_id == "" or slot.amount <= 0:
		return 0
	var removed: int = mini(amount, slot.amount)
	slot.amount -= removed
	if slot.amount == 0:
		slot.type_id = ""
	slots[index] = slot
	emit_changed()
	return removed

## Retorna true se há pelo menos `amount` de `type_id`.
func has(type_id, amount: int) -> bool:
	return count(type_id) >= amount

## Limpa todos os slots.
func clear() -> void:
	for i in range(SLOT_COUNT):
		slots[i] = { "type_id": "", "amount": 0 }
	emit_changed()
