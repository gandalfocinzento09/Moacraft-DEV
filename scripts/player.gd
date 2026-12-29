extends CharacterBody3D
class_name MoacraftPlayer

const MOVE_SPEED := 6.0
const JUMP_VELOCITY := 5.0
const MOUSE_SENSITIVITY := 0.002
const LOOK_LIMIT := deg_to_rad(85.0)

const LifeSystemScript = preload("res://scripts/life_system.gd")

var gravity = 9.8
var world = null
var camera = null
var pitch := 0.0
var selected_block_type := "grass"
var selected_tool := "none"
var life_system = null
## Posição Y da última vez que o player estava no chão (para calcular dano por queda).
var last_floor_y: float = 0.0

func _ready() -> void:
	_build_player()
	_setup_input()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	life_system = LifeSystemScript.new(100.0, 5.0, 5.0)
	add_child(life_system)
	last_floor_y = global_position.y
	print("MOACRAFT: vida do player inicializada (100 HP).")

func set_selected_block_type(type_id) -> void:
	selected_block_type = type_id

func set_selected_tool(tool_id) -> void:
	selected_tool = tool_id

func _build_player() -> void:
	var shape_node = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape_node.shape = capsule
	shape_node.position.y = 0.9
	add_child(shape_node)

	camera = Camera3D.new()
	camera.position.y = 1.62
	camera.current = true
	add_child(camera)

func _setup_input() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)

func _add_key_action(action, key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event = InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, -LOOK_LIMIT, LOOK_LIMIT)
		camera.rotation.x = pitch
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif world != null:
			if event.button_index == MOUSE_BUTTON_LEFT:
				world.break_block(camera.global_position, -camera.global_transform.basis.z, get_rid(), selected_tool)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				world.place_block(camera.global_position, -camera.global_transform.basis.z, get_rid(), selected_block_type)

func _physics_process(delta: float) -> void:
	var was_on_floor := is_on_floor()
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Detecta pouso após queda para aplicar dano de queda.
	var is_on_floor_now := is_on_floor()
	if is_on_floor_now and not was_on_floor and last_floor_y != 0.0:
		var fall_distance = last_floor_y - global_position.y
		if fall_distance > 0:
			var dmg = life_system.fall_damage(fall_distance)
			if dmg > 0:
				print("MOACRAFT: dano de queda de " + str(round(dmg * 100) / 100) + " HP (caiu " + str(round(fall_distance * 100) / 100) + " m).")
	if is_on_floor_now:
		last_floor_y = global_position.y

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	if direction:
		velocity.x = direction.x * MOVE_SPEED
		velocity.z = direction.z * MOVE_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED)
	move_and_slide()
	# Regeneração de vida.
	life_system._process(delta)
