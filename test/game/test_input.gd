## The input layer: every device must reach the same Loop order through the same actions.
extends GutTest

const START := ["rain", "frost", "moth_swarm", "avalanche"]
## Select slot 2, swap it with slot 4, release.
const SWAPPED_2_4 := ["rain", "avalanche", "moth_swarm", "frost"]

var world: World
var layout: UiLayout
var router: InputRouter


func before_all() -> void:
	Bindings.apply()


func before_each() -> void:
	world = World.new(1234)
	world.start()
	layout = UiLayout.new()
	layout.update(844, 390, world.loop.slots.size())
	router = InputRouter.new(world, layout)


# ---------- event helpers ----------
func center(zone: String, i: int) -> Vector2:
	return layout.slot_rect(zone, i).get_center()


func touch(idx: int, pressed: bool, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.pressed = pressed
	e.position = p
	router.handle(e)


func touch_drag(idx: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = p
	router.handle(e)


func mouse(pressed: bool, p: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = p
	router.handle(e)


func mouse_move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.relative = Vector2(10, 0)
	router.handle(e)


func key(code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	router.handle(e)


func tap_key(code: Key) -> void:
	key(code, true)
	key(code, false)


func pad_button(b: JoyButton, pressed := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = pressed
	router.handle(e)


func tap_pad(b: JoyButton) -> void:
	pad_button(b, true)
	pad_button(b, false)


func pad_axis(axis: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	router.handle(e)


# ---------- the same sequence from every device ----------
func swap_2_4_by(device: String) -> void:
	match device:
		"touch":
			touch(0, true, center("loop", 1))
			assert_true(world.slow, "touch: holding a card slows time")
			touch_drag(0, center("loop", 3))
			touch(0, false, center("loop", 3))
		"mouse":
			mouse(true, center("loop", 1))
			assert_true(world.slow, "mouse: holding a card slows time")
			mouse_move(center("loop", 3))
			mouse(false, center("loop", 3))
		"keyboard":
			tap_key(KEY_2)
			assert_true(world.slow, "keyboard: a selected card slows time")
			tap_key(KEY_4)
		"controller":
			pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
			assert_true(world.slow, "controller: the trigger slows time")
			tap_pad(JOY_BUTTON_DPAD_RIGHT)
			tap_pad(JOY_BUTTON_A)
			tap_pad(JOY_BUTTON_DPAD_RIGHT)
			tap_pad(JOY_BUTTON_DPAD_RIGHT)
			tap_pad(JOY_BUTTON_A)
			pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)


func test_every_device_gives_the_same_loop_order() -> void:
	var results := {}
	for device in ["touch", "mouse", "keyboard", "controller"]:
		before_each()
		assert_eq(world.loop.order(), START)
		swap_2_4_by(device)
		results[device] = world.loop.order()
		assert_eq(results[device], SWAPPED_2_4, device)
		assert_false(world.slow, "%s: time resumes after the swap" % device)
		assert_eq(world.loop.order("pocket"), ["lamp", "updraft", "falling_piano"], "%s: Pocket untouched" % device)
	assert_eq(results.touch, results.mouse)
	assert_eq(results.mouse, results.keyboard)
	assert_eq(results.keyboard, results.controller)


func test_every_device_swaps_loop_and_pocket_the_same_way() -> void:
	var want := ["updraft", "frost", "moth_swarm", "avalanche"]
	var want_pocket := ["lamp", "rain", "falling_piano"]
	for device in ["touch", "mouse", "keyboard", "controller"]:
		before_each()
		match device:
			"touch":
				touch(3, true, center("loop", 0))
				touch(3, false, center("pocket", 1))
			"mouse":
				mouse(true, center("loop", 0))
				mouse(false, center("pocket", 1))
			"keyboard":
				tap_key(KEY_1)
				tap_key(KEY_X)
			"controller":
				pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.9)
				tap_pad(JOY_BUTTON_A) # cursor starts on slot 1
				tap_pad(JOY_BUTTON_DPAD_UP) # up to the bottom of the Pocket
				tap_pad(JOY_BUTTON_DPAD_UP)
				tap_pad(JOY_BUTTON_A)
				pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		assert_eq(world.loop.order(), want, device)
		assert_eq(world.loop.order("pocket"), want_pocket, device)


func test_releasing_a_drag_over_nothing_cancels() -> void:
	touch(0, true, center("loop", 1))
	touch(0, false, Vector2(300, 100))
	assert_eq(world.loop.order(), START)
	assert_false(world.slow)
	mouse(true, center("loop", 2))
	mouse(false, Vector2(200, 50))
	assert_eq(world.loop.order(), START)


func test_selecting_the_same_slot_twice_puts_it_back() -> void:
	tap_key(KEY_3)
	tap_key(KEY_3)
	assert_eq(world.loop.order(), START)
	assert_false(world.slow)


func test_back_cancels_a_keyboard_selection() -> void:
	tap_key(KEY_2)
	assert_true(world.slow)
	tap_key(KEY_ESCAPE)
	assert_false(world.slow)
	tap_key(KEY_4)
	tap_key(KEY_ESCAPE)
	assert_eq(world.loop.order(), START, "after back, the next key starts a new selection")


func test_empty_slots_cant_be_picked_up() -> void:
	tap_key(KEY_7) # only 4 Loop slots
	assert_false(world.slow)
	assert_null(router.control.held)


func test_releasing_the_trigger_drops_a_held_card() -> void:
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	tap_pad(JOY_BUTTON_A)
	assert_not_null(router.control.held)
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	assert_null(router.control.held)
	assert_false(world.slow)
	assert_eq(world.loop.order(), START)


func test_slow_time_without_a_card() -> void:
	key(KEY_Q, true)
	assert_true(world.slow, "Q held slows time")
	key(KEY_Q, false)
	assert_false(world.slow)
	mouse(true, Vector2(500, 150), MOUSE_BUTTON_RIGHT)
	assert_true(world.slow, "right mouse held slows time")
	mouse(false, Vector2(500, 150), MOUSE_BUTTON_RIGHT)
	assert_false(world.slow)


func test_holding_slow_time_and_a_card_together() -> void:
	key(KEY_Q, true)
	tap_key(KEY_1)
	tap_key(KEY_2)
	assert_true(world.slow, "Q is still held after the swap")
	key(KEY_Q, false)
	assert_false(world.slow)
	assert_eq(world.loop.order(), ["frost", "rain", "moth_swarm", "avalanche"])


func test_dash_from_every_device() -> void:
	var presses := {
		"space": func(): tap_key(KEY_SPACE),
		"shift": func(): tap_key(KEY_SHIFT),
		"pad_a": func(): tap_pad(JOY_BUTTON_A),
		"dash_button": func(): touch(0, true, layout.dash_c),
		"right_half_tap": func(): touch(1, true, Vector2(600, 150)),
	}
	for name in presses:
		before_each()
		presses[name].call()
		assert_gt(world.P.dcd, 0.0, "%s dashes" % name)


func test_a_picks_instead_of_dashing_while_the_trigger_is_held() -> void:
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	tap_pad(JOY_BUTTON_A)
	assert_eq(world.P.dcd, 0.0)
	assert_not_null(router.control.held)


func test_touch_joystick_and_keyboard_move() -> void:
	touch(0, true, Vector2(100, 200))
	touch_drag(0, Vector2(100 + 110, 200))
	assert_almost_eq(router.move_vector().x, 1.0, 0.001, "joystick is capped at full speed")
	touch_drag(0, Vector2(100 + 27.5, 200))
	assert_almost_eq(router.move_vector().x, 0.5, 0.001)
	touch(0, false, Vector2(127.5, 200))
	assert_null(router.joy.id)


func test_web_touch_identifiers_keep_their_own_joystick() -> void:
	var origin := Vector2(90, 190)
	for id in [-1, -1738566069, 1738566069, 1000]:
		touch(id, true, origin)
		touch_drag(id, origin + Vector2.RIGHT * InputRouter.JOY_FULL)
		mouse_move(origin)
		touch(42, true, layout.dash_c)
		touch(42, false, layout.dash_c)
		assert_eq(router.move_vector(), Vector2.RIGHT, "touch %d stays held" % id)
		touch(id, false, origin)
		assert_eq(router.move_vector(), Vector2.ZERO)


func test_controller_cursor_moves_between_loop_and_pocket() -> void:
	var c := router.control
	pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	assert_eq(c.cursor, {"zone": "loop", "i": 0})
	tap_pad(JOY_BUTTON_DPAD_LEFT)
	assert_eq(c.cursor.i, 0, "clamped at the first slot")
	for k in 3:
		tap_pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(c.cursor, {"zone": "loop", "i": 3})
	tap_pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(c.cursor, {"zone": "pocket", "i": 2}, "right from the last slot goes to the Pocket")
	tap_pad(JOY_BUTTON_DPAD_UP)
	assert_eq(c.cursor, {"zone": "pocket", "i": 1})
	tap_pad(JOY_BUTTON_DPAD_DOWN)
	tap_pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(c.cursor, {"zone": "loop", "i": 3}, "down from the Pocket's bottom goes back to the Loop")


func test_input_method_follows_the_last_device_used() -> void:
	watch_signals(router)
	tap_key(KEY_W)
	assert_eq(router.device, "kbm")
	tap_pad(JOY_BUTTON_B)
	assert_eq(router.device, "pad")
	touch(0, true, Vector2(100, 100))
	assert_eq(router.device, "touch")
	mouse(true, Vector2(500, 100))
	assert_eq(router.device, "kbm")
	assert_signal_emit_count(router, "device_changed", 4)
	pad_axis(JOY_AXIS_LEFT_X, 0.1) # stick drift doesn't count
	assert_eq(router.device, "kbm")


func test_touch_emulated_mouse_events_are_ignored() -> void:
	router.device = "touch"
	var e := InputEventMouseButton.new()
	e.device = InputRouter.EMULATED
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = center("loop", 0)
	router.handle(e)
	assert_eq(router.device, "touch")
	assert_null(router.drag)
	assert_false(world.slow)


func test_no_gameplay_input_outside_play() -> void:
	world.phase = "reward"
	tap_key(KEY_1)
	tap_key(KEY_2)
	touch(0, true, center("loop", 0))
	touch(0, false, center("loop", 1))
	assert_eq(world.loop.order(), START)


func test_bindings_file_covers_every_action() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "dash", "slow_time", "confirm", "back",
			"cursor_left", "cursor_right", "cursor_up", "cursor_down", "pocket_1", "pocket_2", "pocket_3"]:
		assert_true(InputMap.has_action(a), a)
		assert_gt(InputMap.action_get_events(a).size(), 0, a)
	for k in 8:
		assert_true(InputMap.has_action("slot_%d" % (k + 1)))
	assert_eq(Bindings.label("dash", "kbm"), "Space")
	assert_eq(Bindings.label("dash", "pad"), "A")
	assert_eq(Bindings.label("slow_time", "pad"), "LT")
