extends SceneTree

const InventoryScript = preload("res://scripts/inventory.gd")
const CraftingSystemScript = preload("res://scripts/crafting_system.gd")

## Runner de testes headless para o sistema de crafting (Godot 4.2).
## Roda com: godot --headless --path . -s res://scripts/crafting_test_runner.gd

func _initialize() -> void:
	call_deferred("_run_suite")

func _run_suite() -> void:
	var failed = _run_tests()
	quit(0 if failed == 0 else 1)

func _run_tests() -> int:
	var passed := 0
	var failed := 0
	var inventory = InventoryScript.new()
	var system = CraftingSystemScript.new()

	# Registra receitas.
	system.call("register_recipe_dict", "stone_brick", "Tijolo de Pedra", { "stone": 4 }, { "stone_brick": 1 })
	system.call("register_recipe_dict", "wood_block", "Bloco de Madeira", { "wood": 4 }, { "wood_block": 1 })
	system.call("register_recipe_dict", "stone_paver", "Pavimento de Pedra", { "stone": 1, "wood": 1 }, { "stone_paver": 1 })

	# Teste 1: fabricar tijolo de pedra com 4 pedras -> ok.
	inventory.clear()
	inventory.add("stone", 4)
	var r = system.craft("stone_brick", inventory)
	if r.ok and r.outputs.has("stone_brick") and r.outputs.stone_brick == 1 and inventory.count("stone") == 0 and inventory.count("stone_brick") == 1:
		passed = passed + 1
		print("TESTE 1 PASS: tijolo de pedra fabricado (4 pedra -> 1 tijolo)")
	else:
		failed = failed + 1
		print("TESTE 1 FALHA: " + r.reason)

	# Teste 2: ingredientes insuficientes (3 pedras) -> falha, nada consumido.
	inventory.clear()
	inventory.add("stone", 3)
	r = system.craft("stone_brick", inventory)
	if not r.ok and inventory.count("stone") == 3:
		passed = passed + 1
		print("TESTE 2 PASS: ingredientes insuficientes nao consomem nada")
	else:
		failed = failed + 1
		print("TESTE 2 FALHA: consumiu ou aceitou com poucos ingredientes")

	# Teste 3: sem espaco de saida -> falha atomica com rollback (estoque preservado).
	inventory.clear()
	inventory.add("stone", 5)
	for i in range(35):
		inventory.add("filler_" + str(i), 64)
	r = system.craft("stone_brick", inventory)
	if not r.ok and inventory.count("stone") == 5:
		passed = passed + 1
		print("TESTE 3 PASS: sem espaco de saida falha com rollback (estoque preservado)")
	else:
		failed = failed + 1
		print("TESTE 3 FALHA: rollback nao preservou estoque ou aceitou indevidamente")

	# Teste 4: receita mista pedra+madeira (pavimento) -> ok.
	inventory.clear()
	inventory.add("stone", 1)
	inventory.add("wood", 1)
	r = system.craft("stone_paver", inventory)
	if r.ok and r.outputs.has("stone_paver") and inventory.count("stone") == 0 and inventory.count("wood") == 0 and inventory.count("stone_paver") == 1:
		passed = passed + 1
		print("TESTE 4 PASS: receita mista pedra+madeira fabricada")
	else:
		failed = failed + 1
		print("TESTE 4 FALHA: " + r.reason)

	# Teste 5: receita desconhecida -> falha com motivo.
	r = system.craft("receita_inexistente", inventory)
	if not r.ok:
		passed = passed + 1
		print("TESTE 5 PASS: receita desconhecida falha com motivo")
	else:
		failed = failed + 1
		print("TESTE 5 FALHA: aceitou receita inexistente")

	# Teste 6: can_craft sem consumir (verifica prévia).
	inventory.clear()
	inventory.add("stone", 4)
	var check = system.can_craft("stone_brick", inventory)
	if check.ok and inventory.count("stone") == 4:
		passed = passed + 1
		print("TESTE 6 PASS: can_craft nao consome nada")
	else:
		failed = failed + 1
		print("TESTE 6 FALHA: can_craft consumiu ou recusou indevidamente")

	# Teste 7: bloco de madeira (4 madeira -> 1 bloco).
	inventory.clear()
	inventory.add("wood", 4)
	r = system.craft("wood_block", inventory)
	if r.ok and r.outputs.has("wood_block") and r.outputs.wood_block == 1 and inventory.count("wood") == 0 and inventory.count("wood_block") == 1:
		passed = passed + 1
		print("TESTE 7 PASS: bloco de madeira fabricado (4 madeira -> 1 bloco)")
	else:
		failed = failed + 1
		print("TESTE 7 FALHA: " + r.reason)

	# Teste 8: fabricação múltipla consome corretamente.
	inventory.clear()
	inventory.add("stone", 8)
	system.craft("stone_brick", inventory)
	system.craft("stone_brick", inventory)
	if inventory.count("stone_brick") == 2 and inventory.count("stone") == 0:
		passed = passed + 1
		print("TESTE 8 PASS: fabricacao múltipla consome corretamente")
	else:
		failed = failed + 1
		print("TESTE 8 FALHA: fabricacao múltipla incorreta")

	# Teste 9: pilha de 64 consome 4 corretamente.
	inventory.clear()
	inventory.add("stone", 64)
	r = system.craft("stone_brick", inventory)
	if r.ok and inventory.count("stone") == 60:
		passed = passed + 1
		print("TESTE 9 PASS: pilha de 64 consome 4 corretamente")
	else:
		failed = failed + 1
		print("TESTE 9 FALHA: " + r.reason)

	# Teste 10: 1 pedra insuficiente nao consome.
	inventory.clear()
	inventory.add("stone", 1)
	r = system.craft("stone_brick", inventory)
	if not r.ok and inventory.count("stone") == 1:
		passed = passed + 1
		print("TESTE 10 PASS: 1 pedra insuficiente nao consome")
	else:
		failed = failed + 1
		print("TESTE 10 FALHA: " + r.reason)

	# Teste 11: madeira 64 consome 4 e cria 1 bloco.
	inventory.clear()
	inventory.add("wood", 64)
	r = system.craft("wood_block", inventory)
	if r.ok and inventory.count("wood") == 60 and inventory.count("wood_block") == 1:
		passed = passed + 1
		print("TESTE 11 PASS: madeira 64 consome 4 e cria 1 bloco")
	else:
		failed = failed + 1
		print("TESTE 11 FALHA: " + r.reason)

	# Teste 12: pavimento consome 1+1 e preserva o restante.
	inventory.clear()
	inventory.add("stone", 4)
	inventory.add("wood", 4)
	r = system.craft("stone_paver", inventory)
	if r.ok and inventory.count("stone") == 3 and inventory.count("wood") == 3 and inventory.count("stone_paver") == 1:
		passed = passed + 1
		print("TESTE 12 PASS: pavimento consome 1+1 e preserva o restante")
	else:
		failed = failed + 1
		print("TESTE 12 FALHA: " + r.reason)

	# Teste 13: item que nao e ingrediente nao e consumido.
	inventory.clear()
	inventory.add("stone_brick", 64)
	r = system.craft("stone_brick", inventory)
	if not r.ok and inventory.count("stone_brick") == 64:
		passed = passed + 1
		print("TESTE 13 PASS: item que nao e ingrediente nao e consumido")
	else:
		failed = failed + 1
		print("TESTE 13 FALHA: " + r.reason)

	# Teste 14: 5 pedras consome 4 sobra 1.
	inventory.clear()
	inventory.add("stone", 5)
	r = system.craft("stone_brick", inventory)
	if r.ok and inventory.count("stone") == 1:
		passed = passed + 1
		print("TESTE 14 PASS: 5 pedras consome 4 sobra 1")
	else:
		failed = failed + 1
		print("TESTE 14 FALHA: " + r.reason)

	# Teste 15: pedra nao consome para receita de madeira.
	inventory.clear()
	inventory.add("stone", 4)
	r = system.craft("wood_block", inventory)
	if not r.ok and inventory.count("stone") == 4:
		passed = passed + 1
		print("TESTE 15 PASS: pedra nao consome para receita de madeira")
	else:
		failed = failed + 1
		print("TESTE 15 FALHA: " + r.reason)

	# Teste 16: pavimento com estoque sobrando preservado.
	inventory.clear()
	inventory.add("stone", 4)
	inventory.add("wood", 1)
	r = system.craft("stone_paver", inventory)
	if r.ok and inventory.count("stone") == 3 and inventory.count("wood") == 0 and inventory.count("stone_paver") == 1:
		passed = passed + 1
		print("TESTE 16 PASS: pavimento com estoque sobrando preservado")
	else:
		failed = failed + 1
		print("TESTE 16 FALHA: " + r.reason)

	# Teste 17: saida cabe no slot liberado pelos ingredientes.
	inventory.clear()
	inventory.add("stone", 4)
	for i in range(35):
		inventory.add("filler_" + str(i), 64)
	r = system.craft("stone_brick", inventory)
	if r.ok and inventory.count("stone") == 0 and inventory.count("stone_brick") == 1:
		passed = passed + 1
		print("TESTE 17 PASS: saida cabe no slot liberado pelos ingredientes")
	else:
		failed = failed + 1
		print("TESTE 17 FALHA: " + r.reason)

	# Teste 18: get_recipe retorna null para id inexistente.
	if system.get_recipe("inexistente") == null:
		passed = passed + 1
		print("TESTE 18 PASS: get_recipe retorna null para id inexistente")
	else:
		failed = failed + 1
		print("TESTE 18 FALHA: get_recipe nao retornou null")

	print("")
	print("RESULTADO: " + str(passed) + "/18 testes passaram, " + str(failed) + " falharam.")
	if failed == 0:
		print("TODOS OS TESTES DE CRAFTING PASSARAM.")
	else:
		print("ALGUNS TESTES FALHARAM.")
	system.free()
	return failed
