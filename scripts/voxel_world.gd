extends Node3D
class_name VoxelWorld

const BLOCK_SIZE := 1.0
const REACH := 6.0

## Tamanho do chunk (deve bater com Chunk.CHUNK_SIZE).
const CHUNK_SIZE := 16

## Raio de chunks carregados ao redor do player.
const LOAD_RADIUS := 4
## Raio além do qual chunks são descarregados.
const UNLOAD_RADIUS := 6

## Dados de tipos de bloco: type_id -> BlockData.
var block_data: Dictionary = {}

## Chunks carregados: coordenada de chunk (Vector3i) -> Chunk.
var chunks: Dictionary = {}

## Instância do player (para centralizar carregamento de chunks).
var player: Node3D = null

func _ready() -> void:
	_create_block_data()
	_generate_starter_world()
	print("MOACRAFT: mundo por chunks iniciado.")

## Cria os dados padrão de blocos (identidade própria do MOACRAFT).
func _create_block_data() -> void:
	var grass := BlockData.new("grass", "Grama", Color(0.28, 0.62, 0.22), true, true)
	var dirt := BlockData.new("dirt", "Terra", Color(0.38, 0.25, 0.14), true, true)
	var stone := BlockData.new("stone", "Pedra", Color(0.42, 0.44, 0.47), true, true)
	var air := BlockData.new("air", "Ar", Color(0, 0, 0), false, false)
	block_data = {
		"grass": grass,
		"dirt": dirt,
		"stone": stone,
		"air": air,
	}
	# Repassa os dados para chunks já existentes (se houver).
	for chunk in chunks.values():
		chunk.block_data = block_data

## Gera o mundo inicial: procedural ao redor do spawn + teste fixo central.
func _generate_starter_world() -> void:
	var spawn_chunk := _world_to_chunk_coord(Vector3(0, 4, 0))
	for cx in range(spawn_chunk.x - 2, spawn_chunk.x + 3):
		for cz in range(spawn_chunk.z - 2, spawn_chunk.z + 3):
			var chunk_coord := Vector3i(cx, 0, cz)
			var chunk := _get_or_create_chunk(chunk_coord)
			_fill_chunk_test(chunk)

## Preenche um chunk com o padrão de teste fixo (grama/terra/pedra).
func _fill_chunk_test(chunk: Chunk) -> void:
	var origin := chunk.chunk_pos * CHUNK_SIZE
	for x in range(CHUNK_SIZE):
		for z in range(CHUNK_SIZE):
			var wx := origin.x + x
			var wz := origin.z + z
			# Colina simples no centro do mundo de teste.
			var dist := abs(wx) + abs(wz)
			var height := 0
			if dist <= 2:
				height = 2
			elif dist <= 5:
				height = 1
			else:
				height = 0
			for y in range(CHUNK_SIZE):
				var wy := origin.y + y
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
func _world_to_chunk_coord(world_pos: Vector3) -> Vector3i:
	var cx := floor(world_pos.x / (CHUNK_SIZE * BLOCK_SIZE))
	var cy := floor(world_pos.y / (CHUNK_SIZE * BLOCK_SIZE))
	var cz := floor(world_pos.z / (CHUNK_SIZE * BLOCK_SIZE))
	return Vector3i(cx, cy, cz)

## Retorna a coordenada do bloco dentro do chunk (0..CHUNK_SIZE-1).
func _world_to_chunk_offset(world_pos: Vector3) -> Vector3i:
	var ox := fposmod(world_pos.x, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	var oy := fposmod(world_pos.y, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	var oz := fposmod(world_pos.z, CHUNK_SIZE * BLOCK_SIZE) / BLOCK_SIZE
	return Vector3i(int(ox), int(oy), int(oz))

## Retorna o Chunk para a coordenada de chunk, ou null se não carregado.
func get_chunk(chunk_coord: Vector3i) -> Chunk:
	return chunks.get(chunk_coord, null)

## Retorna o chunk para a coordenada, criando-o se necessário.
func _get_or_create_chunk(chunk_coord: Vector3i) -> Chunk:
	var chunk := chunks.get(chunk_coord, null)
	if chunk != null:
		return chunk
	chunk = Chunk.new(chunk_coord, self)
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
func _unload_chunk(chunk_coord: Vector3i) -> void:
	var chunk := chunks.get(chunk_coord, null)
	if chunk == null:
		return
	chunk.queue_free()
	chunks.erase(chunk_coord)

## Carrega/descarga chunks com base na posição do player.
func update_chunks(player_position: Vector3) -> void:
	if player_position == null:
		return
	var player_chunk := _world_to_chunk_coord(player_position)
	var to_load: Array[Vector3i] = []
	var to_unload: Array[Vector3i] = []

	# Candidatos a carregar: raio LOAD_RADIUS ao redor do player.
	for cx in range(player_chunk.x - LOAD_RADIUS, player_chunk.x + LOAD_RADIUS + 1):
		for cz in range(player_chunk.z - LOAD_RADIUS, player_chunk.z + LOAD_RADIUS + 1):
			var cc := Vector3i(cx, 0, cz)
			if not chunks.has(cc):
				to_load.append(cc)

	# Carrega novos chunks (limite por frame para não travar).
	var loaded_this_frame := 0
	for cc in to_load:
		if loaded_this_frame >= 3:
			break
		var chunk := _get_or_create_chunk(cc)
		_fill_chunk_procedural(chunk)
		loaded_this_frame += 1

	# Descarga chunks distantes (raio UNLOAD_RADIUS).
	for cc in chunks.keys():
		var chunk := chunks.get(cc)
		if chunk == null:
			continue
		var dist := abs(cc.x - player_chunk.x) + abs(cc.z - player_chunk.z)
		if dist > UNLOAD_RADIUS:
			to_unload.append(cc)
	for cc in to_unload:
		_unload_chunk(cc)

## Preenche um chunk com terreno procedural simples (colinas trigonométricas).
func _fill_chunk_procedural(chunk: Chunk) -> void:
	var origin := chunk.chunk_pos * CHUNK_SIZE
	for x in range(CHUNK_SIZE):
		for z in range(CHUNK_SIZE):
			var wx := origin.x + x
			var wz := origin.z + z
			# Altura do terreno via funções trigonométricas (sem Perlin nativo).
			var h := 1.0
			h += sin(wx * 0.3) * 1.5
			h += cos(wz * 0.3) * 1.5
			h += sin((wx + wz) * 0.2) * 1.0
			var height := roundi(clampf(h, 0, 6))
			for y in range(CHUNK_SIZE):
				var wy := origin.y + y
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
func set_block(world_cell: Vector3i, type_id: String) -> void:
	var cc := _world_to_chunk_coord(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var chunk := _get_or_create_chunk(cc)
	var off := _world_to_chunk_offset(Vector3(world_cell.x, world_cell.y, world_cell.z))
	chunk.set_block_raw(off.x, off.y, off.z, type_id)
	chunk.build_mesh()
	# Reconstrói chunks vizinhos para corrigir culling nas bordas.
	_rebuild_neighbors(world_cell)

## Retorna o type_id do bloco na coordenada de bloco mundial (ou "" se ar/fora).
func get_block(world_cell: Vector3i) -> String:
	var cc := _world_to_chunk_coord(Vector3(world_cell.x, world_cell.y, world_cell.z))
	var chunk := chunks.get(cc, null)
	if chunk == null:
		return ""
	var off := _world_to_chunk_offset(Vector3(world_cell.x, world_cell.y, world_cell.z))
	return chunk.get_block(off.x, off.y, off.z)

## Reconstrói os chunks vizinhos das 6 faces de uma célula (culling de borda).
func _rebuild_neighbors(world_cell: Vector3i) -> void:
	for dir in _face_dirs():
		var nc := world_cell + dir
		var cc := _world_to_chunk_coord(Vector3(nc.x, nc.y, nc.z))
		var chunk := chunks.get(cc, null)
		if chunk != null:
			chunk.build_mesh()

func _face_dirs() -> Array[Vector3i]:
	return [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]

## Raycast a partir de `from` na direção `direction`, excluindo `exclude_rid`.
## Retorna o dicionário do PhysicsDirectSpaceState (ou vazio se não houver hit).
func _raycast(from: Vector3, direction: Vector3, exclude_rid: RID) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction.normalized() * REACH)
	query.collide_with_areas = false
	query.exclude = [exclude_rid]
	return get_world_3d().direct_space_state.intersect_ray(query)

## Quebra o bloco atingido pelo raycast.
func break_block(from: Vector3, direction: Vector3, exclude_rid: RID) -> void:
	var hit := _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return
	var hit_pos := hit.get("position")
	var hit_normal := hit.get("normal")
	# Desloca ligeiramente para dentro do bloco atingido (oposto à normal) antes de floor.
	var inside := hit_pos - hit_normal * 0.001
	var cell := Vector3i(int(floor(inside.x / BLOCK_SIZE)), int(floor(inside.y / BLOCK_SIZE)), int(floor(inside.z / BLOCK_SIZE)))
	set_block(cell, "")

## Coloca um bloco na face apontada pela normal do bloco atingido.
func place_block(from: Vector3, direction: Vector3, exclude_rid: RID, type_id: String = "grass") -> void:
	var hit := _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return
	var collider := hit.get("collider")
	if not (collider is CollisionShape3D or collider is StaticBody3D):
		return
	var hit_pos := hit.get("position")
	var hit_normal := hit.get("normal")
	var inside := hit_pos - hit_normal * 0.001
	var cell := Vector3i(int(floor(inside.x / BLOCK_SIZE)), int(floor(inside.y / BLOCK_SIZE)), int(floor(inside.z / BLOCK_SIZE)))
	var target := cell + Vector3i(roundi(hit_normal.x), roundi(hit_normal.y), roundi(hit_normal.z))
	set_block(target, type_id)

## Chame a cada frame (do nó principal) para atualizar carregamento de chunks.
func _process(delta: float) -> void:
	if player == null:
		return
	update_chunks(player.global_position)

## Define o nó player (chamado por main.gd após instanciar).
func set_player(p_player: Node3D) -> void:
	player = p_player
