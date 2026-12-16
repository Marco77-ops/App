class_name Atmosphere
## Wendet eine Licht-Stimmung aus data/moods.gd auf Sonne, Himmel und Nebel an.

## Welche Stimmung die Welt beim Aufbau bekommt. Werkzeuge können das vorher umstellen.
static var current: StringName = Moods.DEFAULT


static func apply(environment: Environment, sun: DirectionalLight3D, mood: StringName = current) -> void:
	var preset: Dictionary = Moods.PRESETS.get(mood, Moods.PRESETS[Moods.DEFAULT])
	sun.rotation_degrees = Vector3(-preset["sun_height"], preset["sun_turn"], 0.0)
	sun.light_color = preset["sun_color"]
	sun.light_energy = preset["sun_energy"]

	var sky := environment.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = preset["sky_top"]
	sky.sky_horizon_color = preset["sky_horizon"]
	sky.ground_horizon_color = preset["sky_horizon"]
	sky.ground_bottom_color = preset["sky_horizon"]

	environment.ambient_light_color = preset["ambient_color"]
	environment.ambient_light_energy = preset["ambient_energy"]
	environment.fog_light_color = preset["fog_color"]
	environment.fog_density = preset["fog_density"]
