## Every menu and reward screen must work with a keyboard only and with a controller only.
## Runs the real main scene and drives it with key / joypad events.
extends GutTest

const MAIN := preload("res://game/main.tscn")

var main: Node


func before_each() -> void:
	main = MAIN.instantiate()
	add_child_autofree(main)
	await wait_process_frames(3)


func push(ev: InputEvent) -> void:
	get_tree().root.push_input(ev)


func press_key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		push(e)
	await wait_process_frames(2)


func press_pad(b: JoyButton) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = pressed
		push(e)
	await wait_process_frames(2)


func focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func start_with(confirm: Callable) -> void:
	assert_eq(main.world.phase, "title")
	assert_true(main.overlay.is_open(), "title screen is showing")
	assert_true(focused() is Button, "the start button has focus")
	await confirm.call()
	await wait_seconds(0.25)
	assert_eq(main.world.phase, "play")
	assert_false(main.overlay.is_open())


func pick_reward_with(right: Callable, confirm: Callable) -> void:
	main.world.wave = 1
	main.world.show_reward()
	await wait_process_frames(4)
	assert_true(main.overlay.is_open(), "reward screen is showing")
	assert_true(focused() is PickCard, "the first pick has focus")
	var options: Array = main.world.reward.options
	await right.call()
	var picks: Array = main.overlay._focusables()
	assert_eq(focused(), picks[1], "moved to the second pick")
	var before: int = main.world.loop.pocket.size()
	await confirm.call()
	await wait_process_frames(2)
	assert_eq(main.world.phase, "play")
	assert_eq(main.world.loop.order("pocket").back(), options[1], "the focused card was picked")
	assert_eq(main.world.loop.pocket.size(), mini(3, before + 1))


func game_over_with(confirm: Callable) -> void:
	main.world.game_over()
	await wait_process_frames(4)
	assert_true(main.overlay.is_open(), "game over screen is showing")
	assert_true(focused() is Button, "Dream again has focus")
	await confirm.call()
	await wait_seconds(0.25)
	assert_eq(main.world.phase, "play")
	assert_eq(main.world.wave, 1, "a fresh run")


func test_keyboard_only() -> void:
	await start_with(func(): await press_key(KEY_ENTER))
	await pick_reward_with(func(): await press_key(KEY_RIGHT), func(): await press_key(KEY_ENTER))
	await game_over_with(func(): await press_key(KEY_SPACE))


func test_controller_only() -> void:
	await start_with(func(): await press_pad(JOY_BUTTON_A))
	await pick_reward_with(func(): await press_pad(JOY_BUTTON_DPAD_RIGHT), func(): await press_pad(JOY_BUTTON_A))
	await game_over_with(func(): await press_pad(JOY_BUTTON_A))


func test_menu_hints_follow_the_device() -> void:
	await press_key(KEY_DOWN)
	assert_eq(main.router.device, "kbm")
	await press_pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(main.router.device, "pad")
	var lines: Array = main._title_lines()
	assert_string_contains(lines[0], "Left stick")
	await wait_process_frames(3)
	assert_true(focused() is Button, "focus survives the rebuild")
