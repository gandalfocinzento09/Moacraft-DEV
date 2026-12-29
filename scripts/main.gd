extends Node3D

const VoxelWorldScript = preload("res://scripts/voxel_world.gd")
const PlayerScript = preload("res://scripts/player.gd")
const HotbarScene = preload("res://scenes/hotbar.tscn")
const InventoryScript = preload("res://scripts/inventory.gd")
const CraftingSystemScript = preload("res://scripts/crafting_system.gd")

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

	# Cria o inventário do jogador e injeta no mundo (para receber drops de mineração).
	var inventory = InventoryScript.new()
	world.set_inventory(inventory)

	# Cria o sistema de crafting e registra as receitas (identidade própria do MOACRAFT).
	var crafting = CraftingSystemScript.new()
	add_child(crafting)
	crafting.call("register_recipe_dict", "stone_brick", "Tijolo de Pedra", { "stone": 4 }, { "stone_brick": 1 })
	crafting.call("register_recipe_dict", "wood_block", "Bloco de Madeira", { "wood": 4 }, { "wood_block": 1 })
	crafting.call("register_recipe_dict", "stone_paver", "Pavimento de Pedra", { "stone": 1, "wood": 1 }, { "stone_paver": 1 })
	crafting.call("connect", "recipe_crafted", Callable(self, "_on_recipe_crafted"))
	crafting.call("connect", "crafting_failed", Callable(self, "_on_crafting_failed"))

	print("MOACRAFT: protótipo voxel por chunks iniciado.")
	print("WASD: mover | Espaço: pular | Mouse: olhar")
	print("Botão esquerdo: quebrar | Botão direito: colocar bloco | Esc: liberar mouse")
	print("Hotbar: selecione o bloco para colocar (slot 0 = grama).")
	print("Crafting: " + str(crafting.call("get_all_recipes").size()) + " receitas registradas.")

	# Self-test de crafting (executa ao iniciar, sem necessidade de cena).
	var _inv = InventoryScript.new()
	var _sys = CraftingSystemScript.new()
	_sys.call("register_recipe_dict", "stone_brick", "Tijolo de Pedra", { "stone": 4 }, { "stone_brick": 1 })
	_sys.call("register_recipe_dict", "wood_block", "Bloco de Madeira", { "wood": 4 }, { "wood_block": 1 })
	_sys.call("register_recipe_dict", "stone_paver", "Pavimento de Pedra", { "stone": 1, "wood": 1 }, { "stone_paver": 1 })
	var _ok = true
	_inv.add("stone", 4)
	var _r = _sys.craft("stone_brick", _inv)
	if not (_r.ok and _inv.count("stone_brick") == 1 and _inv.count("stone") == 0):
		_ok = false
		print("SELF-TEST CRAFTING FALHA: " + _r.reason)
	_inv.clear()
	_inv.add("stone", 3)
	_r = _sys.craft("stone_brick", _inv)
	if _r.ok or _inv.count("stone") != 3:
		_ok = false
		print("SELF-TEST CRAFTING FALHA: ingredientes insuficientes consumiram")
	_inv.clear()
	_inv.add("wood", 4)
	_r = _sys.craft("wood_block", _inv)
	if not (_r.ok and _inv.count("wood_block") == 1 and _inv.count("wood") == 0):
		_ok = false
		print("SELF-TEST CRAFTING FALHA: receita de madeira")
	if _ok:
		print("SELF-TEST DE CRAFTING: ok")
	else:
		print("SELF-TEST DE CRAFTING: FALHOU")

func _on_recipe_crafted(rid, outputs):
	print("Crafting: fabricado " + str(rid) + " -> " + str(outputs))

func _on_crafting_failed(rid, reason):
	print("Crafting falhou: " + str(rid) + " - " + str(reason))

func _process(delta: float) -> void:
	var world := get_node_or_null("VoxelWorld")
	if world != null:
		world._process(delta)
