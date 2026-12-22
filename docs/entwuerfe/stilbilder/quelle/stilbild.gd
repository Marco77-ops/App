extends Node3D
## Nimmt die Stilbilder auf: dieselbe Stelle im Spiel einmal wie heute, einmal nur mit neuem Licht
## und einmal mit neuem Licht und den Modellen aus Blender (modelle.py). Ändert nichts am Spiel:
## Die echte Hauptszene wird geladen und nur für das Bild umgebaut.
##
## Start: siehe LIESMICH.md in diesem Ordner. Argumente: Namen aus SHOTS, sonst alle.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const MODEL_DIR := "res://_stil/modelle/"
const OUTPUT_DIR := "res://_stil/bilder/"
const TOOL_SAVE := "user://stilbild_save.json"
const TOOL_SETTINGS := "user://stilbild_settings.json"
const WORLD_SEED := 20261216
const IMAGE_SIZE := Vector2i(1920, 1080)
## Weiter weg genügen im Bild die alten, einfachen Bäume.
const DETAIL_DISTANCE := 75.0
const LITE_DISTANCE := 48.0
const FPS_FRAMES := 40

## Kamera, Blickziel und Platz des Elfen je Ansicht.
const VIEWS := {
	"zentrale": {"at": Vector3(5.6, 1.65, 10.6), "look": Vector3(-0.5, 1.95, 0.0), "elf": Vector3(5.2, 0.0, 6.7), "turn": 0.1},
	"wald": {"at": Vector3(-20.5, 1.65, 9.5), "look": Vector3(-27.5, 1.75, 2.0), "elf": Vector3(-22.6, 0.0, 6.2), "turn": 0.75},
}

## LITE ist FULL mit den Abstrichen, die ein Rechner ohne eigene Grafikkarte braucht.
enum Look { TODAY, LIGHT, FULL, LITE }

const SHOTS: Array[Dictionary] = [
	{"name": "zentrale_heute", "view": "zentrale", "look": Look.TODAY},
	{"name": "wald_heute", "view": "wald", "look": Look.TODAY},
	{"name": "zentrale_licht", "view": "zentrale", "look": Look.LIGHT},
	{"name": "wald_licht", "view": "wald", "look": Look.LIGHT},
	{"name": "zentrale_neu", "view": "zentrale", "look": Look.FULL},
	{"name": "wald_neu", "view": "wald", "look": Look.FULL},
	{"name": "zentrale_sparsam", "view": "zentrale", "look": Look.LITE},
	{"name": "wald_sparsam", "view": "wald", "look": Look.LITE},
]

## Wo die Kleinteile stehen: Modell, Ort, Drehung.
const PROPS: Array[Array] = [
	["stapel", Vector3(-6.3, 0.0, 3.6), 0.35],
	["hackklotz", Vector3(-2.9, 0.0, 5.9), 0.4],
	["schlitten", Vector3(-0.9, 0.0, 7.4), 0.75],
	["laterne", Vector3(3.1, 0.0, 4.6), 0.3],
	["zaun", Vector3(-8.6, 0.0, 0.6), 1.2],
	["zaun", Vector3(-7.6, 0.0, -2.2), 1.2],
	["zaun", Vector3(7.4, 0.0, 0.2), -0.2],
	["zaun", Vector3(10.3, 0.0, 0.8), -0.2],
	["stumpf", Vector3(-24.3, 0.0, 7.2), 0.0],
	["stapel", Vector3(-27.0, 0.0, 6.9), 0.9],
	["schlitten", Vector3(-19.7, 0.0, 4.4), 2.3],
	["laterne", Vector3(-24.0, 0.0, 2.6), 0.8],
]

const SKY_SHADER := "
shader_type sky;
uniform vec3 top : source_color = vec3(0.16, 0.29, 0.56);
uniform vec3 middle : source_color = vec3(0.56, 0.62, 0.80);
uniform vec3 low : source_color = vec3(1.0, 0.74, 0.47);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.77, 0.58);
uniform vec3 cloud_dark : source_color = vec3(0.50, 0.47, 0.66);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float sum = 0.0;
	float size = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += size * value_noise(p);
		p = p * 2.03 + 11.0;
		size *= 0.5;
	}
	return sum;
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 color = mix(low, middle, smoothstep(0.0, 0.24, h));
	color = mix(color, top, smoothstep(0.16, 0.75, h));
	float toward = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	color += vec3(1.0, 0.55, 0.22) * (pow(toward, 6.0) * 0.28 + pow(toward, 60.0) * 0.5);
	vec2 plane = EYEDIR.xz / (h + 0.16);
	float cloud = fbm(plane * vec2(0.9, 1.9) + 3.7);
	float cover = smoothstep(0.50, 0.72, cloud) * smoothstep(0.02, 0.16, h) * 0.8;
	float lit = smoothstep(0.75, 0.48, fbm(plane * vec2(0.9, 1.9) + 3.7 - LIGHT0_DIRECTION.xz * 0.12));
	color = mix(color, mix(cloud_dark, cloud_lit * (1.0 + pow(toward, 4.0) * 0.7), lit), cover);
	color += vec3(9.0, 6.0, 3.2) * smoothstep(0.9993, 0.9997, toward);
	COLOR = color;
}
"

var _main: Node3D
var _camera: Camera3D
var _elf: ElfView
var _look := Look.TODAY
var _paint: StandardMaterial3D
var _glow: StandardMaterial3D
var _models := {}


func _ready() -> void:
	GameState.save_path = TOOL_SAVE
	Settings.save_path = TOOL_SETTINGS
	AudioServer.set_bus_mute(0, true)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = IMAGE_SIZE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	GameState.new_game()
	GameState.world_seed = WORLD_SEED
	GameMenu.skip_main_menu = true
	seed(7)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	# Ohne Anzeige, Werkzeug und Verkaufsring, damit nur die Welt verglichen wird.
	for path: String in ["HUD", "Verkaufszone/Ring", "Player/Camera/Tool"]:
		_main.get_node(path).visible = false
	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.far = 900.0
	add_child(_camera)
	_camera.make_current()
	_elf = ElfView.new()
	add_child(_elf)
	await get_tree().create_timer(0.6).timeout

	# "klein" misst nur das Tempo in der Fenstergröße des Spiels und speichert keine Bilder.
	var wanted := Array(OS.get_cmdline_user_args())
	var only_measure := wanted.has("klein")
	wanted.erase("klein")
	if only_measure:
		get_window().size = Vector2i(1280, 720)
	for shot in SHOTS:
		if not wanted.is_empty() and not wanted.has(shot["name"]):
			continue
		_change_look(shot["look"])
		_show_view(VIEWS[shot["view"]])
		await get_tree().create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path(OUTPUT_DIR + shot["name"] + ".png")
		if not only_measure and image.save_png(path) != OK:
			push_error("Bild konnte nicht gespeichert werden: " + path)
		print("BILD ", shot["name"], " ", image.get_size(), " ", await _measure_fps())

	for file: String in [TOOL_SAVE, TOOL_SETTINGS]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	get_tree().quit()


## Bilder pro Sekunde in dieser Ansicht, ohne Bremse durch den Monitor.
func _measure_fps() -> String:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var start := Time.get_ticks_usec()
	for i in FPS_FRAMES:
		await get_tree().process_frame
	var seconds := (Time.get_ticks_usec() - start) / 1e6
	return "%.0f Bilder/s" % (FPS_FRAMES / seconds)


func _show_view(view: Dictionary) -> void:
	var player: Node3D = _main.get_node("Player")
	player.global_position = view["at"] - Vector3.UP * 1.6
	var lift := ground_height(view["at"].x, view["at"].z) if _look >= Look.FULL else 0.0
	_camera.position = view["at"] + Vector3.UP * lift
	_camera.look_at(view["look"] + Vector3.UP * lift)
	var elf: Node3D = _models["elf"] if _look >= Look.FULL else _elf
	elf.position = view["elf"]
	if _look >= Look.FULL:
		elf.position.y = ground_height(elf.position.x, elf.position.z)
	elf.rotation.y = view["turn"]


## Die Reihenfolge ist fest: erst heute, dann Licht, dann Modelle, dann sparsam. Zurück geht es nicht.
func _change_look(look: Look) -> void:
	if look >= Look.LIGHT and _look < Look.LIGHT:
		_new_light()
	if look >= Look.FULL and _look < Look.FULL:
		_new_models()
	if look == Look.LITE and _look != Look.LITE:
		_save_power()
	_look = look


# --- Licht ----------------------------------------------------------------------------------------------

func _new_light() -> void:
	var sun: DirectionalLight3D = _main.get_node("Sonne")
	sun.look_at_from_position(Vector3.ZERO, -Vector3(-0.82, 0.27, 0.42))
	sun.light_color = Color(1.0, 0.72, 0.44)
	sun.light_energy = 2.3
	sun.light_angular_distance = 0.7
	sun.light_volumetric_fog_energy = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_blend_splits = true
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	get_viewport().msaa_3d = Viewport.MSAA_4X

	var environment: Environment = _main.get_node("WorldEnvironment").environment
	var shader := Shader.new()
	shader.code = SKY_SHADER
	var sky := ShaderMaterial.new()
	sky.shader = shader
	environment.sky.sky_material = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.56, 0.64, 0.95)
	environment.ambient_light_energy = 0.62
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.0
	environment.ssao_enabled = true
	environment.ssao_radius = 1.6
	environment.ssao_intensity = 2.6
	environment.ssao_light_affect = 0.15
	environment.ssil_enabled = true
	environment.ssil_intensity = 0.8
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.fog_light_color = Color(0.86, 0.68, 0.62)
	environment.fog_density = 0.0065
	environment.fog_sun_scatter = 0.12
	environment.fog_aerial_perspective = 0.35
	environment.fog_sky_affect = 0.15
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.003
	environment.volumetric_fog_albedo = Color(1.0, 0.93, 0.88)
	environment.volumetric_fog_anisotropy = 0.55
	environment.volumetric_fog_length = 70.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.18
	environment.adjustment_saturation = 1.1

	# Weiche, kleine Flocken statt weißer Quadrate.
	var flakes: CPUParticles3D = _main.get_node("Player/Schnee")
	var flake := QuadMesh.new()
	flake.size = Vector2(0.05, 0.05)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.95, 0.92, 0.85)
	material.albedo_texture = _soft_dot()
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 0.8
	material.distance_fade_max_distance = 2.2
	flake.material = material
	flakes.mesh = flake
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for mountain in _mountains():
		mountain.material_override = LowPoly.hazy_material(Color(0.80, 0.66, 0.70), 0.0065, 190.0)


## Lässt weg, was viel Rechenzeit kostet und auf dem Bild wenig ändert.
func _save_power() -> void:
	var environment: Environment = _main.get_node("WorldEnvironment").environment
	environment.volumetric_fog_enabled = false
	environment.ssil_enabled = false
	environment.ssao_enabled = false
	# Die Wolken werden einmal als Bild gemalt statt in jedem Bild neu berechnet.
	var baked := RenderingServer.environment_bake_panorama(environment.get_rid(), false, Vector2i(2048, 1024))
	var sky := PanoramaSkyMaterial.new()
	sky.panorama = ImageTexture.create_from_image(baked)
	environment.sky.sky_material = sky
	get_viewport().msaa_3d = Viewport.MSAA_2X
	var sun: DirectionalLight3D = _main.get_node("Sonne")
	sun.light_angular_distance = 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	for tree in get_tree().get_nodes_in_group("tree"):
		if tree.position.length() > LITE_DISTANCE:
			tree.mesh.mesh = LowPoly.fir(tree.variant)
			if not tree.golden:
				tree.mesh.material_override = null


func _soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


func _mountains() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child in _main.get_node("Kulisse").get_children():
		if child is MeshInstance3D:
			found.append(child)
	return found


# --- Modelle aus Blender --------------------------------------------------------------------------------

func _new_models() -> void:
	_paint = StandardMaterial3D.new()
	_paint.vertex_color_use_as_albedo = true
	_paint.roughness = 0.92
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color(1.7, 1.7, 1.7)

	for path: String in ["Zentrale/Haus", "Zentrale/Dach", "Zentrale/Tuer"]:
		_main.get_node(path).visible = false
	_place("zentrale", Vector3.ZERO, 0.0)
	_place("schnee", Vector3.ZERO, 0.0)
	_main.get_node("Boden/Mesh").position.y = -0.55
	_elf.visible = false
	_models["elf"] = _place("elf", Vector3.ZERO, 0.0)
	_models["elf"].scale = Vector3.ONE * 1.05
	for prop in PROPS:
		_place(prop[0], _on_ground(prop[1]), prop[2])
	_replace_trees()
	_replace_rocks()
	var index := 0
	for mountain in _mountains():
		mountain.mesh = _mesh("berg_%d" % (index % 2))
		index += 1
	_add_lamps()
	_add_smoke()


func _replace_trees() -> void:
	for tree in get_tree().get_nodes_in_group("tree"):
		var near: bool = tree.position.length() < DETAIL_DISTANCE
		tree.position = _on_ground(tree.position)
		if near:
			tree.mesh.mesh = _mesh("tanne_%d" % (tree.variant % 4))
			if not tree.golden:
				tree.mesh.material_override = _paint


func _replace_rocks() -> void:
	var index := 0
	for rock in get_tree().get_nodes_in_group("rock"):
		rock.position = _on_ground(rock.position) - Vector3.UP * 0.1
		var mesh: MeshInstance3D = rock.get_child(0)
		mesh.mesh = _mesh("fels_%d" % (index % 3))
		mesh.material_override = _paint
		index += 1


func _add_lamps() -> void:
	# Fenster und Laternen werfen ihr Licht auf den Schnee.
	for lamp: Array in [
		[Vector3(-1.95, 1.5, 3.5), 5.0, 1.6], [Vector3(1.95, 1.5, 3.5), 5.0, 1.6], [Vector3(3.9, 1.6, -0.2), 5.0, 1.4],
		[Vector3(0.98, 2.1, 4.35), 6.0, 2.0], [Vector3(3.1, 1.9, 5.05), 7.0, 2.4], [Vector3(-24.0, 1.9, 3.05), 8.0, 2.6],
	]:
		var light := OmniLight3D.new()
		light.position = lamp[0]
		light.omni_range = lamp[1]
		light.light_energy = lamp[2] * 0.45
		light.light_color = Color(1.0, 0.62, 0.27)
		light.light_volumetric_fog_energy = 0.5
		add_child(light)


func _add_smoke() -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2(1.0, 1.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _soft_dot()
	puff.material = material
	var smoke := CPUParticles3D.new()
	smoke.mesh = puff
	smoke.amount = 40
	smoke.lifetime = 6.0
	smoke.preprocess = 8.0
	smoke.position = Vector3(1.75, 6.5, -0.9)
	smoke.direction = Vector3(0.45, 1.0, 0.0)
	smoke.spread = 7.0
	smoke.gravity = Vector3(0.12, 0.05, 0.0)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 0.8
	var growth := Curve.new()
	growth.max_value = 3.0
	growth.add_point(Vector2(0.0, 0.45))
	growth.add_point(Vector2(1.0, 2.3))
	smoke.scale_amount_curve = growth
	var fade := Gradient.new()
	fade.set_color(0, Color(0.98, 0.86, 0.8, 0.42))
	fade.set_color(1, Color(0.9, 0.8, 0.85, 0.0))
	smoke.color_ramp = fade
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)


## Dieselbe Formel wie ground_height in modelle.py. Dort zeigt Y nach hinten, hier Z nach vorn.
static func ground_height(x: float, z: float) -> float:
	var y := -z
	var far := clampf((Vector2(x, y).length() - 5.0) / 14.0, 0.0, 1.0)
	return (0.34 * sin(x * 0.21 + 1.3) * cos(y * 0.17) + 0.16 * sin(x * 0.53 + y * 0.37)) * far


func _on_ground(at: Vector3) -> Vector3:
	var inside := maxf(absf(at.x), absf(at.z)) < 69.0
	return Vector3(at.x, ground_height(at.x, at.z) if inside else -0.55, at.z)


func _place(model: String, at: Vector3, turn: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _mesh(model)
	node.position = at
	node.rotation.y = turn
	add_child(node)
	return node


func _mesh(model: String) -> Mesh:
	if _models.has("mesh_" + model):
		return _models["mesh_" + model]
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path(MODEL_DIR + model + ".glb")
	if document.append_from_file(path, state) != OK:
		push_error("Modell fehlt: " + path + " (erst modelle.py laufen lassen)")
		return null
	var scene := document.generate_scene(state)
	var source: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = source.mesh
	for i in mesh.get_surface_count():
		var is_glow: bool = mesh.surface_get_material(i).resource_name == "glow"
		mesh.surface_set_material(i, _glow if is_glow else _paint)
	scene.free()
	_models["mesh_" + model] = mesh
	return mesh
