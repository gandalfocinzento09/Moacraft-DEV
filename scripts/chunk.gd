extends Node3D
class_name Chunk

## Tamanho do chunk em blocos (eixo X, Y, Z).
const CHUNK_SIZE := 16
## Tamanho de um bloco em unidades mundiais.
const BLOCK_SIZE := 1.0

## Coordenada do chunk no mundo (em unidades de chunk).
var chunk_pos = Vector3i.ZERO
## Dados do chunk: blocks[x][y][z] = type_id (String vazio = ar).
var blocks = []
## Referência ao VoxelWorld para consultar blocos de chunks vizinhos (culling de borda).
var world = null
## Dados de tipos de bloco: type_id -> BlockData.
var block_data = {}

## Nós da cena.
var mesh_instance = null
var body = null

func _init(p_chunk_pos, p_world) -> void:
	chunk_pos = p_chunk_pos
	world = p_world
	blocks = _create_empty_data()
	_setup_visual()
	_setup_physics()
	_build_mesh()

## Cria um array 3D preenchido com strings vazias (ar).
func _create_empty_data():
	var data = []
	for x in range(CHUNK_SIZE):
		var layer_y = []
		for y in range(CHUNK_SIZE):
			var layer_z = []
			for z in range(CHUNK_SIZE):
				layer_z.append("")
			layer_y.append(layer_z)
		data.append(layer_y)
	return data

## Converte coordenada de bloco dentro do chunk para posição mundial.
func _world_position(x, y, z) -> Vector3:
	return Vector3(
		(chunk_pos.x * CHUNK_SIZE + x) * BLOCK_SIZE,
		(chunk_pos.y * CHUNK_SIZE + y) * BLOCK_SIZE,
		(chunk_pos.z * CHUNK_SIZE + z) * BLOCK_SIZE,
	)

## Configura o MeshInstance3D do chunk.
func _setup_visual() -> void:
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "chunk_mesh"
	add_child(mesh_instance)

## Configura o corpo físico do chunk (colisão por bloco sólido na superfície).
func _setup_physics() -> void:
	body = StaticBody3D.new()
	body.name = "chunk_collision"
	add_child(body)

## Limpa e reconstrói a malha combinada e a colisão do chunk.
func build_mesh() -> void:
	_build_mesh()

## Gera a malha combinada (um MeshInstance3D por bloco visível na superfície).
## Também reconstrói a colisão para cada bloco sólido na superfície.
func _build_mesh() -> void:
	# Remove malha anterior do chunk.
	if mesh_instance != null:
		mesh_instance.queue_free()
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "chunk_mesh"
	add_child(mesh_instance)

	# Para cada bloco sólido na superfície, cria um BoxMesh individual.
	for x in range(CHUNK_SIZE):
		for y in range(CHUNK_SIZE):
			for z in range(CHUNK_SIZE):
				var type_id = blocks[x][y][z]
				if type_id == "" or not _is_solid(type_id):
					continue
				if not _is_surface(x, y, z):
					continue
				var world_pos = _world_position(x, y, z)

				var mi = MeshInstance3D.new()
				var box = BoxMesh.new()
				box.size = Vector3.ONE * BLOCK_SIZE
				mi.mesh = box
				mi.position = world_pos

				# Cor do bloco.
				var data = block_data.get(type_id)
				var color = data.albedo_color if data != null else Color(0.5, 0.5, 0.5)
				var sm = StandardMaterial3D.new()
				sm.albedo_color = color
				mi.material_override = sm

				mesh_instance.add_child(mi)

	# Colisão: um CollisionShape3D por bloco sólido na superfície.
	_body_clear_shapes()
	for x in range(CHUNK_SIZE):
		for y in range(CHUNK_SIZE):
			for z in range(CHUNK_SIZE):
				var type_id = blocks[x][y][z]
				if type_id == "" or not _is_solid(type_id):
					continue
				if not _is_surface(x, y, z):
					continue
				var shape = BoxShape3D.new()
				shape.size = Vector3.ONE * BLOCK_SIZE
				var collision = CollisionShape3D.new()
				collision.shape = shape
				collision.position = Vector3(x * BLOCK_SIZE, y * BLOCK_SIZE, z * BLOCK_SIZE)
				body.add_child(collision)

func _faces():
	return [
		{ "dx": 1, "dy": 0, "dz": 0, "normal": Vector3(1, 0, 0), "verts": [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)] },
		{ "dx": -1, "dy": 0, "dz": 0, "normal": Vector3(-1, 0, 0), "verts": [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)] },
		{ "dx": 0, "dy": 1, "dz": 0, "normal": Vector3(0, 1, 0), "verts": [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)] },
		{ "dx": 0, "dy": -1, "dz": 0, "normal": Vector3(0, -1, 0), "verts": [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)] },
		{ "dx": 0, "dy": 0, "dz": 1, "normal": Vector3(0, 0, 1), "verts": [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)] },
		{ "dx": 0, "dy": 0, "dz": -1, "normal": Vector3(0, 0, -1), "verts": [Vector3(1, 0, 0), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0)] },
	]

## Adiciona um quad (2 triângulos) aos vértices de malha (6 vértices com duplicação).
func _add_quad_to_vertices(vertices, world_pos, face) -> void:
	var verts = face.verts
	# Triângulo 1: vértices 0, 1, 2
	for i in [0, 1, 2]:
		var v = verts[i] * BLOCK_SIZE
		vertices.append(world_pos + v)
	# Triângulo 2: vértices 0, 2, 3
	for i in [0, 2, 3]:
		var v = verts[i] * BLOCK_SIZE
		vertices.append(world_pos + v)

## Remove todas as CollisionShape3D do corpo físico.
func _body_clear_shapes() -> void:
	for child in body.get_children():
		if child is CollisionShape3D:
			child.queue_free()

## Retorna true se o bloco em (x,y,z) está na superfície (pelo menos um vizinho é ar).
func _is_surface(x, y, z) -> bool:
	for face in _faces():
		var nx = x + face.dx
		var ny = y + face.dy
		var nz = z + face.dz
		var neighbor_type = ""
		if nx >= 0 and nx < CHUNK_SIZE and ny >= 0 and ny < CHUNK_SIZE and nz >= 0 and nz < CHUNK_SIZE:
			neighbor_type = blocks[nx][ny][nz]
		elif world != null:
			var wc = _cell_to_world_chunk(x + face.dx, y + face.dy, z + face.dz)
			neighbor_type = world.get_block(wc)
		if neighbor_type == "":
			return true
	return false

## Converte deslocamento de célula (em relação a uma célula do chunk) para coordenada de chunk do mundo.
func _cell_to_world_chunk(dx, dy, dz) -> Vector3i:
	# A célula está fora dos bounds deste chunk; calcula o chunk do mundo que a contém.
	var cx = chunk_pos.x
	var cy = chunk_pos.y
	var cz = chunk_pos.z
	if dx < 0:
		cx = cx - 1
	elif dx >= CHUNK_SIZE:
		cx = cx + 1
	if dy < 0:
		cy = cy - 1
	elif dy >= CHUNK_SIZE:
		cy = cy + 1
	if dz < 0:
		cz = cz - 1
	elif dz >= CHUNK_SIZE:
		cz = cz + 1
	return Vector3i(cx, cy, cz)

func _is_solid(type_id) -> bool:
	var data = block_data.get(type_id)
	return data != null and data.solid

func _is_opaque(type_id) -> bool:
	var data = block_data.get(type_id)
	return data != null and data.opaque

## Define o tipo de bloco em uma célula do chunk e reconstrói a malha.
func set_block(x, y, z, type_id) -> void:
	if x < 0 or x >= CHUNK_SIZE or y < 0 or y >= CHUNK_SIZE or z < 0 or z >= CHUNK_SIZE:
		return
	blocks[x][y][z] = type_id
	build_mesh()

## Define o tipo de bloco em uma célula do chunk SEM reconstruir a malha.
## Útil para preencher muitos blocos de uma vez; chame build_mesh() ao final.
func set_block_raw(x, y, z, type_id) -> void:
	if x < 0 or x >= CHUNK_SIZE or y < 0 or y >= CHUNK_SIZE or z < 0 or z >= CHUNK_SIZE:
		return
	blocks[x][y][z] = type_id

## Retorna o type_id da célula (x,y,z) dentro deste chunk.
func get_block(x, y, z) -> String:
	if x < 0 or x >= CHUNK_SIZE or y < 0 or y >= CHUNK_SIZE or z < 0 or z >= CHUNK_SIZE:
		return ""
	return blocks[x][y][z]
