extends CharacterBody3D
## Spielfigur in Ego-Sicht: laufen, umsehen, Bäume fällen, Stämme einsammeln, einkaufen.

const WALK_SPEED := 6.0
const SPRINT_SPEED := 9.5
const GRAVITY := 20.0
const MOUSE_SENSITIVITY := 0.0022
const PICKUP_RADIUS := 1.8

## Der Baum, auf den man gerade schaut (oder null). Das HUD liest das aus.
var target: Node3D = null

var _hit_cooldown := 0.0
var _swing := 0.0

@onready var camera: Camera3D = $Camera
@onready var ray: RayCast3D = $Camera/Ray
@onready var tool_mesh: MeshInstance3D = $Camera/Tool
@onready var _tool_rest: Vector3 = tool_mesh.position


func _ready() -> void:
	ray.add_exception(self)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.changed.connect(_update_tool_look)
	_update_tool_look()


func _unhandled_input(event: InputEvent) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.4, 1.4)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact") and GameState.near_hut:
		GameState.buy_tool()
	elif event.is_action_pressed("upgrade_carry") and GameState.near_hut:
		GameState.buy_carry()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	_update_target()
	_chop(delta)
	_pickup_logs()
	_animate_tool(delta)


func _update_target() -> void:
	target = null
	if ray.is_colliding():
		var hit := ray.get_collider() as Node3D
		if hit and hit.is_in_group("tree"):
			target = hit


func _chop(delta: float) -> void:
	_hit_cooldown -= delta
	var holding := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not holding or target == null or _hit_cooldown > 0.0:
		return
	var tool := GameState.current_tool()
	_hit_cooldown = 1.0 / tool["rate"]
	_swing = 1.0
	target.take_damage(tool["damage"], global_position)


func _pickup_logs() -> void:
	for log_body: Node3D in get_tree().get_nodes_in_group("log"):
		if log_body.is_queued_for_deletion():
			continue
		if global_position.distance_to(log_body.global_position) > PICKUP_RADIUS:
			continue
		if not GameState.add_log():
			return
		log_body.queue_free()
	if GameState.near_hut:
		GameState.sell_carried()


func _animate_tool(delta: float) -> void:
	_swing = maxf(0.0, _swing - delta * 6.0)
	tool_mesh.rotation.x = -_swing * 0.9
	tool_mesh.position = _tool_rest + Vector3(0.0, 0.0, -_swing * 0.12)


func _update_tool_look() -> void:
	var material := tool_mesh.get_surface_override_material(0) as StandardMaterial3D
	if material:
		material.albedo_color = GameState.current_tool()["color"]
