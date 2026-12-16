extends Node
## Kleine Effekte (Autoload "Fx"): Späne, Schneewolken und Ähnliches.

const CHIP_COLOR := Color(0.78, 0.6, 0.38)
const SNOW_COLOR := Color(0.97, 0.98, 1.0)


## Ein kurzer Schwall kleiner Würfel, der nach oben wegspritzt und sich selbst aufräumt.
func burst(position: Vector3, color: Color, amount := 8, speed := 3.0, piece_size := 0.05) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var piece := BoxMesh.new()
	piece.size = Vector3.ONE * piece_size
	piece.material = material

	var particles := CPUParticles3D.new()
	particles.mesh = piece
	particles.amount = amount
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.lifetime = 0.7
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0.0, -9.8, 0.0)
	scene.add_child(particles)
	particles.global_position = position
	particles.emitting = true
	get_tree().create_timer(1.5).timeout.connect(particles.queue_free)
