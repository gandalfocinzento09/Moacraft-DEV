extends SceneTree
class_name BiomeTestRunner

const BiomeDataScript = preload("res://scripts/biome_data.gd")
const BiomeMapScript = preload("res://scripts/biome_map.gd")

## Runner de testes headless para biomas (Godot 4.2).
## Roda com: godot --headless --path . -s res://scripts/biome_test_runner.gd

func _initialize() -> void:
	print("BIOME TEST RUNNER iniciando...")
	_run_tests()
	quit(0)

func _run_tests() -> void:
	var passed := 0
	var failed := 0

	# Teste 1: cria bioma com dados corretos.
	var planicie = BiomeDataScript.new(
		"planicie", "Planície", Color(0.28, 0.62, 0.22), Color(0.38, 0.25, 0.14),
		Color(0.42, 0.44, 0.47), 0.6, 0.5, 0, 0, 2.0, 0.3
	)
	if planicie.type_id == "planicie" and planicie.name == "Planície":
		passed = passed + 1
		print("TESTE 1 PASS: bioma criado com type_id e nome")
	else:
		failed = failed + 1
		print("TESTE 1 FALHA: dados do bioma incorretos")

	# Teste 2: height_at retorna altura dentro do intervalo esperado.
	if planicie.height_at(0, 0) >= 0 and planicie.height_at(0, 0) <= 12:
		passed = passed + 1
		print("TESTE 2 PASS: height_at retorna altura válida (0-12)")
	else:
		failed = failed + 1
		print("TESTE 2 FALHA: altura fora do intervalo: " + str(planicie.height_at(0, 0)))

	# Teste 3: biomas diferentes produzem alturas diferentes em posições diferentes.
	var montanha = BiomeDataScript.new(
		"montanha", "Montanha", Color(0.20, 0.35, 0.20), Color(0.45, 0.35, 0.25),
		Color(0.50, 0.52, 0.55), 0.4, 0.2, 2, 4, 5.0, 0.15
	)
	var h_planicie = planicie.height_at(10, 10)
	var h_montanha = montanha.height_at(10, 10)
	if h_montanha > h_planicie:
		passed = passed + 1
		print("TESTE 3 PASS: montanha mais alta que planície (m=" + str(h_montanha) + " p=" + str(h_planicie) + ")")
	else:
		failed = failed + 1
		print("TESTE 3 FALHA: montanha não é mais alta (m=" + str(h_montanha) + " p=" + str(h_planicie) + ")")

	# Teste 4: registra biomas no mapa e recupera.
	var bmap = BiomeMapScript.new()
	bmap.register_biome(planicie)
	bmap.register_biome(montanha)
	if bmap.get_biome("planicie") == planicie and bmap.get_biome("montanha") == montanha:
		passed = passed + 1
		print("TESTE 4 PASS: biomas registrados e recuperados")
	else:
		failed = failed + 1
		print("TESTE 4 FALHA: bioma não recuperado corretamente")

	# Teste 5: get_biome_for_chunk retorna um bioma registrado.
	var id = bmap.get_biome_for_chunk(0, 0)
	if bmap.get_biome(id) != null:
		passed = passed + 1
		print("TESTE 5 PASS: chunk (0,0) tem bioma válido: " + id)
	else:
		failed = failed + 1
		print("TESTE 5 FALHA: chunk (0,0) sem bioma: " + str(id))

	# Teste 5b: chunks próximos na mesma região têm o mesmo bioma (região de 8 chunks).
	var id2 = bmap.get_biome_for_chunk(7, 7)
	var id3 = bmap.get_biome_for_chunk(8, 8)
	if id2 == id3:
		passed = passed + 1
		print("TESTE 5b PASS: chunks adjacentes na mesma região compartilham bioma: " + id2)
	else:
		failed = failed + 1
		print("TESTE 5b FALHA: chunks adjacentes com biomas diferentes (" + id2 + " vs " + id3 + ")")

	# Teste 6: bioma vazio (sem registros) retorna default.
	var bmap_vazio = BiomeMapScript.new()
	bmap_vazio.default_biome_type_id = "vazio"
	var id_vazio = bmap_vazio.get_biome_for_chunk(0, 0)
	if id_vazio == "vazio":
		passed = passed + 1
		print("TESTE 6 PASS: mapa vazio retorna default_biome_type_id")
	else:
		failed = failed + 1
		print("TESTE 6 FALHA: mapa vazio retornou: " + str(id_vazio))

	print("")
	print("RESULTADO: " + str(passed) + "/6 testes passaram, " + str(failed) + " falharam.")
	if failed == 0:
		print("TODOS OS TESTES DE BIOMA PASSARAM.")
	else:
		print("ALGUNS TESTES FALHARAM.")
