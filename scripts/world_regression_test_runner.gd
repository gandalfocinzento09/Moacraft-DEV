## Regressões de ciclo de vida e colisão dos chunks.
## Execute: godot --headless --path . -s res://scripts/world_regression_test_runner.gd
extends SceneTree

const VoxelWorldScript = preload("res://scripts/voxel_world.gd")
const ChunkScript = preload("res://scripts/chunk.gd")
const BlockDataScript = preload("res://scripts/block_data.gd")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var failures := 0
	var world = VoxelWorldScript.new()
	world._create_block_data()
	world._create_biomes()
	var corner_coord := Vector3i(4, 0, 4)
	var corner = world._get_or_create_chunk(corner_coord)
	world.update_chunks(Vector3.ZERO)
	if world.get_chunk(corner_coord) == corner:
		print("PASS: chunk na borda da área de carga não é descarregado com jogador parado")
	else:
		failures += 1
		print("FALHA: chunk da área de carga foi descarregado no mesmo frame")
	var limit_coord := Vector3i(6, 0, 0)
	var limit_chunk = world._get_or_create_chunk(limit_coord)
	var far_coord := Vector3i(7, 0, 0)
	world._get_or_create_chunk(far_coord)
	world.update_chunks(Vector3.ZERO)
	if world.get_chunk(far_coord) == null and world.get_chunk(limit_coord) == limit_chunk and world.get_chunk(corner_coord) == corner:
		print("PASS: mantém o limite do raio e descarrega apenas o chunk distante")
	else:
		failures += 1
		print("FALHA: distância de descarga ou retenção incorreta")
	world.free()

	var chunk = ChunkScript.new(Vector3i.ZERO, null)
	chunk.block_data = {"stone": BlockDataScript.new("stone", "Pedra", Color.GRAY, true, true)}
	root.add_child(chunk)
	chunk.set_block_raw(0, 0, 0, "stone")
	chunk.build_mesh()
	await physics_frame
	var origin := Vector3(0.75, 2.0, 0.75)
	var query = PhysicsRayQueryParameters3D.create(origin, Vector3(0.75, -2.0, 0.75))
	var hit = chunk.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and is_equal_approx(hit.position.y, 1.0):
		print("PASS: raycast atinge a superfície visual do voxel em y=1")
	else:
		failures += 1
		print("FALHA: colisão não corresponde ao voxel: " + str(hit))
	var air_query = PhysicsRayQueryParameters3D.create(Vector3(1.75, 2.0, 1.75), Vector3(1.75, -2.0, 1.75))
	var air_hit = chunk.get_world_3d().direct_space_state.intersect_ray(air_query)
	if air_hit.is_empty():
		print("PASS: raycast no ar não detecta colisão")
	else:
		failures += 1
		print("FALHA: raycast detectou bloco inexistente: " + str(air_hit))
	chunk.queue_free()
	await process_frame
	print("RESULTADO: " + str(failures) + " falhas.")
	quit(0 if failures == 0 else 1)
