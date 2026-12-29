extends Node3D

const VoxelWorldScript = preload("res://scripts/voxel_world.gd")
const PlayerScript = preload("res://scripts/player.gd")
const HotbarScene = preload("res://scenes/hotbar.tscn")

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

	# Instancia a hotbar de 9 slots e a conecta ao player.
	var hotbar = HotbarScene.instantiate()
	hotbar.name = "Hotbar"
	add_child(hotbar)
	hotbar.selected_changed.connect(player.set_selected_block_type)

	# Pré-preenche o slot 0 com grama (bloco inicial).
	hotbar.set_slot(0, "grass", 64)
	hotbar.select_slot(0)

	print("MOACRAFT: protótipo voxel por chunks iniciado.")
	print("WASD: mover | Espaço: pular | Mouse: olhar")
	print("Botão esquerdo: quebrar | Botão direito: colocar bloco | Esc: liberar mouse")
	print("Hotbar: selecione o bloco para colocar (slot 0 = grama).")

func _process(delta: float) -> void:
	var world := get_node_or_null("VoxelWorld")
	if world != null:
		world._process(delta)
