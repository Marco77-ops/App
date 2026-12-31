class_name Trinket
extends Node3D
## Ein Schmuckstück im Wald (P3-13, docs/specs/sammelobjekte.md). Es hängt am Baum, fällt in den Schnee, sobald der gefällt
## ist, und wartet dort, bis der Spieler darüberläuft. Ob ein Fund gilt, entscheidet GameState.

enum State { HANGING, FALLING, LYING }

const FALL_SECONDS := 0.6
## So lange liegt es nach dem Fallen mindestens da. Wer daneben steht, sähe es sonst nie im Schnee.
const SEEN_SECONDS := 1.0
const LYING_HEIGHT := 0.3
## So schief liegt es im Schnee, in Radiant.
const TILT := 0.35
const JINGLE_VOLUME := -15.0
## Sekunden zwischen zwei Klingeln direkt daneben und am Rand der Hörweite.
const JINGLE_NEAR := 1.4
const JINGLE_FAR := 4.5

## Name aus Trinkets.PIECES. Wird gesetzt, bevor das Stück in die Welt kommt.
var piece := ""

var _state := State.LYING
var _sparkle := Sparkle.new()
var _since_jingle := 0.0
var _untouched := 0.0


func _ready() -> void:
	add_child(TrinketModel.build(piece))
	add_child(_sparkle)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_sparkle.shine(camera, delta)
		_jingle(delta, camera.global_position.distance_to(global_position))
	_untouched = maxf(_untouched - delta, 0.0)
	if _state == State.LYING and _untouched == 0.0:
		_look_for_player()


func is_hanging() -> bool:
	return _state == State.HANGING


func is_lying() -> bool:
	return _state == State.LYING


## Hängt das Stück an den Rand der Krone, auf der Seite zur Zentrale. Es gehört ab da zum Modell des Baums und wackelt mit.
func hang_in(tree: Node3D) -> void:
	_state = State.HANGING
	var spot := LowPoly.hang_point(tree.kind, tree.variant)
	var out := atan2(spot.x, spot.z)
	var home := -tree.global_position
	# Bäume stehen zufällig gedreht. Dieser dreht sich so, dass der Ast mit dem Stück zur Zentrale zeigt.
	tree.model.rotation.y = atan2(home.x, home.z) - out
	tree.model.add_child(self)
	position = spot + Vector3.DOWN * 0.12 / tree.size
	rotation.y = out
	scale = Vector3.ONE / tree.size
	# Einmal durch die Krone hindurch, damit man das Funkeln auch von hinten sieht.
	_sparkle.pull = Vector2(spot.x, spot.z).length() * tree.size * 2.2


## Der Baum ist gefällt: Das Stück löst sich und fällt an diese Stelle. "world" ist ab da sein Zuhause.
func drop(world: Node3D, spot: Vector2) -> void:
	_state = State.FALLING
	reparent(world)
	global_basis = global_basis.orthonormalized()
	var rest := _rest(spot)
	var fall := create_tween().set_parallel()
	fall.tween_property(self, "position:x", rest.origin.x, FALL_SECONDS)
	fall.tween_property(self, "position:z", rest.origin.z, FALL_SECONDS)
	fall.tween_property(self, "position:y", rest.origin.y, FALL_SECONDS).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fall.tween_property(self, "quaternion", rest.basis.get_rotation_quaternion(), FALL_SECONDS)
	fall.chain().tween_callback(_land.bind(spot))


## Legt das Stück ohne Umweg in den Schnee.
func lay(spot: Vector2) -> void:
	_state = State.LYING
	_sparkle.pull = 0.5
	transform = _rest(spot)


## Der Spieler hat es.
func vanish() -> void:
	Sfx.play(&"trinket", -8.0, 0.0)
	if _state != State.HANGING:
		Fx.burst(global_position, Sparkle.COLOR, 16, 3.5, 0.05)
	queue_free()


func _land(spot: Vector2) -> void:
	lay(spot)
	_untouched = SEEN_SECONDS
	Fx.burst(global_position, Fx.SNOW_COLOR, 14, 2.5, 0.07)
	Sfx.play_at(&"jingle", global_position, -10.0)


## Schräg im Schnee, mit der Vorderseite zur Zentrale. Von dort kommt man meistens.
func _rest(spot: Vector2) -> Transform3D:
	var turn := Basis(Vector3.UP, atan2(-spot.x, -spot.y)) * Basis(Vector3.BACK, TILT)
	return Transform3D(turn, Vector3(spot.x, LYING_HEIGHT, spot.y))


func _look_for_player() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player != null and TruckSim.flat(player.global_position).distance_to(TruckSim.flat(global_position)) < Balance.TRINKETS["pickup"]:
		GameState.find_trinket(piece)


func _jingle(delta: float, distance: float) -> void:
	_since_jingle += delta
	if _since_jingle < jingle_pause(distance) or GameState.menu_open or GameState.in_main_menu:
		return
	_since_jingle = 0.0
	Sfx.play_at(&"jingle", global_position, JINGLE_VOLUME)


## Sekunden bis zum nächsten Klingeln. Je näher, desto öfter, außer Hörweite nie.
static func jingle_pause(distance: float) -> float:
	var reach: float = Balance.TRINKETS["jingle_range"]
	return INF if distance > reach else lerpf(JINGLE_NEAR, JINGLE_FAR, distance / reach)
