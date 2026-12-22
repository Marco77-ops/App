class_name Atmosphere
## Wendet eine Licht-Stimmung aus data/moods.gd auf Sonne, Himmel und Nebel an.

## Welche Stimmung die Welt beim Aufbau bekommt. Werkzeuge können das vorher umstellen.
static var current: StringName = Moods.DEFAULT


static func preset(mood: StringName = current) -> Dictionary:
	return Moods.PRESETS.get(mood, Moods.PRESETS[Moods.DEFAULT])


static func apply(environment: Environment, sun: DirectionalLight3D, mood: StringName = current) -> void:
	var values := preset(mood)
	sun.rotation_degrees = Vector3(-values["sun_height"], values["sun_turn"], 0.0)
	sun.light_color = values["sun_color"]
	sun.light_energy = values["sun_energy"]

	var sky := environment.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = values["sky_top"]
	sky.sky_horizon_color = values["sky_horizon"]
	sky.ground_horizon_color = values["sky_horizon"]
	sky.ground_bottom_color = values["sky_horizon"]

	environment.ambient_light_color = values["ambient_color"]
	environment.ambient_light_energy = values["ambient_energy"]
	environment.fog_light_color = values["fog_color"]
	environment.fog_density = values["fog_density"]
