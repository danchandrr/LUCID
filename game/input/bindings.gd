## Loads game/input/bindings.json into Godot's InputMap.
## Game code only ever asks about actions (move, dash, slow_time, slot_N, ...), never about devices.
class_name Bindings
extends RefCounted

const PATH := "res://game/input/bindings.json"

const BUTTONS := {
	"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y,
	"back": JOY_BUTTON_BACK, "start": JOY_BUTTON_START,
	"left_shoulder": JOY_BUTTON_LEFT_SHOULDER, "right_shoulder": JOY_BUTTON_RIGHT_SHOULDER,
	"left_stick": JOY_BUTTON_LEFT_STICK, "right_stick": JOY_BUTTON_RIGHT_STICK,
	"dpad_up": JOY_BUTTON_DPAD_UP, "dpad_down": JOY_BUTTON_DPAD_DOWN,
	"dpad_left": JOY_BUTTON_DPAD_LEFT, "dpad_right": JOY_BUTTON_DPAD_RIGHT,
}
const AXES := {
	"left_x": JOY_AXIS_LEFT_X, "left_y": JOY_AXIS_LEFT_Y,
	"right_x": JOY_AXIS_RIGHT_X, "right_y": JOY_AXIS_RIGHT_Y,
	"trigger_left": JOY_AXIS_TRIGGER_LEFT, "trigger_right": JOY_AXIS_TRIGGER_RIGHT,
}
const MOUSE := {"left": MOUSE_BUTTON_LEFT, "right": MOUSE_BUTTON_RIGHT, "middle": MOUSE_BUTTON_MIDDLE}
## Our actions that also drive Godot's menu navigation.
const UI_EXTRAS := {"confirm": "ui_accept", "back": "ui_cancel"}

static var data := {}


static func load_data(path := PATH) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "Can't open %s" % path)
	var d = JSON.parse_string(f.get_as_text())
	assert(d is Dictionary and d.has("actions"), "%s needs an 'actions' table" % path)
	return d


## (Re)build every action from the bindings file. Safe to call more than once.
static func apply(path := PATH) -> void:
	data = load_data(path)
	for action in data.actions:
		var dz: float = data.get("trigger_threshold", 0.5) if action == "slow_time" else data.get("deadzone", 0.25)
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, dz)
		for spec in data.actions[action]:
			var ev := make_event(spec)
			InputMap.action_add_event(action, ev)
			if UI_EXTRAS.has(action) and not InputMap.action_has_event(UI_EXTRAS[action], ev):
				InputMap.action_add_event(UI_EXTRAS[action], ev)


static func make_event(spec: Dictionary) -> InputEvent:
	var ev: InputEvent
	if spec.has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(spec.key)
		assert(k.physical_keycode != KEY_NONE, "Unknown key '%s'" % spec.key)
		ev = k
	elif spec.has("button"):
		assert(BUTTONS.has(spec.button), "Unknown button '%s'" % spec.button)
		var b := InputEventJoypadButton.new()
		b.button_index = BUTTONS[spec.button]
		ev = b
	elif spec.has("axis"):
		assert(AXES.has(spec.axis), "Unknown axis '%s'" % spec.axis)
		var a := InputEventJoypadMotion.new()
		a.axis = AXES[spec.axis]
		a.axis_value = float(spec.get("dir", 1))
		ev = a
	elif spec.has("mouse"):
		assert(MOUSE.has(spec.mouse), "Unknown mouse button '%s'" % spec.mouse)
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE[spec.mouse]
		ev = m
	else:
		assert(false, "Binding needs key, button, axis or mouse: %s" % spec)
		return null
	ev.device = -1 # any device
	return ev


## Human-readable key/button for a hint, e.g. "Space" or "A".
static func label(action: String, device: String) -> String:
	if data.is_empty() or not data.actions.has(action):
		return ""
	for spec in data.actions[action]:
		if device == "pad" and spec.has("button"):
			return str(spec.button).to_upper().replace("DPAD_", "D-pad ")
		if device == "pad" and spec.has("axis"):
			return "LT" if spec.axis == "trigger_left" else ("RT" if spec.axis == "trigger_right" else str(spec.axis))
		if device != "pad" and spec.has("key"):
			return str(spec.key)
	return ""
