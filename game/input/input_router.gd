## The one input layer. Turns raw events from any device into game actions:
## move, dash, slow time, select / swap a card, confirm, back.
## It is the only code that knows which device is in use, and it tracks the last one used
## ("touch", "kbm" for mouse + keyboard, "pad") so hints can follow.
class_name InputRouter
extends RefCounted

signal device_changed(device: String)
## The player asked for the next camera view (pill, V key or pad Y).
signal view_toggled
signal menu_requested

const MOUSE_ID := 1 << 32 # Outside the signed 32-bit ScreenTouch.index range.
const EMULATED := -1 # InputEvent device id for mouse events Godot emulates from touch
const JOY_FULL := 55.0 # joystick deflection for full speed (reference build)
const CURSOR := {
	"cursor_left": Vector2i(-1, 0), "cursor_right": Vector2i(1, 0),
	"cursor_up": Vector2i(0, -1), "cursor_down": Vector2i(0, 1),
}

var world: World
var layout: UiLayout
var control: LoopControl
var device := "touch"
## Web touch identifiers are opaque signed integers. Only null means released.
var joy := {"id": null, "o": Vector2.ZERO, "p": Vector2.ZERO}
## Card being dragged: { id, zone, i, p } or null.
var drag = null
var _pad_slow := false
var _hold_slow := false


func _init(w: World, l: UiLayout) -> void:
	world = w
	layout = l
	control = LoopControl.new(w)


## Track the last device used. Call it for every event, including ones the menus consume.
func note_device(ev: InputEvent) -> void:
	var d := ""
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		d = "touch"
	elif ev is InputEventMouseButton and ev.device != EMULATED:
		d = "kbm"
	elif ev is InputEventMouseMotion and ev.device != EMULATED and ev.relative.length() > 3.0:
		d = "kbm"
	elif ev is InputEventKey:
		d = "kbm"
	elif ev is InputEventJoypadButton:
		d = "pad"
	elif ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.4:
		d = "pad"
	if d != "" and d != device:
		device = d
		device_changed.emit(d)


## Handle one gameplay event. Returns true when it was used.
func handle(ev: InputEvent) -> bool:
	note_device(ev)
	if world.phase not in ["play", "sanctuary"]:
		return false
	# Pointers: touch, and the real mouse's left button (emulated mouse events are ignored).
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_pointer_down(ev.index, ev.position, true)
		else:
			_pointer_up(ev.index, ev.position)
		return true
	if ev is InputEventScreenDrag:
		_pointer_move(ev.index, ev.position)
		return true
	if ev is InputEventMouseButton and ev.device != EMULATED and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_pointer_down(MOUSE_ID, ev.position, false)
		else:
			_pointer_up(MOUSE_ID, ev.position)
		return true
	if ev is InputEventMouseMotion:
		if ev.device != EMULATED:
			_pointer_move(MOUSE_ID, ev.position)
		return false
	if ev is InputEventKey and ev.is_echo():
		return false

	if world.phase == "sanctuary":
		return false

	# Actions.
	var from_pad := ev is InputEventJoypadButton or ev is InputEventJoypadMotion
	if ev.is_action("slow_time"):
		var on := ev.is_action_pressed("slow_time")
		if from_pad:
			if on != _pad_slow:
				_pad_slow = on
				if on:
					control.begin_cursor()
				else:
					control.end_cursor()
		elif on != _hold_slow:
			_hold_slow = on
			if on:
				control.begin_hold()
			else:
				control.end_hold()
		return true
	if control.cursor_on:
		for a in CURSOR:
			if ev.is_action_pressed(a):
				control.move_cursor(CURSOR[a])
				return true
		if ev.is_action_pressed("confirm"):
			control.confirm_cursor()
			return true
	if ev.is_action_pressed("dash"):
		world.dash()
		return true
	for k in 8:
		if ev.is_action_pressed("slot_%d" % (k + 1)):
			control.select("loop", k)
			return true
	for k in LoopControl.POCKET_SIZE:
		if ev.is_action_pressed("pocket_%d" % (k + 1)):
			control.select("pocket", k)
			return true
	if ev.is_action_pressed("toggle_view"):
		view_toggled.emit()
		return true
	if ev.is_action_pressed("back"):
		control.cancel()
		return true
	return false


## Movement for this frame: the touch joystick when it's active, else keys / left stick.
func move_vector() -> Vector2:
	if joy.id != null:
		return ((joy.p - joy.o) / JOY_FULL).limit_length(1.0)
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


## Let go of everything (a menu opened, the phone rotated).
func cancel_all() -> void:
	drag = null
	joy.id = null
	_pad_slow = false
	_hold_slow = false
	control.reset()
	world.end_slow()


## The card the player is looking at (dragged, held or under the controller cursor), or "".
func focus_card() -> String:
	var at = null
	if drag != null:
		at = drag
	elif control.held != null:
		at = control.held
	elif control.cursor_on:
		at = control.cursor
	if at == null or not control.has_card(at.zone, at.i):
		return ""
	return world.loop.list(at.zone)[at.i].id


func _pointer_down(id: int, p: Vector2, touch: bool) -> void:
	if layout.menu_btn.has_point(p):
		menu_requested.emit()
		return
	if world.phase == "sanctuary":
		if p.x < layout.W * 0.5 and joy.id == null:
			joy = {"id": id, "o": p, "p": p}
		return
	if layout.on_view_btn(p):
		view_toggled.emit()
		return
	if layout.on_dash(p):
		world.dash()
		return
	var hit = layout.card_at(p)
	if hit != null:
		if drag == null and control.has_card(hit.zone, hit.i):
			drag = {"id": id, "zone": hit.zone, "i": hit.i, "p": p}
			control.begin_drag(hit.zone, hit.i)
		return
	# Left half: floating joystick. Right half: dash. (The mouse works like a finger here too.)
	if p.x < layout.W * 0.5:
		if joy.id == null:
			joy = {"id": id, "o": p, "p": p}
	elif not layout.in_cards_area(p):
		world.dash()


func _pointer_move(id: int, p: Vector2) -> void:
	if id == joy.id:
		joy.p = p
	if drag != null and id == drag.id:
		drag.p = p


func _pointer_up(id: int, p: Vector2) -> void:
	if id == joy.id:
		joy.id = null
	if drag != null and id == drag.id:
		drag = null
		control.end_drag(layout.card_at(p))
