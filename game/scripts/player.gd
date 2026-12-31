class_name Player
extends CharacterBody3D
## Spielfigur in Ego-Sicht: laufen, umsehen, Bäume fällen, Stämme einsammeln, einkaufen.

const WALK_SPEED := 6.0
const SPRINT_SPEED := 9.5
const GRAVITY := 20.0
## Grundempfindlichkeit der Maus. Der Spieler stellt in den Einstellungen einen Faktor darauf ein.
const MOUSE_SENSITIVITY := 0.0022
const PICKUP_RADIUS := 1.8
## So weit muss man sich entfernen, bis abgelegte Stämme wieder aufgehoben werden.
const PICKUP_UNLOCK_DISTANCE := 3.5
const LOG_SCENE := preload("res://scenes/log.tscn")
## Ab dieser Entfernung spürt man einen Aufschlag nicht mehr.
const IMPACT_RANGE := 25.0
## Mehr Späne als bei der Axt fliegen nie, sonst wäre es bei der goldenen Nagelfeile eine Wand.
const MOST_CHIPS := 14

## Der Baum, auf den man gerade schaut (oder null). Das HUD liest das aus.
var target: Node3D = null

var _hit_cooldown := 0.0
var _shake := 0.0

@onready var camera: Camera3D = $Camera
@onready var ray: RayCast3D = $Camera/Ray
@onready var tool_view: Node3D = $Camera/Tool
@onready var carry_view: Node3D = $Ladung
@onready var collision: CollisionShape3D = $Collision


func _ready() -> void:
	ray.add_exception(self)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.impact.connect(_on_impact)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.menu_open:
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		var sensitivity := MOUSE_SENSITIVITY * Settings.mouse_sensitivity
		rotate_y(-event.relative.x * sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * sensitivity, -1.4, 1.4)
	elif event is InputEventMouseButton and event.pressed and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("drop"):
		drop_logs()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if GameState.menu_open:
		input = Vector2.ZERO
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
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not GameState.menu_open \
			and not GameState.build_mode
	tool_view.set_running(working)
	if working and _hit_cooldown <= 0.0:
		hit_target()


## Ein Schlag auf den anvisierten Baum, mit allem Drumherum: Schaden, Späne, Ton, Wackeln.
func hit_target() -> void:
	if target == null:
		return
	var tool := GameState.current_tool()
	_hit_cooldown = 1.0 / tool["rate"]
	Fx.burst(ray.get_collision_point(), Fx.CHIP_COLOR, mini(4 + int(tool["damage"]), MOST_CHIPS), 2.5)
	if GameState.has_gold_file():
		Fx.burst(ray.get_collision_point(), LowPoly.GOLD, MOST_CHIPS, 4.0, 0.04)
	Sfx.play(StringName("hit_" + tool["style"]))
	tool_view.swing()
	_shake = maxf(_shake, clampf(tool["damage"] * 0.04, 0.05, 0.4))
	target.take_damage(tool["damage"], global_position)


func _pickup_logs() -> void:
	for log_body: Node3D in get_tree().get_nodes_in_group("log"):
		if log_body.is_queued_for_deletion():
			continue
		var distance := global_position.distance_to(log_body.global_position)
		if log_body.pickup_locked:
			if distance > PICKUP_UNLOCK_DISTANCE:
				log_body.pickup_locked = false
			continue
		if distance > PICKUP_RADIUS:
			continue
		if not GameState.add_log(log_body.kind):
			break
		log_body.queue_free()
	if GameState.near_hut:
		GameState.sell_carried()


## Legt alle getragenen Stämme als Stapel vor dem Spieler ab.
func drop_logs() -> void:
	var kinds := Wood.lineup(GameState, "carrying")
	var count := GameState.drop_all()
	var forward := -global_basis.z
	var right := global_basis.x
	for i in count:
		var log_body: RigidBody3D = LOG_SCENE.instantiate()
		log_body.kind = kinds[i]
		log_body.pickup_locked = true
		var spot := global_position + forward * 1.8 + right * ((i % 3) - 1) * 0.5 \
				+ Vector3.UP * (0.4 + (i / 3) * 0.5)
		# Stämme liegen in ihrer Szene entlang der X-Achse und sollen in Blickrichtung zeigen.
		log_body.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, forward)), spot)
		get_parent().add_child(log_body)
	if count > 0:
		Sfx.play(&"thud", -14.0, 0.2)


## Im Fahrzeug steht die Figur still, stößt nirgends an und zeigt kein Werkzeug. Den gezogenen
## Schlitten blendet carry_view.gd selbst aus, ein abgestellter bleibt in der Welt stehen.
## Sie bleibt im Baum, weil Schnee und Spielstand an ihrem Ort hängen.
func set_driving(driving: bool) -> void:
	set_physics_process(not driving)
	set_process_unhandled_input(not driving)
	collision.disabled = driving
	tool_view.visible = not driving
	velocity = Vector3.ZERO
	if driving:
		target = null
		tool_view.set_running(false)
	else:
		camera.make_current()


func _on_impact(at: Vector3, strength: float) -> void:
	var closeness := 1.0 - clampf(global_position.distance_to(at) / IMPACT_RANGE, 0.0, 1.0)
	_shake = maxf(_shake, strength * closeness)


func _apply_shake(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 3.0)
	camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.06
	camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.06
