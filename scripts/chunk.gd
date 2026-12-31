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

## Cores de bloco sobrescritas pelo bioma atual: type_id -> Color.
var biome_block_colors = {}

## Nós da cena.
var mesh_instance = null
var body = null

func _init(p_chunk_pos, p_world) -> void:
	chunk_pos = p_chunk_pos
	world = p_world
	blocks = _create_empty_data()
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

## Converte coordenada local do bloco para posição dentro da malha do chunk.
func _local_position(x, y, z) -> Vector3:
	return Vector3(x, y, z) * BLOCK_SIZE

## Cria o MeshInstance3D somente quando o chunk tem faces visíveis.
func _setup_visual(mesh: ArrayMesh) -> void:
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "chunk_mesh"
	mesh_instance.mesh = mesh
	add_child(mesh_instance)

## Configura o corpo físico do chunk (colisão por bloco sólido na superfície).
func _setup_physics() -> void:
	body = StaticBody3D.new()
	body.name = "chunk_collision"
	add_child(body)

## Limpa e reconstrói a malha combinada e a colisão do chunk.
func build_mesh() -> void:
	_build_mesh()

## Gera uma malha combinada para as faces visíveis do chunk.
## Também reconstrói a colisão para cada bloco sólido na superfície.
func _build_mesh() -> void:
	var surface_tool = SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces = _faces()
	var has_geometry := false
	_body_clear_shapes()

	for x in range(CHUNK_SIZE):
		for y in range(CHUNK_SIZE):
			for z in range(CHUNK_SIZE):
				var type_id = blocks[x][y][z]
				if type_id == "" or not _is_solid(type_id):
					continue
				var data = block_data.get(type_id)
				var biome_color = biome_block_colors.get(type_id, null)
				var color = biome_color if biome_color != null else (data.albedo_color if data != null else Color(0.5, 0.5, 0.5))
				var block_origin = _local_position(x, y, z)
				var has_exposed_face := false
				for face in faces:
					var neighbor = _neighbor_type(x + face.dx, y + face.dy, z + face.dz)
					if neighbor != "" and _is_opaque(neighbor):
						continue
					_add_face_to_surface(surface_tool, block_origin, face, color)
					has_exposed_face = true
					has_geometry = true

				if has_exposed_face:
					var shape = BoxShape3D.new()
					shape.size = Vector3.ONE * BLOCK_SIZE
					var collision = CollisionShape3D.new()
					collision.shape = shape
					collision.position = block_origin + Vector3.ONE * (BLOCK_SIZE * 0.5)
					body.add_child(collision)

	if has_geometry:
		var mesh: ArrayMesh = surface_tool.commit()
		if mesh_instance == null:
			_setup_visual(mesh)
		else:
			mesh_instance.mesh = mesh
		var material = StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		mesh_instance.material_override = material
	elif mesh_instance != null:
		remove_child(mesh_instance)
		mesh_instance.queue_free()
		mesh_instance = null

func _faces():
	return [
		{ "dx": 1, "dy": 0, "dz": 0, "normal": Vector3(1, 0, 0), "verts": [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)] },
		{ "dx": -1, "dy": 0, "dz": 0, "normal": Vector3(-1, 0, 0), "verts": [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)] },
		{ "dx": 0, "dy": 1, "dz": 0, "normal": Vector3(0, 1, 0), "verts": [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)] },
		{ "dx": 0, "dy": -1, "dz": 0, "normal": Vector3(0, -1, 0), "verts": [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)] },
		{ "dx": 0, "dy": 0, "dz": 1, "normal": Vector3(0, 0, 1), "verts": [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)] },
		{ "dx": 0, "dy": 0, "dz": -1, "normal": Vector3(0, 0, -1), "verts": [Vector3(1, 0, 0), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0)] },
	]

## Adiciona os dois triângulos de uma face à malha combinada do chunk.
func _add_face_to_surface(surface_tool: SurfaceTool, block_origin: Vector3, face: Dictionary, color: Color) -> void:
	for index in [0, 1, 2, 0, 2, 3]:
		surface_tool.set_normal(face.normal)
		surface_tool.set_color(color)
		surface_tool.add_vertex(block_origin + face.verts[index] * BLOCK_SIZE)

## Remove todas as CollisionShape3D do corpo físico.
func _body_clear_shapes() -> void:
	for child in body.get_children():
		if child is CollisionShape3D:
			child.queue_free()

## Retorna o tipo do vizinho usando coordenadas mundiais se ele estiver fora do chunk.
func _neighbor_type(x: int, y: int, z: int) -> String:
	if x >= 0 and x < CHUNK_SIZE and y >= 0 and y < CHUNK_SIZE and z >= 0 and z < CHUNK_SIZE:
		return blocks[x][y][z]
	if world == null:
		return ""
	var world_cell = Vector3i(
		chunk_pos.x * CHUNK_SIZE + x,
		chunk_pos.y * CHUNK_SIZE + y,
		chunk_pos.z * CHUNK_SIZE + z,
	)
	return world.get_block(world_cell)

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
