extends Node3D

const VoxelWorldScript = preload("res://scripts/voxel_world.gd")
const PlayerScript = preload("res://scripts/player.gd")

func _ready() -> void:
	var world = VoxelWorldScript.new()
	world.name = "VoxelWorld"
	add_child(world)

	var player = PlayerScript.new()
	player.name = "Player"
	player.position = Vector3(0, 4, 0)
	player.world = world
	add_child(player)

	# Conecta o player ao mundo para carregamento de chunks por proximidade.
	world.set_player(player)

	print("MOACRAFT: protótipo voxel por chunks iniciado.")
	print("WASD: mover | Espaço: pular | Mouse: olhar")
	print("Botão esquerdo: quebrar | Botão direito: colocar bloco | Esc: liberar mouse")

func _process(delta: float) -> void:
	var world := get_node_or_null("VoxelWorld")
	if world != null:
		world._process(delta)
