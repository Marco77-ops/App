class_name InputSetup
## Tastenbelegung. Sie steht im Code, damit project.godot klein und lesbar bleibt.

const KEYS := {
	&"move_forward": KEY_W,
	&"move_back": KEY_S,
	&"move_left": KEY_A,
	&"move_right": KEY_D,
	&"sprint": KEY_SHIFT,
	&"interact": KEY_E,
	&"drop": KEY_G,
	&"sled": KEY_R,
	&"driver": KEY_F,
}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, event)
