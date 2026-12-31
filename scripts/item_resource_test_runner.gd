extends SceneTree

const ItemDataScript = preload("res://scripts/item_data.gd")

## Confere o carregamento real dos cinco itens serializados no Godot 4.2.
## Roda com: godot --headless --path . -s res://scripts/item_resource_test_runner.gd
## Caminhos após -- são casos extras para testar recursos inválidos.
func _initialize() -> void:
	call_deferred("_run_suite")

func _run_suite() -> void:
	var cases: Array[Dictionary] = [
		{ "path": "res://resources/items/item_stone.tres", "id": "stone", "name": "Pedra", "color": Color(0.42, 0.44, 0.47) },
		{ "path": "res://resources/items/item_stone_brick.tres", "id": "stone_brick", "name": "Tijolo de Pedra", "color": Color(0.50, 0.50, 0.50) },
		{ "path": "res://resources/items/item_stone_paver.tres", "id": "stone_paver", "name": "Pavimento de Pedra", "color": Color(0.55, 0.55, 0.55) },
		{ "path": "res://resources/items/item_wood.tres", "id": "wood", "name": "Madeira", "color": Color(0.55, 0.35, 0.20) },
		{ "path": "res://resources/items/item_wood_block.tres", "id": "wood_block", "name": "Bloco de Madeira", "color": Color(0.65, 0.45, 0.25) },
	]
	for path in OS.get_cmdline_user_args():
		cases.append({ "path": path, "id": "" })

	var failed := 0
	for test_case in cases:
		var path: String = test_case.path
		var item = load(path)
		if item == null:
			failed += 1
			print("FALHA: %s (nao carregou)" % path)
			continue
		if item.get_script() != ItemDataScript:
			failed += 1
			print("FALHA: %s (nao e ItemData)" % path)
			continue
		if not test_case.id.is_empty() and (item.type_id != test_case.id or item.name != test_case.name or item.max_stack != 64 or item.albedo_color != test_case.color):
			failed += 1
			print("FALHA: %s (campos serializados divergentes: id=%s, nome=%s, pilha=%d, cor=%s)" % [path, item.type_id, item.name, item.max_stack, item.albedo_color])
			continue
		print("PASS: %s" % path)
	print("RESULTADO: %d/%d itens carregados e conferidos, %d falhas." % [cases.size() - failed, cases.size(), failed])
	quit(0 if failed == 0 else 1)
