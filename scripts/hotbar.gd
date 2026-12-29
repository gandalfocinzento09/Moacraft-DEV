extends Control
class_name Hotbar

## Sinal emitido quando o slot selecionado muda (type_id do bloco selecionado).
signal selected_changed(selected_type_id)

const InventoryScript = preload("res://scripts/inventory.gd")

## Número de slots da hotbar.
const SLOT_COUNT := 9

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
	_setup_ui()
	inventory.changed.connect(_on_inventory_changed)
	_refresh_slots()
	select_slot(selected_index)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			select_slot(event.keycode - KEY_1)

## Cria os botões de slot da hotbar via código (fallback se não houver cena).
func _setup_ui() -> void:
	var container = get_node_or_null("HBoxContainer") as HBoxContainer
	if container == null:
		container = HBoxContainer.new()
		container.name = "hotbar_container"
		add_child(container)
	var button_group = ButtonGroup.new()
	slot_buttons.clear()
	for i in range(SLOT_COUNT):
		var btn = container.get_node_or_null("slot_" + str(i)) as Button
		if btn == null:
			btn = Button.new()
			btn.name = "slot_" + str(i)
			btn.toggle_mode = true
			container.add_child(btn)
		btn.button_group = button_group
		btn.pressed.connect(_on_slot_pressed.bind(i))
		slot_buttons.append(btn)

## Chama quando um slot é pressionado.
func _on_slot_pressed(index) -> void:
	select_slot(index)

## Seleciona um slot da hotbar.
func select_slot(index) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	selected_index = index
	for i in range(slot_buttons.size()):
		slot_buttons[i].button_pressed = i == selected_index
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
	inventory.set_slot(index, type_id, amount)

## Adiciona `amount` de `type_id` ao slot `index` da hotbar (se houver espaço).
func add_to_slot(index, type_id, amount: int) -> int:
	if index < 0 or index >= SLOT_COUNT:
		return 0
	return inventory.add_to_slot(index, type_id, amount)

## Remove `amount` do slot `index` da hotbar.
func remove_from_slot(index, amount) -> int:
	if index < 0 or index >= SLOT_COUNT:
		return 0
	return inventory.remove_from_slot(index, amount)

func _on_inventory_changed() -> void:
	_refresh_slots()
	_selected_changed(selected_index)

func _refresh_slots() -> void:
	hotbar_slots.clear()
	for i in range(SLOT_COUNT):
		hotbar_slots.append(inventory.get_slot(i))
	_update_visual()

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
