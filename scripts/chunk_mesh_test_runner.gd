## Testes headless de geometria e culling dos chunks (Godot 4.2).
## Execute com: godot --headless --path . -s res://scripts/chunk_mesh_test_runner.gd
extends SceneTree

const ChunkScript = preload("res://scripts/chunk.gd")
const BlockDataScript = preload("res://scripts/block_data.gd")

class MockWorld:
	extends RefCounted
	var blocks: Dictionary = {}

	func get_block(world_cell: Vector3i) -> String:
		return blocks.get(world_cell, "")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures := 0
	var world = MockWorld.new()
	var chunk = ChunkScript.new(Vector3i(2, 0, -1), world)
	root.add_child(chunk)
	chunk.block_data = {
		"stone": BlockDataScript.new("stone", "Pedra", Color.GRAY, true, true),
	}

	if chunk.mesh_instance != null:
		failures += 1
		print("FALHA: chunk vazio criou um MeshInstance3D")
	else:
		print("PASS: chunk vazio não cria uma malha de renderização")

	chunk.set_block_raw(15, 1, 1, "stone")
	chunk.build_mesh()
	var mesh = chunk.mesh_instance.mesh
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if vertices.size() == 36:
		print("PASS: bloco isolado gera seis faces")
	else:
		failures += 1
		print("FALHA: bloco isolado gerou " + str(vertices.size()) + " vértices")

	var bounds = mesh.get_aabb()
	if bounds.position == Vector3(15, 1, 1) and chunk.mesh_instance.position == Vector3.ZERO:
		print("PASS: vértices permanecem em coordenadas locais do chunk")
	else:
		failures += 1
		print("FALHA: malha foi deslocada incorretamente: " + str(bounds))

	world.blocks[Vector3i(48, 1, -15)] = "stone"
	chunk.build_mesh()
	mesh = chunk.mesh_instance.mesh
	vertices = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if vertices.size() == 30:
		print("PASS: vizinho na borda oculta a face compartilhada")
	else:
		failures += 1
		print("FALHA: culling de borda gerou " + str(vertices.size()) + " vértices")

	chunk.free()
	print("RESULTADO: " + str(failures) + " falhas.")
	quit(0 if failures == 0 else 1)
