## Integração da persistência em user:// (Godot 4.2).
## godot --headless --path . -s res://scripts/chunk_persistence_test_runner.gd
extends SceneTree

const WorldScript = preload("res://scripts/voxel_world.gd")
const SaveScript = preload("res://scripts/chunk_save.gd")
const InventoryScript = preload("res://scripts/inventory.gd")
const CELL := Vector3i(-33, 15, 160000)
const OTHER := Vector3i(-34, 15, 160000)
const CC := Vector3i(-3, 0, 10000)
const TEST_WORLD := "m4_persistence_runner"
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run_tests")

func _check(condition: bool, name: String) -> void:
	checks += 1
	if condition:
		print("PASS: " + name)
	else:
		failures += 1
		print("FALHA: " + name)

func _path(world_id: String = TEST_WORLD) -> String:
	return ProjectSettings.globalize_path(SaveScript.chunk_path(world_id, CC))

func _remove(world_id: String = TEST_WORLD) -> void:
	DirAccess.remove_absolute(_path(world_id))

func _new_world(world_id: String = TEST_WORLD):
	var world = WorldScript.new()
	world.world_id = world_id
	world._create_block_data()
	world._create_biomes()
	return world

func _load_cell(world) -> void:
	var chunk = world._get_or_create_chunk(CC)
	world._fill_chunk_procedural(chunk)

func _run_tests() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 1 and args[0] == "write":
		_remove()
		var writer = _new_world()
		_load_cell(writer)
		writer.set_block(CELL, "stone")
		_check(FileAccess.file_exists(_path()), "processo escritor gravou save")
		writer.free()
		quit(0 if failures == 0 else 1)
		return
	if args.size() == 1 and args[0] == "read":
		var reader = _new_world()
		_load_cell(reader)
		_check(reader.get_block(CELL) == "stone", "processo leitor restaurou save do processo anterior")
		reader.free()
		_remove()
		quit(0 if failures == 0 else 1)
		return
	_remove()
	var first = _new_world()
	_load_cell(first)
	_check(first.get_block(CELL) == "" and not FileAccess.file_exists(_path()), "chunk não editado conserva terreno procedural, sem arquivo")
	first.set_block(CELL, "stone")
	var other_original: String = first.get_block(OTHER)
	first.set_block(OTHER, "stone" if other_original != "stone" else "grass")
	var other_edited: String = first.get_block(OTHER)
	_check(FileAccess.file_exists(_path()) and first.get_block(CELL) == "stone", "edição gravada imediatamente")
	var envelope = JSON.parse_string(FileAccess.get_file_as_string(_path()))
	var payload = JSON.parse_string(envelope.payload)
	_check(payload.version == 1 and payload.edits.size() == 2 and payload.coord[0] == -3, "formato v1 só contém deltas e coordenadas negativas")
	first.update_chunks(Vector3.ZERO)
	await process_frame
	_check(first.get_chunk(CC) == null, "chunk distante descarregado pela atualização do mundo")
	first.free()
	var second = _new_world()
	_load_cell(second)
	_check(second.get_block(CELL) == "stone" and second.get_block(OTHER) == other_edited, "duas edições sobrevivem a novo mundo")
	second.set_block(CELL, "")
	second._unload_chunk(CC)
	await process_frame
	second.free()
	var third = _new_world()
	_load_cell(third)
	_check(third.get_block(CELL) == "" and third.get_block(OTHER) == other_edited, "quebra de bloco também persiste")
	third.set_block(OTHER, other_original)
	_check(JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string(_path())).payload).edits.is_empty(), "reversão ao procedural remove deltas")
	third.set_block(CELL, "tipo_inexistente")
	_check(third.get_block(CELL) == "" and third.chunk_deltas[CC].is_empty(), "tipo inválido não contamina save")
	third.free()
	var new_world = _new_world("m4_other_world")
	_load_cell(new_world)
	_check(new_world.get_block(CELL) == "" and not FileAccess.file_exists(_path("m4_other_world")), "mundos novos são isolados e gerados sem save")
	new_world.free()
	_remove()

	var broken := FileAccess.open(_path(), FileAccess.WRITE)
	broken.store_string("{truncado")
	broken.close()
	var before := FileAccess.get_file_as_string(_path())
	var corrupt_world = _new_world()
	_load_cell(corrupt_world)
	corrupt_world.set_block(CELL, "stone")
	corrupt_world._unload_chunk(CC)
	_check(FileAccess.get_file_as_string(_path()) == before and corrupt_world.get_chunk(CC) != null, "arquivo corrompido preservado; chunk alterado retido")
	corrupt_world.free()
	_remove()
	var external = _new_world()
	_load_cell(external)
	external.set_block(CELL, "stone")
	var externally_broken := FileAccess.open(_path(), FileAccess.WRITE)
	externally_broken.store_string("{alterado no disco")
	externally_broken.close()
	var external_bytes := FileAccess.get_file_as_string(_path())
	external.set_block(OTHER, "stone")
	_check(FileAccess.get_file_as_string(_path()) == external_bytes and external.blocked_chunks.has(CC), "corrupção posterior à leitura não é sobrescrita")
	external.free()
	_remove()

	var future_payload := JSON.stringify({"version": 2, "coord": [-3, 0, 10000], "edits": []})
	var future := FileAccess.open(_path(), FileAccess.WRITE)
	future.store_string(JSON.stringify({"payload": future_payload, "sha256": future_payload.sha256_text()}))
	future.close()
	var known_blocks := {"stone": true, "grass": true, "dirt": true}
	_check(not SaveScript.load_deltas(TEST_WORLD, CC, known_blocks, 16).ok, "versão futura rejeitada")
	_remove()
	var tampered := FileAccess.open(_path(), FileAccess.WRITE)
	tampered.store_string(JSON.stringify({"payload": future_payload, "sha256": "0".repeat(64)}))
	tampered.close()
	_check(not SaveScript.load_deltas(TEST_WORLD, CC, known_blocks, 16).ok, "checksum adulterado rejeitado")
	_remove()
	var duplicate_payload := JSON.stringify({"version": 1, "coord": [-3, 0, 10000], "edits": [[1, "stone"], [1, "grass"]]})
	var duplicate := FileAccess.open(_path(), FileAccess.WRITE)
	duplicate.store_string(JSON.stringify({"payload": duplicate_payload, "sha256": duplicate_payload.sha256_text()}))
	duplicate.close()
	_check(not SaveScript.load_deltas(TEST_WORLD, CC, known_blocks, 16).ok, "índices duplicados rejeitados")
	_remove()
	_check(SaveScript.chunk_path("../invasor", CC) == "", "ID de mundo inválido não atravessa diretórios")

	var no_disk_id := "m4_no_disk"
	var no_disk_root := ProjectSettings.globalize_path("user://moacraft/worlds/" + no_disk_id)
	DirAccess.make_dir_recursive_absolute(no_disk_root)
	var obstruction := FileAccess.open(no_disk_root + "/chunks", FileAccess.WRITE)
	obstruction.store_string("bloqueio")
	obstruction.close()
	var no_disk = _new_world(no_disk_id)
	_load_cell(no_disk)
	no_disk.set_block(CELL, "stone")
	no_disk._unload_chunk(CC)
	_check(no_disk.get_chunk(CC) != null and no_disk.get_block(CELL) == "stone" and no_disk.unsaved_chunks.has(CC), "ausência de disco gravável não descarta edição em memória")
	no_disk.free()
	DirAccess.remove_absolute(no_disk_root + "/chunks")
	DirAccess.remove_absolute(no_disk_root)

	var action = _new_world()
	_load_cell(action)
	var inv = InventoryScript.new()
	inv.add("stone", 1)
	action.set_inventory(inv)
	_check(action._place_block_at_world_cell(CELL, "stone") and inv.count("stone") == 0, "colocação usa set_block e consome inventário")
	action.mining_in_progress[action._cell_key(CELL)] = {"cell": CELL, "start_time": 0, "duration": 0, "tool_id": "none"}
	action._complete_mining(action._cell_key(CELL))
	_check(action.get_block(CELL) == "" and inv.count("stone") == 1, "mineração usa set_block e devolve drop")
	action.free()
	var action_reload = _new_world()
	_load_cell(action_reload)
	_check(action_reload.get_block(CELL) == "", "quebra após colocação mantém mundo original no restart")
	action_reload.free()
	_remove()
	print("RESULTADO: ", checks, " verificações, ", failures, " falhas.")
	quit(0 if failures == 0 else 1)
