extends Node3D
class_name VoxelWorld

const ChunkScript = preload("res://scripts/chunk.gd")
const BlockDataScript = preload("res://scripts/block_data.gd")
const ToolDataScript = preload("res://scripts/tool_data.gd")
const InventoryScript = preload("res://scripts/inventory.gd")
const BiomeDataScript = preload("res://scripts/biome_data.gd")
const BiomeMapScript = preload("res://scripts/biome_map.gd")
const ChunkSaveScript = preload("res://scripts/chunk_save.gd")

const BLOCK_SIZE := 1.0
const REACH := 6.0

const CHUNK_SIZE := 16
const LOAD_RADIUS := 4
const UNLOAD_RADIUS := 6

var block_data = {}
var tool_data = {}
var chunks = {}
var player = null
var inventory = null
var biome_map = null
var mining_in_progress = {}
@export var world_id := "default"
var chunk_deltas := {}
var chunk_baselines := {}
var unsaved_chunks := {}
var blocked_chunks := {}

func _ready() -> void:
	_create_block_data()
	_create_tool_data()
	_create_biomes()
	_generate_starter_world()
	print("MOACRAFT: mundo por chunks iniciado.")

func _create_block_data() -> void:
	var grass = BlockDataScript.new(
		"grass", "Grama", Color(0.28, 0.62, 0.22), true, true,
		1.0, "", {}, 3.0
	)
	var dirt = BlockDataScript.new(
		"dirt", "Terra", Color(0.38, 0.25, 0.14), true, true,
		1.0, "dirt", {"pickaxe": 1.0, "axe": 1.5, "hoe": 0.8}, 2.0
	)
	var stone = BlockDataScript.new(
		"stone", "Pedra", Color(0.42, 0.44, 0.47), true, true,
		2.0, "stone", {"pickaxe": 0.8, "axe": 3.0, "hoe": 4.0}, 6.0
	)
	var air = BlockDataScript.new(
		"air", "Ar", Color(0, 0, 0), false, false,
		0.0, "", {}, 0.0
	)
	block_data = {
		"grass": grass,
		"dirt": dirt,
		"stone": stone,
		"air": air,
	}
	for chunk in chunks.values():
		chunk.block_data = block_data

func _create_tool_data() -> void:
	var pickaxe = ToolDataScript.new("pickaxe", "Picareta", "pickaxe", 2.0, Color(0.55, 0.35, 0.20))
	var axe = ToolDataScript.new("axe", "Machado", "axe", 1.0, Color(0.50, 0.30, 0.15))
	var hoe = ToolDataScript.new("hoe", "Enxada", "hoe", 1.0, Color(0.60, 0.40, 0.25))
	var none_tool = ToolDataScript.new("none", "Mãos", "none", 0.0, Color(0.70, 0.70, 0.70))
	tool_data = {
		"pickaxe": pickaxe,
		"axe": axe,
		"hoe": hoe,
		"none": none_tool,
	}

func _create_biomes() -> void:
	biome_map = BiomeMapScript.new()
	var planicie = BiomeDataScript.new(
		"planicie", "Planície", Color(0.28, 0.62, 0.22), Color(0.38, 0.25, 0.14),
		Color(0.42, 0.44, 0.47), 0.6, 0.5, 0, 0, 2.0, 0.3
	)
	var floresta = BiomeDataScript.new(
		"floresta", "Floresta", Color(0.18, 0.50, 0.18), Color(0.30, 0.20, 0.12),
		Color(0.40, 0.42, 0.45), 0.8, 0.4, 0, 1, 3.0, 0.25
	)
	var deserto = BiomeDataScript.new(
		"deserto", "Deserto", Color(0.85, 0.72, 0.35), Color(0.70, 0.55, 0.25),
		Color(0.55, 0.55, 0.50), 0.1, 0.9, 0, 0, 1.0, 0.2
	)
	var montanha = BiomeDataScript.new(
		"montanha", "Montanha", Color(0.20, 0.35, 0.20), Color(0.45, 0.35, 0.25),
		Color(0.50, 0.52, 0.55), 0.4, 0.2, 2, 4, 5.0, 0.15
	)
	var pantano = BiomeDataScript.new(
		"pântano", "Pântano", Color(0.35, 0.45, 0.20), Color(0.30, 0.28, 0.18),
		Color(0.45, 0.47, 0.50), 0.9, 0.6, 0, -1, 1.5, 0.1
	)
	biome_map.register_biome(planicie)
	biome_map.register_biome(floresta)
	biome_map.register_biome(deserto)
	biome_map.register_biome(montanha)
	biome_map.register_biome(pantano)

func _generate_starter_world() -> void:
	var spawn_chunk = _world_to_chunk_coord(Vector3(0, 4, 0))
	for cx in range(spawn_chunk.x - 2, spawn_chunk.x + 3):
		for cz in range(spawn_chunk.z - 2, spawn_chunk.z + 3):
			var chunk_coord = Vector3i(cx, 0, cz)
			var chunk = _get_or_create_chunk(chunk_coord)
			_fill_chunk_procedural(chunk)

func _fill_chunk_procedural(chunk) -> void:
	var biome = biome_map.get_biome_data_for_chunk(chunk.chunk_pos.x, chunk.chunk_pos.z)
	if biome == null:
		biome = biome_map.get_biome("planicie")
	chunk.biome_block_colors = {
		"grass": biome.grass_color,
		"dirt": biome.dirt_color,
		"stone": biome.stone_color,
	}
	var origin = chunk.chunk_pos * CHUNK_SIZE
	for x in range(CHUNK_SIZE):
		for z in range(CHUNK_SIZE):
			var wx = origin.x + x
			var wz = origin.z + z
			var height = biome.height_at(wx, wz)
			for y in range(CHUNK_SIZE):
				var wy = origin.y + y
				if wy < height - 2:
					chunk.set_block_raw(x, y, z, "stone")
				elif wy < height:
					chunk.set_block_raw(x, y, z, "dirt")
				elif wy == height:
					chunk.set_block_raw(x, y, z, "grass")
				else:
					chunk.set_block_raw(x, y, z, "")
	var cc: Vector3i = chunk.chunk_pos
	var result: Dictionary = ChunkSaveScript.load_deltas(world_id, cc, block_data, CHUNK_SIZE)
	if not result.ok:
		blocked_chunks[cc] = true
		push_warning("MOACRAFT: save inválido; preservado sem escrita: " + str(cc))
	else:
		var edits: Dictionary = result.edits
		chunk_deltas[cc] = edits
		var baseline := {}
		for index in edits:
			var off: Vector3i = ChunkSaveScript.offset_from_index(index, CHUNK_SIZE)
			baseline[index] = chunk.get_block(off.x, off.y, off.z)
			chunk.set_block_raw(off.x, off.y, off.z, edits[index])
		chunk_baselines[cc] = baseline
	chunk.build_mesh()

func _world_to_chunk_coord(world_pos) -> Vector3i:
	var cx = floor(world_pos.x / (CHUNK_SIZE * BLOCK_SIZE))
	var cy = floor(world_pos.y / (CHUNK_SIZE * BLOCK_SIZE))
	var cz = floor(world_pos.z / (CHUNK_SIZE * BLOCK_SIZE))
	return Vector3i(cx, cy, cz)

func _world_to_chunk_offset(world_pos) -> Vector3i:
	var ox = fposmod(world_pos.x, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	var oy = fposmod(world_pos.y, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	var oz = fposmod(world_pos.z, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	return Vector3i(int(ox), int(oy), int(oz))

func get_chunk(chunk_coord):
	return chunks.get(chunk_coord, null)

func _get_or_create_chunk(chunk_coord):
	var chunk = chunks.get(chunk_coord, null)
	if chunk != null:
		return chunk
	chunk = ChunkScript.new(chunk_coord, self)
	chunk.block_data = block_data
	chunk.position = Vector3(
		chunk_coord.x * CHUNK_SIZE * BLOCK_SIZE,
		chunk_coord.y * CHUNK_SIZE * BLOCK_SIZE,
		chunk_coord.z * CHUNK_SIZE * BLOCK_SIZE,
	)
	chunk.name = "Chunk_" + str(chunk_coord.x) + "_" + str(chunk_coord.y) + "_" + str(chunk_coord.z)
	add_child(chunk)
	chunks[chunk_coord] = chunk
	return chunk

func _unload_chunk(chunk_coord):
	var chunk = chunks.get(chunk_coord, null)
	if chunk == null:
		return
	if blocked_chunks.has(chunk_coord):
		return
	if unsaved_chunks.has(chunk_coord) and not _save_chunk(chunk_coord):
		return
	chunk.queue_free()
	chunks.erase(chunk_coord)
	chunk_deltas.erase(chunk_coord)
	chunk_baselines.erase(chunk_coord)
	unsaved_chunks.erase(chunk_coord)

func update_chunks(player_position) -> void:
	if player_position == null:
		return
	var player_chunk = _world_to_chunk_coord(player_position)
	var to_load = []
	var to_unload = []
	for cx in range(player_chunk.x - LOAD_RADIUS, player_chunk.x + LOAD_RADIUS + 1):
		for cz in range(player_chunk.z - LOAD_RADIUS, player_chunk.z + LOAD_RADIUS + 1):
			var cc = Vector3i(cx, 0, cz)
			if not chunks.has(cc):
				to_load.append(cc)
	var loaded_this_frame := 0
	for cc in to_load:
		if loaded_this_frame >= 3:
			break
		var chunk = _get_or_create_chunk(cc)
		_fill_chunk_procedural(chunk)
		loaded_this_frame = loaded_this_frame + 1
	for cc in chunks.keys():
		var chunk = chunks.get(cc)
		if chunk == null:
			continue
		var dist = max(abs(cc.x - player_chunk.x), abs(cc.z - player_chunk.z))
		if dist > UNLOAD_RADIUS:
			to_unload.append(cc)
	for cc in to_unload:
		_unload_chunk(cc)

func set_block(world_cell, type_id) -> void:
	if not (world_cell is Vector3i) or not (type_id is String) or (type_id != "" and (type_id == "air" or not block_data.has(type_id))):
		push_warning("MOACRAFT: edição de bloco inválida ignorada")
		return
	var cc = _world_to_chunk_coord(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var chunk = chunks.get(cc, null)
	if chunk == null:
		chunk = _get_or_create_chunk(cc)
		# Instâncias desacopladas sem biomas (testes de inventário) seguem vazias.
		if biome_map != null:
			_fill_chunk_procedural(chunk)
	var off = _world_to_chunk_offset(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var previous: String = chunk.get_block(off.x, off.y, off.z)
	if previous == type_id:
		return
	var index: int = ChunkSaveScript.index_from_offset(off, CHUNK_SIZE)
	if not chunk_baselines.has(cc):
		chunk_baselines[cc] = {}
	if not chunk_deltas.has(cc):
		chunk_deltas[cc] = {}
	var baseline: Dictionary = chunk_baselines[cc]
	if not baseline.has(index):
		baseline[index] = previous
	var edits: Dictionary = chunk_deltas[cc]
	if type_id == baseline[index]:
		edits.erase(index)
		baseline.erase(index)
	else:
		edits[index] = type_id
	chunk.set_block_raw(off.x, off.y, off.z, type_id)
	chunk.build_mesh()
	_rebuild_neighbors(world_cell)
	if biome_map != null:
		unsaved_chunks[cc] = true
		_save_chunk(cc)

func _save_chunk(cc: Vector3i) -> bool:
	if blocked_chunks.has(cc):
		push_warning("MOACRAFT: save anterior inválido; chunk mantido na memória: " + str(cc))
		return false
	# Não substitui um arquivo danificado externamente desde a última leitura.
	if not ChunkSaveScript.load_deltas(world_id, cc, block_data, CHUNK_SIZE).ok:
		blocked_chunks[cc] = true
		push_warning("MOACRAFT: save alterado/inválido; chunk mantido na memória: " + str(cc))
		return false
	if ChunkSaveScript.save_deltas(world_id, cc, chunk_deltas.get(cc, {}), CHUNK_SIZE):
		unsaved_chunks.erase(cc)
		return true
	push_warning("MOACRAFT: falha ao salvar; chunk mantido na memória: " + str(cc))
	return false

func get_block(world_cell) -> String:
	var cc = _world_to_chunk_coord(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var chunk = chunks.get(cc, null)
	if chunk == null:
		return ""
	var off = _world_to_chunk_offset(Vector3(world_cell.x, world_cell.y, world_cell.z))
	return chunk.get_block(off.x, off.y, off.z)

func _rebuild_neighbors(world_cell) -> void:
	for dir in _face_dirs():
		var nc = world_cell + dir
		var cc = _world_to_chunk_coord(Vector3(nc.x, nc.y, nc.z))
		var chunk = chunks.get(cc, null)
		if chunk != null:
			chunk.build_mesh()

func _face_dirs():
	return [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]

func _raycast(from, direction, exclude_rid):
	var query = PhysicsRayQueryParameters3D.create(from, from + direction.normalized() * REACH)
	query.collide_with_areas = false
	query.exclude = [exclude_rid]
	return get_world_3d().direct_space_state.intersect_ray(query)

func _cell_key(cell: Vector3i) -> String:
	return str(cell.x) + "_" + str(cell.y) + "_" + str(cell.z)

func break_block(from, direction, exclude_rid, tool_id := "none") -> void:
	var hit = _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return
	var hit_pos = hit.get("position")
	var hit_normal = hit.get("normal")
	var inside = hit_pos - hit_normal * 0.001
	var cell = Vector3i(int(floor(inside.x / BLOCK_SIZE)), int(floor(inside.y / BLOCK_SIZE)), int(floor(inside.z / BLOCK_SIZE)))
	var cell_key = _cell_key(cell)
	var current_type = get_block(cell)
	if current_type == "":
		return
	var block = block_data.get(current_type)
	if block == null:
		return
	var duration = block.mining_time_for_tool(tool_id)
	var existing = mining_in_progress.get(cell_key, null)
	if existing != null and existing.cell == cell:
		return
	mining_in_progress[cell_key] = {
		"start_time": Time.get_ticks_msec(),
		"duration": duration,
		"tool_id": tool_id,
		"cell": cell,
	}

func _complete_mining(cell_key: String) -> void:
	var entry = mining_in_progress.get(cell_key, null)
	if entry == null:
		return
	var cell = entry.cell
	var current_type = get_block(cell)
	if current_type == "":
		mining_in_progress.erase(cell_key)
		return
	var block = block_data.get(current_type)
	var drop_type = ""
	if block != null:
		drop_type = block.drop_type_id
	set_block(cell, "")
	if drop_type != "" and drop_type != "air" and inventory != null:
		inventory.add(drop_type, 1)
	mining_in_progress.erase(cell_key)

func place_block(from, direction, exclude_rid, type_id := "grass") -> bool:
	var hit = _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return false
	var collider = hit.get("collider")
	if not (collider is CollisionShape3D or collider is StaticBody3D):
		return false
	var hit_pos = hit.get("position")
	var hit_normal = hit.get("normal")
	var inside = hit_pos - hit_normal * 0.001
	var cell = Vector3i(int(floor(inside.x / BLOCK_SIZE)), int(floor(inside.y / BLOCK_SIZE)), int(floor(inside.z / BLOCK_SIZE)))
	var target = cell + Vector3i(roundi(hit_normal.x), roundi(hit_normal.y), roundi(hit_normal.z))
	return _place_block_at_world_cell(target, type_id)

func _place_block_at_world_cell(world_cell: Vector3i, type_id: String) -> bool:
	var block = block_data.get(type_id)
	if block == null or not block.solid or get_block(world_cell) != "":
		return false
	if inventory == null or inventory.remove(type_id, 1) != 1:
		return false
	set_block(world_cell, type_id)
	return true

func _process(delta: float) -> void:
	if player == null:
		return
	update_chunks(player.global_position)
	_process_mining(delta)

func _process_mining(delta: float) -> void:
	var now = Time.get_ticks_msec()
	var to_complete = []
	for key in mining_in_progress.keys():
		var entry = mining_in_progress.get(key, null)
		if entry == null:
			continue
		var elapsed = now - entry.start_time
		if elapsed >= entry.duration * 1000:
			to_complete.append(key)
	for key in to_complete:
		_complete_mining(key)

func set_player(p_player) -> void:
	player = p_player

func set_inventory(p_inventory) -> void:
	inventory = p_inventory
