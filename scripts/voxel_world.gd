extends Node3D
class_name VoxelWorld

const ChunkScript = preload("res://scripts/chunk.gd")
const BlockDataScript = preload("res://scripts/block_data.gd")
const ToolDataScript = preload("res://scripts/tool_data.gd")
const InventoryScript = preload("res://scripts/inventory.gd")

const BLOCK_SIZE := 1.0
const REACH := 6.0

## Tamanho do chunk (deve bater com Chunk.CHUNK_SIZE).
const CHUNK_SIZE := 16

## Raio de chunks carregados ao redor do player.
const LOAD_RADIUS := 4
## Raio além do qual chunks são descarregados.
const UNLOAD_RADIUS := 6

## Dados de tipos de bloco: type_id -> BlockData.
var block_data = {}

## Dados de ferramentas: type_id -> ToolData.
var tool_data = {}

## Chunks carregados: coordenada de chunk -> Chunk.
var chunks = {}

## Instância do player (para centralizar carregamento de chunks).
var player = null

## Inventário do jogador (recebe os drops dos blocos quebrados).
var inventory = null

## Minerações em andamento: chave "x_y_z" -> { start_time, duration, tool_id, cell }.
var mining_in_progress = {}

func _ready() -> void:
	_create_block_data()
	_create_tool_data()
	_generate_starter_world()
	print("MOACRAFT: mundo por chunks iniciado.")

## Cria os dados padrão de blocos (identidade própria do MOACRAFT).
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
	# Repassa os dados para chunks já existentes (se houver).
	for chunk in chunks.values():
		chunk.block_data = block_data

## Cria os dados padrão de ferramentas (identidade própria do MOACRAFT).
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

## Gera o mundo inicial: procedural ao redor do spawn + teste fixo central.
func _generate_starter_world() -> void:
	var spawn_chunk = _world_to_chunk_coord(Vector3(0, 4, 0))
	for cx in range(spawn_chunk.x - 2, spawn_chunk.x + 3):
		for cz in range(spawn_chunk.z - 2, spawn_chunk.z + 3):
			var chunk_coord = Vector3i(cx, 0, cz)
			var chunk = _get_or_create_chunk(chunk_coord)
			_fill_chunk_test(chunk)

## Preenche um chunk com o padrão de teste fixo (grama/terra/pedra).
func _fill_chunk_test(chunk) -> void:
	var origin = chunk.chunk_pos * CHUNK_SIZE
	for x in range(CHUNK_SIZE):
		for z in range(CHUNK_SIZE):
			var wx = origin.x + x
			var wz = origin.z + z
			# Colina simples no centro do mundo de teste.
			var dist = abs(wx) + abs(wz)
			var height = 0
			if dist <= 2:
				height = 2
			elif dist <= 5:
				height = 1
			else:
				height = 0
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
	chunk.build_mesh()

## Retorna a coordenada de chunk que contém a posição mundial (bloco).
func _world_to_chunk_coord(world_pos) -> Vector3i:
	var cx = floor(world_pos.x / (CHUNK_SIZE * BLOCK_SIZE))
	var cy = floor(world_pos.y / (CHUNK_SIZE * BLOCK_SIZE))
	var cz = floor(world_pos.z / (CHUNK_SIZE * BLOCK_SIZE))
	return Vector3i(cx, cy, cz)

## Retorna a coordenada do bloco dentro do chunk (0..CHUNK_SIZE-1).
func _world_to_chunk_offset(world_pos) -> Vector3i:
	var ox = fposmod(world_pos.x, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	var oy = fposmod(world_pos.y, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	var oz = fposmod(world_pos.z, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	return Vector3i(int(ox), int(oy), int(oz))

## Retorna o Chunk para a coordenada de chunk, ou null se não carregado.
func get_chunk(chunk_coord):
	return chunks.get(chunk_coord, null)

## Retorna o chunk para a coordenada, criando-o se necessário.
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

## Remove um chunk carregado do mundo e do dicionário.
func _unload_chunk(chunk_coord):
	var chunk = chunks.get(chunk_coord, null)
	if chunk == null:
		return
	chunk.queue_free()
	chunks.erase(chunk_coord)

## Carrega/descarga chunks com base na posição do player.
func update_chunks(player_position) -> void:
	if player_position == null:
		return
	var player_chunk = _world_to_chunk_coord(player_position)
	var to_load = []
	var to_unload = []

	# Candidatos a carregar: raio LOAD_RADIUS ao redor do player.
	for cx in range(player_chunk.x - LOAD_RADIUS, player_chunk.x + LOAD_RADIUS + 1):
		for cz in range(player_chunk.z - LOAD_RADIUS, player_chunk.z + LOAD_RADIUS + 1):
			var cc = Vector3i(cx, 0, cz)
			if not chunks.has(cc):
				to_load.append(cc)

	# Carrega novos chunks (limite por frame para não travar).
	var loaded_this_frame := 0
	for cc in to_load:
		if loaded_this_frame >= 3:
			break
		var chunk = _get_or_create_chunk(cc)
		_fill_chunk_procedural(chunk)
		loaded_this_frame = loaded_this_frame + 1

	# Descarga chunks distantes (raio UNLOAD_RADIUS).
	for cc in chunks.keys():
		var chunk = chunks.get(cc)
		if chunk == null:
			continue
		var dist = abs(cc.x - player_chunk.x) + abs(cc.z - player_chunk.z)
		if dist > UNLOAD_RADIUS:
			to_unload.append(cc)
	for cc in to_unload:
		_unload_chunk(cc)

## Preenche um chunk com terreno procedural simples (colinas trigonométricas).
func _fill_chunk_procedural(chunk) -> void:
	var origin = chunk.chunk_pos * CHUNK_SIZE
	for x in range(CHUNK_SIZE):
		for z in range(CHUNK_SIZE):
			var wx = origin.x + x
			var wz = origin.z + z
			# Altura do terreno via funções trigonométricas (sem Perlin nativo).
			var h := 1.0
			h = h + sin(wx * 0.3) * 1.5
			h = h + cos(wz * 0.3) * 1.5
			h = h + sin((wx + wz) * 0.2) * 1.0
			var height = roundi(clampf(h, 0, 6))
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
	chunk.build_mesh()

## Define um bloco no mundo (coordenada de bloco mundial) e reconstrói o chunk.
func set_block(world_cell, type_id) -> void:
	var cc = _world_to_chunk_coord(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var chunk = _get_or_create_chunk(cc)
	var off = _world_to_chunk_offset(Vector3(world_cell.x, world_cell.y, world_cell.z))
	chunk.set_block_raw(off.x, off.y, off.z, type_id)
	chunk.build_mesh()
	# Reconstrói chunks vizinhos para corrigir culling nas bordas.
	_rebuild_neighbors(world_cell)

## Retorna o type_id do bloco na coordenada de bloco mundial (ou "" se ar/fora).
func get_block(world_cell) -> String:
	var cc = _world_to_chunk_coord(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var chunk = chunks.get(cc, null)
	if chunk == null:
		return ""
	var off = _world_to_chunk_offset(Vector3(world_cell.x, world_cell.y, world_cell.z))
	return chunk.get_block(off.x, off.y, off.z)

## Reconstrói os chunks vizinhos das 6 faces de uma célula (culling de borda).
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

## Raycast a partir de `from` na direção `direction`, excluindo `exclude_rid`.
## Retorna o dicionário do PhysicsDirectSpaceState (ou vazio se não houver hit).
func _raycast(from, direction, exclude_rid):
	var query = PhysicsRayQueryParameters3D.create(from, from + direction.normalized() * REACH)
	query.collide_with_areas = false
	query.exclude = [exclude_rid]
	return get_world_3d().direct_space_state.intersect_ray(query)

## Chave de célula para dicionário de mineração em andamento.
func _cell_key(cell: Vector3i) -> String:
	return str(cell.x) + "_" + str(cell.y) + "_" + str(cell.z)

## Quebra o bloco atingido pelo raycast (mineração temporizada por ferramenta).
## Se já houver mineração em andamento nesta célula, retoma (não reinicia).
func break_block(from, direction, exclude_rid, tool_id := "none") -> void:
	var hit = _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return
	var hit_pos = hit.get("position")
	var hit_normal = hit.get("normal")
	# Desloca ligeiramente para dentro do bloco atingido (oposto à normal) antes de floor.
	var inside = hit_pos - hit_normal * 0.001
	var cell = Vector3i(int(floor(inside.x / BLOCK_SIZE)), int(floor(inside.y / BLOCK_SIZE)), int(floor(inside.z / BLOCK_SIZE)))
	var cell_key = _cell_key(cell)
	var current_type = get_block(cell)
	if current_type == "":
		return  # ar, nada a quebrar

	var block = block_data.get(current_type)
	if block == null:
		return

	# Tempo de mineração com a ferramenta atual.
	var duration = block.mining_time_for_tool(tool_id)

	var existing = mining_in_progress.get(cell_key, null)
	if existing != null and existing.cell == cell:
		# Retoma mineração já em andamento (mesmo bloco).
		return

	mining_in_progress[cell_key] = {
		"start_time": Time.get_ticks_msec(),
		"duration": duration,
		"tool_id": tool_id,
		"cell": cell,
	}

## Completa a mineração de uma célula (chamado por _process quando o tempo expira).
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

	# Remove o bloco do mundo.
	set_block(cell, "")

	# Solta o drop no inventário do jogador, se houver.
	if drop_type != "" and drop_type != "air" and inventory != null:
		inventory.add(drop_type, 1)

	mining_in_progress.erase(cell_key)

## Coloca um bloco na face apontada pela normal do bloco atingido.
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

## Coloca um bloco em uma célula vazia somente se houver o item correspondente.
func _place_block_at_world_cell(world_cell: Vector3i, type_id: String) -> bool:
	var block = block_data.get(type_id)
	if block == null or not block.solid or get_block(world_cell) != "":
		return false
	if inventory == null or inventory.remove(type_id, 1) != 1:
		return false
	set_block(world_cell, type_id)
	return true

## Chame a cada frame (do nó principal) para atualizar carregamento de chunks e mineração.
func _process(delta: float) -> void:
	if player == null:
		return
	update_chunks(player.global_position)
	_process_mining(delta)

## Processa minerações em andamento e completa aquelas cujo tempo expirou.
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

## Define o nó player (chamado por main.gd após instanciar).
func set_player(p_player) -> void:
	player = p_player

## Injeta o inventário do jogador (chamado por main.gd).
func set_inventory(p_inventory) -> void:
	inventory = p_inventory
