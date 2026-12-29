extends Control
class_name Hotbar

## Sinal emitido quando o slot selecionado muda (type_id do bloco selecionado).
signal selected_changed(selected_type_id)

const InventoryScript = preload("res://scripts/inventory.gd")

## Número de slots da hotbar.
const SLOT_COUNT := 9
## Tamanho máximo de empilhamento por slot da hotbar.
const MAX_STACK := 64

## Referência ao inventário principal.
var inventory = null
## Índice do slot atualmente selecionado (0..8).
var selected_index := 0
## type_id de cada slot da hotbar (espelha parte do inventário).
var hotbar_slots := []

## Nós da cena (setados em _ready ou via editor).
var slot_buttons := []

func _ready() -> void:
	# Se não houver inventário, cria um vazio.
	if inventory == null:
		inventory = InventoryScript.new()
	# Inicializa slots da hotbar (vazios).
	hotbar_slots = []
	for i in range(SLOT_COUNT):
		hotbar_slots.append({ "type_id": "", "amount": 0 })
	_setup_ui()
	_update_visual()
	_selected_changed(selected_index)

## Cria os botões de slot da hotbar via código (fallback se não houver cena).
func _setup_ui() -> void:
	# Este método espera que slot_buttons esteja preenchido pelo editor/cena.
	# Se não houver botões, cria um container simples com 9 slots.
	if slot_buttons.size() == 0:
		var container = HBoxContainer.new()
		container.name = "hotbar_container"
		add_child(container)
		var button_group = ButtonGroup.new()
		for i in range(SLOT_COUNT):
			var btn = Button.new()
			btn.name = "slot_" + str(i)
			btn.button_group = button_group
			btn.toggle_mode = true
			btn.pressed.connect(_on_slot_pressed.bind(i))
			container.add_child(btn)
			slot_buttons.append(btn)

## Chama quando um slot é pressionado.
func _on_slot_pressed(index) -> void:
	select_slot(index)

## Seleciona um slot da hotbar.
func select_slot(index) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	selected_index = index
	# Atualiza estado pressionado dos botões.
	for i in range(slot_buttons.size()):
		if i < slot_buttons.size():
			var btn = slot_buttons[i]
			if btn != null:
				# O ButtonGroup controla o estado pressed; não define diretamente.
				pass
	_selected_changed(selected_index)

## Retorna o type_id do slot selecionado (ou "" se vazio).
func get_selected_type_id() -> String:
	if selected_index < 0 or selected_index >= hotbar_slots.size():
		return ""
	return hotbar_slots[selected_index].type_id

## Retorna a quantidade do slot selecionado.
func get_selected_amount() -> int:
	if selected_index < 0 or selected_index >= hotbar_slots.size():
		return 0
	return hotbar_slots[selected_index].amount

## Define o conteúdo de um slot da hotbar.
func set_slot(index, type_id, amount) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	hotbar_slots[index] = { "type_id": type_id, "amount": amount }
	_update_visual()

## Adiciona `amount` de `type_id` ao slot `index` da hotbar (se houver espaço).
func add_to_slot(index, type_id, amount: int) -> int:
	if index < 0 or index >= SLOT_COUNT or amount <= 0:
		return 0
	var slot = hotbar_slots[index]
	var remaining: int = amount
	if slot.type_id == type_id and slot.type_id != "":
		var space = MAX_STACK - slot.amount
		var add_here = min(remaining, space)
		slot.amount = slot.amount + add_here
		remaining = remaining - add_here
		hotbar_slots[index] = slot
	elif slot.type_id == "":
		var add_here = min(remaining, MAX_STACK)
		hotbar_slots[index] = { "type_id": type_id, "amount": add_here }
		remaining = remaining - add_here
	_update_visual()
	return amount - remaining

## Remove `amount` do slot `index` da hotbar.
func remove_from_slot(index, amount) -> int:
	if index < 0 or index >= SLOT_COUNT or amount <= 0:
		return 0
	var slot = hotbar_slots[index]
	if slot.type_id == "" or slot.amount == 0:
		return 0
	var remove_here = min(amount, slot.amount)
	slot.amount = slot.amount - remove_here
	if slot.amount == 0:
		slot.type_id = ""
	hotbar_slots[index] = slot
	_update_visual()
	return remove_here

## Atualiza o visual dos botões (texto/ícone) com base nos slots.
func _update_visual() -> void:
	for i in range(slot_buttons.size()):
		if i >= slot_buttons.size():
			break
		var btn = slot_buttons[i]
		if btn == null:
			continue
		var slot = hotbar_slots[i]
		if slot.type_id != "" and slot.amount > 0:
			btn.text = slot.type_id + " x" + str(slot.amount)
		else:
			btn.text = "vazio"

## Emite o sinal de seleção (chamado ao selecionar).
func _selected_changed(index) -> void:
	var type_id = get_selected_type_id()
	selected_changed.emit(type_id)
