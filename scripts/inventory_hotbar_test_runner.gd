## Testes de integração entre inventário, hotbar e colocação de blocos.
## Execute com: godot --path . -s res://scripts/inventory_hotbar_test_runner.gd
extends SceneTree

const InventoryScript = preload("res://scripts/inventory.gd")
const HotbarScene = preload("res://scenes/hotbar.tscn")
const VoxelWorldScript = preload("res://scripts/voxel_world.gd")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures := 0
	var inventory = InventoryScript.new()
	var hotbar = HotbarScene.instantiate()
	hotbar.inventory = inventory
	root.add_child(hotbar)
	var selected := {"type_id": ""}
	hotbar.selected_changed.connect(func(type_id): selected.type_id = type_id)

	if hotbar.slot_buttons.size() == 9:
		print("PASS: hotbar reutiliza os nove botões da cena")
	else:
		failures += 1
		print("FALHA: hotbar criou ou encontrou quantidade incorreta de botões")

	inventory.add("grass", 3)
	if hotbar.get_selected_type_id() == "grass" and hotbar.get_selected_amount() == 3:
		print("PASS: hotbar reflete o primeiro slot do inventário")
	else:
		failures += 1
		print("FALHA: hotbar não refletiu a adição de grama")

	inventory.add("stone", 2)
	var select_second_slot = InputEventKey.new()
	select_second_slot.keycode = KEY_2
	select_second_slot.pressed = true
	hotbar._unhandled_input(select_second_slot)
	if hotbar.get_selected_type_id() == "stone" and selected.type_id == "stone":
		print("PASS: seleção da hotbar acompanha o item selecionado")
	else:
		failures += 1
		print("FALHA: seleção não atualizou o bloco ativo")

	hotbar.remove_from_slot(1, 2)
	if hotbar.get_selected_type_id() == "" and selected.type_id == "":
		print("PASS: remoção atualiza slot e seleção")
	else:
		failures += 1
		print("FALHA: hotbar manteve item removido")

	var world = VoxelWorldScript.new()
	world._create_block_data()
	var placement_inventory = InventoryScript.new()
	placement_inventory.add("grass", 1)
	world.set_inventory(placement_inventory)
	var placed := world._place_block_at_world_cell(Vector3i.ZERO, "grass")
	if placed and world.get_block(Vector3i.ZERO) == "grass" and placement_inventory.count("grass") == 0:
		print("PASS: colocar bloco consome exatamente um item")
	else:
		failures += 1
		print("FALHA: colocação não atualizou mundo e inventário")

	placement_inventory.add("grass", 1)
	var placed_over_existing := world._place_block_at_world_cell(Vector3i.ZERO, "grass")
	placement_inventory.remove("grass", 1)
	var placed_without_item := world._place_block_at_world_cell(Vector3i(1, 0, 0), "grass")
	if not placed_over_existing and not placed_without_item and placement_inventory.count("grass") == 0:
		print("PASS: não sobrescreve blocos nem coloca sem item")
	else:
		failures += 1
		print("FALHA: validação de colocação consumiu ou colocou indevidamente")

	hotbar.free()
	world.free()
	print("RESULTADO: " + str(failures) + " falhas.")
	quit(0 if failures == 0 else 1)
