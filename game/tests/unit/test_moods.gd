extends GutTest
## Prüft die Licht-Stimmungen: alle vollständig, und Anwenden ändert wirklich Sonne und Nebel.


func test_default_exists() -> void:
	assert_true(Moods.PRESETS.has(Moods.DEFAULT))


func test_all_presets_have_the_same_fields() -> void:
	var wanted: Array = Moods.PRESETS[Moods.DEFAULT].keys()
	for mood: StringName in Moods.PRESETS:
		for field: String in wanted:
			assert_true(Moods.PRESETS[mood].has(field), "%s hat %s" % [mood, field])


func test_apply_changes_sun_and_fog() -> void:
	var environment := Environment.new()
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	Atmosphere.apply(environment, sun, &"abend")
	var preset: Dictionary = Moods.PRESETS[&"abend"]
	assert_eq(sun.light_color, preset["sun_color"])
	assert_almost_eq(sun.rotation_degrees.x, -preset["sun_height"], 0.01)
	assert_almost_eq(environment.fog_density, preset["fog_density"], 0.0001)
	sun.free()


func test_unknown_mood_falls_back_to_default() -> void:
	var environment := Environment.new()
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	Atmosphere.apply(environment, sun, &"gibt_es_nicht")
	assert_almost_eq(environment.fog_density, Moods.PRESETS[Moods.DEFAULT]["fog_density"], 0.0001)
	sun.free()
