extends GutTest
## Unit-Tests für die Einstellungen: Grenzen, Speichern, Laden.

const TEST_FILE := "user://unit_test_settings.json"

var _real_path: String


func before_all() -> void:
	_real_path = Settings.save_path


func before_each() -> void:
	Settings.save_path = TEST_FILE
	_remove_file()
	Settings.reset()


func after_all() -> void:
	_remove_file()
	Settings.save_path = _real_path
	Settings.load_settings()
	Settings.apply()


func _remove_file() -> void:
	if FileAccess.file_exists(TEST_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))


func _write_file(text: String) -> void:
	var file := FileAccess.open(TEST_FILE, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_defaults() -> void:
	assert_eq(Settings.volume, Settings.DEFAULT_VOLUME)
	assert_eq(Settings.mouse_sensitivity, 1.0)
	assert_false(Settings.fullscreen)
	assert_true(Settings.shadows)


func test_volume_is_clamped() -> void:
	Settings.set_volume(7.0)
	assert_eq(Settings.volume, 1.0)
	Settings.set_volume(-1.0)
	assert_eq(Settings.volume, 0.0)


func test_volume_zero_mutes_master_bus() -> void:
	Settings.set_volume(0.0)
	assert_true(AudioServer.is_bus_mute(0))
	Settings.set_volume(0.5)
	assert_false(AudioServer.is_bus_mute(0))
	assert_almost_eq(AudioServer.get_bus_volume_db(0), linear_to_db(0.5), 0.01)


func test_mouse_sensitivity_is_clamped() -> void:
	Settings.set_mouse_sensitivity(99.0)
	assert_eq(Settings.mouse_sensitivity, Settings.MAX_MOUSE_SENSITIVITY)
	Settings.set_mouse_sensitivity(0.0)
	assert_eq(Settings.mouse_sensitivity, Settings.MIN_MOUSE_SENSITIVITY)


func test_every_change_emits_changed() -> void:
	watch_signals(Settings)
	Settings.set_volume(0.3)
	Settings.set_mouse_sensitivity(1.5)
	Settings.set_fullscreen(true)
	Settings.set_shadows(false)
	assert_signal_emit_count(Settings, "changed", 4)


func test_changes_are_saved_and_loaded() -> void:
	Settings.set_volume(0.25)
	Settings.set_mouse_sensitivity(2.0)
	Settings.set_fullscreen(true)
	Settings.set_shadows(false)
	Settings.reset()
	assert_true(Settings.load_settings())
	assert_almost_eq(Settings.volume, 0.25, 0.001)
	assert_almost_eq(Settings.mouse_sensitivity, 2.0, 0.001)
	assert_true(Settings.fullscreen)
	assert_false(Settings.shadows)


func test_load_without_file_keeps_defaults() -> void:
	assert_false(Settings.load_settings())
	assert_eq(Settings.volume, Settings.DEFAULT_VOLUME)


func test_load_broken_file_keeps_defaults() -> void:
	_write_file("kaputt {")
	assert_false(Settings.load_settings())
	assert_eq(Settings.volume, Settings.DEFAULT_VOLUME)


func test_load_clamps_impossible_values() -> void:
	_write_file('{"volume": 12, "mouse_sensitivity": -4}')
	assert_true(Settings.load_settings())
	assert_eq(Settings.volume, 1.0)
	assert_eq(Settings.mouse_sensitivity, Settings.MIN_MOUSE_SENSITIVITY)
