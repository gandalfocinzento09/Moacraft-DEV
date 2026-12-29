extends Node3D
class_name VoxelWorld

const BLOCK_SIZE := 1.0
const REACH := 6.0

var blocks: Dictionary = {}
var block_materials: Dictionary = {}

func _ready() -> void:
	_create_materials()
	generate_test_world()

func _create_materials() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.28, 0.62, 0.22)
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.38, 0.25, 0.14)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.44, 0.47)
	block_materials = {"grass": grass, "dirt": dirt, "stone": stone}

func generate_test_world() -> void:
	for x in range(-8, 8):
		for z in range(-8, 8):
			_add_block(Vector3i(x, -2, z), "stone")
			_add_block(Vector3i(x, -1, z), "dirt")
			_add_block(Vector3i(x, 0, z), "grass")
	for x in range(-2, 3):
		for z in range(-2, 3):
			_add_block(Vector3i(x, 1, z), "dirt")
			_add_block(Vector3i(x, 2, z), "grass")

func _add_block(cell: Vector3i, block_type: String) -> void:
	if blocks.has(cell):
		return
	var body := StaticBody3D.new()
	body.position = Vector3(cell) * BLOCK_SIZE
	body.set_meta("block_cell", cell)
	body.set_meta("block_type", block_type)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * BLOCK_SIZE
	mesh_instance.mesh = mesh
	mesh_instance.material_override = block_materials.get(block_type, block_materials["stone"])
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * BLOCK_SIZE
	collision.shape = shape
	body.add_child(collision)

	add_child(body)
	blocks[cell] = body

func break_block(from: Vector3, direction: Vector3, exclude_rid: RID) -> void:
	var hit := _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return
	var collider = hit.get("collider")
	if collider is StaticBody3D and collider.has_meta("block_cell"):
		var cell: Vector3i = collider.get_meta("block_cell")
		blocks.erase(cell)
		collider.queue_free()

func place_block(from: Vector3, direction: Vector3, exclude_rid: RID) -> void:
	var hit := _raycast(from, direction, exclude_rid)
	if hit.is_empty():
		return
	var collider = hit.get("collider")
	if not (collider is StaticBody3D and collider.has_meta("block_cell")):
		return
	var normal: Vector3 = hit.get("normal")
	var target: Vector3i = collider.get_meta("block_cell") + Vector3i(roundi(normal.x), roundi(normal.y), roundi(normal.z))
	_add_block(target, "grass")

func _raycast(from: Vector3, direction: Vector3, exclude_rid: RID) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction.normalized() * REACH)
	query.collide_with_areas = false
	query.exclude = [exclude_rid]
	return get_world_3d().direct_space_state.intersect_ray(query)
