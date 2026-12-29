extends CharacterBody3D
class_name MoacraftPlayer

const MOVE_SPEED := 6.0
const JUMP_VELOCITY := 5.0
const MOUSE_SENSITIVITY := 0.002
const LOOK_LIMIT := deg_to_rad(85.0)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var world: VoxelWorld
var camera: Camera3D
var pitch := 0.0
## Tipo de bloco atualmente selecionado na hotbar (o que será colocado ao clicar direito).
var selected_block_type: String := "grass"

func _ready() -> void:
	_build_player()
	_setup_input()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Define o tipo de bloco selecionado (chamado pela hotbar).
func set_selected_block_type(type_id: String) -> void:
	selected_block_type = type_id

func _build_player() -> void:
	var shape_node := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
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

func _add_key_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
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
				world.break_block(camera.global_position, -camera.global_transform.basis.z, get_rid())
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				world.place_block(camera.global_position, -camera.global_transform.basis.z, get_rid(), selected_block_type)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	if direction:
		velocity.x = direction.x * MOVE_SPEED
		velocity.z = direction.z * MOVE_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED)
	move_and_slide()
