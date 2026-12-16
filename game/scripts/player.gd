extends CharacterBody3D
## Spielfigur in Ego-Sicht: laufen, umsehen, Bäume fällen, Stämme einsammeln, einkaufen.

const WALK_SPEED := 6.0
const SPRINT_SPEED := 9.5
const GRAVITY := 20.0
const MOUSE_SENSITIVITY := 0.0022
const PICKUP_RADIUS := 1.8
## Ab dieser Entfernung spürt man einen Aufschlag nicht mehr.
const IMPACT_RANGE := 25.0

## Der Baum, auf den man gerade schaut (oder null). Das HUD liest das aus.
var target: Node3D = null

var _hit_cooldown := 0.0
var _shake := 0.0

@onready var camera: Camera3D = $Camera
@onready var ray: RayCast3D = $Camera/Ray
@onready var tool_view: Node3D = $Camera/Tool


func _ready() -> void:
	ray.add_exception(self)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.impact.connect(_on_impact)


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
	_apply_shake(delta)


func _update_target() -> void:
	target = null
	if ray.is_colliding():
		var hit := ray.get_collider() as Node3D
		if hit and hit.is_in_group("tree"):
			target = hit


func _chop(delta: float) -> void:
	_hit_cooldown -= delta
	var working := target != null and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	tool_view.set_running(working)
	if working and _hit_cooldown <= 0.0:
		hit_target()


## Ein Schlag auf den anvisierten Baum, mit allem Drumherum: Schaden, Späne, Ton, Wackeln.
func hit_target() -> void:
	if target == null:
		return
	var tool := GameState.current_tool()
	_hit_cooldown = 1.0 / tool["rate"]
	Fx.burst(ray.get_collision_point(), Fx.CHIP_COLOR, 4 + int(tool["damage"]), 2.5)
	Sfx.play(StringName("hit_" + tool["style"]))
	tool_view.swing()
	_shake = maxf(_shake, clampf(tool["damage"] * 0.04, 0.05, 0.4))
	target.take_damage(tool["damage"], global_position)


func _pickup_logs() -> void:
	for log_body: Node3D in get_tree().get_nodes_in_group("log"):
		if log_body.is_queued_for_deletion():
			continue
		if global_position.distance_to(log_body.global_position) > PICKUP_RADIUS:
			continue
		if not GameState.add_log():
			break
		log_body.queue_free()
	if GameState.near_hut:
		GameState.sell_carried()


func _on_impact(at: Vector3, strength: float) -> void:
	var closeness := 1.0 - clampf(global_position.distance_to(at) / IMPACT_RANGE, 0.0, 1.0)
	_shake = maxf(_shake, strength * closeness)


func _apply_shake(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 3.0)
	camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.06
	camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.06
