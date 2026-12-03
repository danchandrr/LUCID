## Every menu and reward screen must work with a keyboard only and with a controller only.
## Runs the real main scene and drives it with key / joypad events.
extends GutTest

const MAIN := preload("res://game/main.tscn")

var previous_settings_path: String
var main: Node
var previous_log_path: String


func before_each() -> void:
	previous_settings_path = Settings.path
	Settings.path = "user://gut_menu_settings_%s.cfg" % ResourceUID.create_id()
	previous_log_path = RunLog.path
	RunLog.path = "user://gut_menu_log_%s.json" % ResourceUID.create_id()
	main = MAIN.instantiate()
	add_child_autofree(main)
	await wait_process_frames(3)


func after_each() -> void:
	if FileAccess.file_exists(RunLog.path):
		DirAccess.remove_absolute(RunLog.path)
	RunLog.path = previous_log_path
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	Settings.path = previous_settings_path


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
	assert_true(main._end_blocks("").any(func(block): return block.text == "Run seed %d" % main.world.rng.seed_value))
	assert_true(focused() is Button, "Sanctuary return has focus")
	await confirm.call()
	await wait_seconds(0.25)
	assert_eq(main.world.phase, "sanctuary")
	assert_true(Settings.get_value("progress", "sanctuary", false))


func test_keyboard_only() -> void:
	await start_with(func(): await press_key(KEY_ENTER))
	await pick_reward_with(func(): await press_key(KEY_RIGHT), func(): await press_key(KEY_ENTER))
	await game_over_with(func(): await press_key(KEY_SPACE))


func test_boss_practice_entry_retry_and_return_to_normal_run() -> void:
	var entry := _title_button("Boss practice")
	assert_not_null(entry)
	entry.grab_focus()
	await press_key(KEY_ENTER)
	await wait_seconds(0.25)
	assert_true(main.world.is_boss_room())
	assert_eq(main.world.spawn_q[0].type, "phobetor")
	main.world.game_over()
	await wait_process_frames(4)
	assert_eq(focused().text, "Retry Phobetor")
	await press_key(KEY_ENTER)
	await wait_seconds(0.25)
	assert_eq(main.world.practice_boss, "phobetor")
	assert_eq(main.world.P.hp, World.TUNING.hearts)
	main.world.room_cleared()
	await wait_process_frames(4)
	assert_eq(main.world.phase, "cleared")
	assert_false(FileAccess.file_exists(RunLog.path))
	_title_button("Title screen").grab_focus()
	await press_key(KEY_ENTER)
	await start_with(func(): await press_key(KEY_ENTER))
	assert_eq(main.world.practice_boss, "")
	assert_false(main.world.is_boss_room())


func test_dodge_practice_picker_entry_and_retry() -> void:
	var w: World = main.world
	_title_button("Dodge practice").pressed.emit()
	for id: String in World.DODGE_ENEMIES:
		var label: String = World.DODGE_ENEMIES[id]
		_title_button(label).grab_focus()
		await press_key(KEY_ENTER)
		await wait_seconds(0.25)
		assert_eq(w.practice_enemy, id)
		assert_eq(w.enemies.size(), 1)
		assert_eq(w.enemies[0].type, id)
		assert_true(w.spawn_q.is_empty() and w.peril_kinds.is_empty())
		w.game_over()
		await wait_process_frames(4)
		assert_eq(focused().text, "Retry " + label)
		await press_key(KEY_ENTER)
		await wait_seconds(0.25)
		assert_eq(w.practice_enemy, id)
		assert_eq(w.P.hp, World.TUNING.hearts)
		main._run_action("pause")
		_title_button("Choose enemy").pressed.emit()
	assert_false(FileAccess.file_exists(RunLog.path))
	_title_button("Title screen").pressed.emit()
	await wait_process_frames(4)
	await start_with(func(): await press_key(KEY_ENTER))
	assert_eq(w.practice_enemy, "")
	assert_eq(w.loop.order("loop"), World.START_LOOP)


func test_dodge_practice_signature_attacks() -> void:
	var w: World = main.world
	for id: String in World.DODGE_ENEMIES:
		w.start_dodge_practice(id)
		var foe: SimEnemy = w.enemies[0]
		var saw_tell := false
		var fired := false
		var target := Vector2.ZERO
		var slot := -1
		for frame in 3600:
			w.update(1.0 / 60.0, Vector2.ZERO)
			if foe.st == "tell":
				saw_tell = true
				target = Vector2(foe.ax, foe.ay)
				slot = foe.slot
			match id:
				"mare", "alp":
					fired = foe.st == "act" and w.P.hp < World.TUNING.hearts
				"oneiroi":
					fired = foe.copy == "lamp" and w.eproj.any(func(q): return q.kind == "mimic" and q.card == "lamp")
				"old_hag":
					fired = w.zones.any(func(z): return z.type == "hag_circle" and z.knot.pos() == target)
				"makura_gaeshi":
					fired = w.loop.flips.has(slot)
			if fired or w.phase != "play":
				break
		assert_true(saw_tell, id + " winds up")
		assert_true(fired, id + " resolves its signature attack")
		assert_eq(foe.hp, foe.max_hp)


func _finger(index: int, down: bool, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	event.position = at
	get_viewport().push_input(event, true)


func test_joystick_moves_sleeper_and_survives_second_finger_dash() -> void:
	await start_with(func(): await press_key(KEY_ENTER))
	main.view.set_mode("top")
	var origin: Vector2 = main.layout.bar.position + Vector2(8, 8)
	var start_x: float = main.world.P.x
	var stick_id := -1738566069
	_finger(stick_id, true, origin)
	var motion := InputEventScreenDrag.new()
	motion.index = stick_id
	motion.position = origin + Vector2.RIGHT * InputRouter.JOY_FULL
	get_viewport().push_input(motion, true)
	await wait_process_frames(3)
	assert_gt(main.world.P.x, start_x, "a drag from unused strip space moves the Sleeper")
	_finger(1, true, main.layout.dash_c)
	assert_gt(main.world.P.dcd, 0.0)
	_finger(1, false, main.layout.dash_c)
	assert_eq(main.router.move_vector(), Vector2.RIGHT)
	_finger(stick_id, false, motion.position)
	assert_eq(main.router.move_vector(), Vector2.ZERO)


func test_controller_only() -> void:
	await start_with(func(): await press_pad(JOY_BUTTON_A))
	await pick_reward_with(func(): await press_pad(JOY_BUTTON_DPAD_RIGHT), func(): await press_pad(JOY_BUTTON_A))
	await game_over_with(func(): await press_pad(JOY_BUTTON_A))


func _title_button(text: String) -> Button:
	for b in main.overlay._focusables():
		if b is Button and b.text.begins_with(text):
			return b
	return null


func test_camera_toggle_from_title_and_in_play() -> void:
	main.view.set_mode("top")
	_title_button("Display").grab_focus()
	await press_key(KEY_ENTER)
	assert_eq(focused(), _title_button("Camera"))
	await press_key(KEY_ENTER)
	assert_eq(main.view.mode, "iso")
	assert_eq(focused(), _title_button("Camera"), "focus stays on the button")
	assert_string_contains(focused().text, "¾ iso")
	await press_key(KEY_ESCAPE)
	await start_with(func(): await press_key(KEY_ENTER))
	await press_key(KEY_V)
	assert_eq(main.view.mode, "three_quarter", "V cycles in play")
	await press_pad(JOY_BUTTON_Y)
	assert_eq(main.view.mode, "top", "pad Y cycles in play")
	assert_eq(Settings.get_value("view", "mode"), "top", "the choice is saved")


func test_pause_resume_and_abandon_from_play_and_reward() -> void:
	await start_with(func(): await press_key(KEY_ENTER))
	await press_pad(JOY_BUTTON_START)
	var elapsed: float = main.world.run_time
	await wait_process_frames(4)
	assert_eq(main.world.run_time, elapsed)
	assert_eq(focused().text, "Resume")
	await press_key(KEY_P)
	assert_false(main.overlay.is_open())
	var touch_pos: Vector2 = main.layout.menu_btn.get_center()
	_finger(0, true, touch_pos)
	_finger(0, false, touch_pos)
	await wait_process_frames(3)
	assert_eq(main.overlay.key, "pause")
	_title_button("Abandon run").pressed.emit()
	await wait_process_frames(3)
	await start_with(func(): await press_key(KEY_ENTER))
	main.world.show_reward()
	await wait_process_frames(4)
	_title_button("Run menu").pressed.emit()
	await wait_process_frames(3)
	_title_button("Abandon run").pressed.emit()
	assert_eq(main.world.phase, "title")
	assert_false(FileAccess.file_exists(RunLog.path))


func test_visual_bible_with_keyboard_and_controller() -> void:
	for dev in ["kbm", "pad"]:
		var down := (func(): await press_key(KEY_DOWN)) if dev == "kbm" else (func(): await press_pad(JOY_BUTTON_DPAD_DOWN))
		var up := (func(): await press_key(KEY_UP)) if dev == "kbm" else (func(): await press_pad(JOY_BUTTON_DPAD_UP))
		var right := (func(): await press_key(KEY_RIGHT)) if dev == "kbm" else (func(): await press_pad(JOY_BUTTON_DPAD_RIGHT))
		var ok := (func(): await press_key(KEY_ENTER)) if dev == "kbm" else (func(): await press_pad(JOY_BUTTON_A))
		var back := (func(): await press_key(KEY_ESCAPE)) if dev == "kbm" else (func(): await press_pad(JOY_BUTTON_B))
		# switching device rebuilds the menu's hints; let that settle first
		await up.call()
		await wait_process_frames(2)
		await down.call()
		await down.call()
		assert_eq(focused(), _title_button("Visual bible"), dev)
		await ok.call()
		await wait_process_frames(3)
		assert_true(main.bible.is_open(), "%s opens the page" % dev)
		assert_false(main.overlay.is_open())
		assert_eq(focused(), main.bible.sections[0], "the first section has focus")
		await down.call()
		assert_ne(focused(), main.bible.sections[0], "%s moves through the sections" % dev)
		await up.call()
		await up.call()
		assert_true(focused() is Button, "%s reaches the toolbar" % dev)
		for i in 4:
			if focused() == main.bible.buttons[1]:
				break
			await right.call()
		assert_eq(focused(), main.bible.buttons[1], "%s reaches the Silhouette toggle" % dev)
		await ok.call()
		assert_true(main.bible.silhouette, "%s turns silhouettes on" % dev)
		await ok.call()
		assert_false(main.bible.silhouette)
		await back.call()
		await wait_process_frames(3)
		assert_false(main.bible.is_open(), "%s closes the page" % dev)
		assert_true(main.overlay.is_open(), "back on the title screen")
		assert_true(focused() is Button)


func test_menu_hints_follow_the_device() -> void:
	await press_key(KEY_DOWN)
	assert_eq(main.router.device, "kbm")
	await press_pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(main.router.device, "pad")
	var lines: Array = main._title_lines()
	assert_string_contains(lines[0], "Left stick")
	await wait_process_frames(3)
	assert_true(focused() is Button, "focus survives the rebuild")


func test_victory_return_reopens_and_portal_starts_fresh() -> void:
	await start_with(func(): await press_key(KEY_ENTER))
	while not main.world.is_last_room():
		main.world.start_room()
	main.world.room_cleared()
	await wait_process_frames(3)
	assert_eq(main.world.phase, "cleared")
	assert_eq(main.run_book.clears, 1)
	_title_button("Return to Sanctuary").pressed.emit()
	assert_eq(main.world.phase, "sanctuary")
	main.queue_free()
	await wait_process_frames(2)
	main = MAIN.instantiate()
	add_child_autofree(main)
	await wait_process_frames(3)
	assert_eq(main.world.phase, "sanctuary")
	assert_false(main.overlay.is_open())
	var stick := Vector2(170, 180)
	_finger(1, true, stick)
	var motion := InputEventScreenDrag.new()
	motion.index = 1
	motion.position = stick + Vector2.UP * InputRouter.JOY_FULL
	get_viewport().push_input(motion, true)
	for frame in 100:
		main.world.update(0.016, main.router.move_vector())
		if main.world.nearby_sanctuary_marker() == "baku":
			break
	await wait_process_frames(3)
	assert_eq(main.menu_page, "baku")
	_finger(1, false, motion.position)
	_title_button("Stand up").pressed.emit()
	await wait_process_frames(3)
	assert_false(main.overlay.is_open())
	for frame in 220:
		var toward := World.PORTAL - Vector2(main.world.P.x, main.world.P.y)
		main.world.update(0.016, toward.normalized())
		if main.world.nearby_sanctuary_marker() == "portal":
			break
	await wait_process_frames(3)
	assert_eq(main.menu_page, "portal")
	_title_button("Enter the dream").pressed.emit()
	await wait_seconds(0.25)
	assert_eq(main.world.phase, "play")
	assert_eq(main.world.room, 1)
	assert_eq(main.world.P.hp, World.TUNING.hearts)
	assert_eq(main.world.loop.order("loop"), World.START_LOOP)
	assert_eq(main.world.loop.order("pocket"), World.START_POCKET)
	assert_false(Settings.get_value("progress", "sanctuary", true))
	assert_eq(int(main.run_book.total), 1)


func test_sanctuary_stations_open_and_return_focus_to_the_court() -> void:
	main._run_action("sanctuary")
	for id: String in World.STATIONS:
		var at: Vector2 = World.STATIONS[id]
		main.world.P.x = at.x
		main.world.P.y = at.y
		main.world.P.hp = 1
		await wait_process_frames(3)
		assert_eq(main.menu_page, id)
		assert_true(focused() is Button)
		if id == "baku":
			assert_eq(main.world.P.hp, World.TUNING.hearts)
		if id in ["portal", "alcove"]:
			await press_key(KEY_ESCAPE)
		elif id in ["codex","shop"]:
			await press_pad(JOY_BUTTON_A)
		else:
			await press_key(KEY_ENTER)
		assert_false(main.overlay.is_open(), id + " releases the menu until re-entered")


func test_sanctuary_rim_water_and_stepping_stones() -> void:
	var r := 10.0
	assert_false(World.sanctuary_walkable(Vector2(48,48),r))
	assert_false(World.sanctuary_walkable(World.POND+Vector2(0,45),r))
	for j in 6:
		for k in 10:
			assert_true(World.sanctuary_walkable(World.stone(j).lerp(World.stone(j+1), k/10.0),r))
	for id: String in World.STATIONS:
		assert_true(World.sanctuary_walkable(World.STATIONS[id],r))


func test_market_purchase_sets_the_next_runs_starting_pocket() -> void:
	main._run_action("sanctuary")
	main._run_action("shop")
	_title_button("Mirror Step · 6 Shards").pressed.emit()
	await wait_process_frames(3)
	await press_pad(JOY_BUTTON_A)
	assert_eq(main.menu_page, "equip:mirror_step")
	await press_key(KEY_ENTER)
	assert_eq(main.menu_page, "shop")
	assert_eq(int(main.run_book.shards), 2)
	main._run_action("start")
	await wait_seconds(0.25)
	assert_eq(main.world.loop.order("pocket")[0], "mirror_step")


func test_workshop_previews_and_confirms_a_card_upgrade() -> void:
	main._run_action("sanctuary")
	main._run_action("workshop")
	_title_button("Rain").pressed.emit()
	await wait_process_frames(3)
	assert_eq(main.menu_page, "stitch:rain")
	assert_eq(int(main.run_book.shards), 8)
	await press_key(KEY_ENTER)
	assert_eq(main.menu_page, "workshop")
	assert_true(main._blocks("workshop").any(func(row): return row.text.contains("That stitch will hold")))
	assert_eq(int(RunLog.load_log().shards), 0)
	main._run_action("start")
	await wait_seconds(0.25)
	assert_eq(main.world.stitch_bonus("rain"), 0.6)
