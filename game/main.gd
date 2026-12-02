## The feel test, rebuilt in Godot. The Loop (res://loop) and the arena (res://sim) are pure and
## tested headless; this scene only routes input, steps the world and draws it.
extends Node2D

var world: World
var layout := UiLayout.new()
var router: InputRouter
var world_view: WorldView
var hud: Hud
var overlay: Overlay
var bible: BiblePage
## The camera test (top-down / three-quarter). Saved per device.
var view := ViewProjection.new()
var _snap_camera := true
var _size := Vector2.ZERO
var _starting := false
var _last_us := 0


func _ready() -> void:
	Bindings.apply()
	world = World.new()
	router = InputRouter.new(world, layout)
	router.device = _initial_device()
	router.device_changed.connect(_on_device_changed)
	world_view = WorldView.new()
	world_view.world = world
	var saved: String = Settings.get_value("view", "mode", "top")
	view.set_mode(saved if saved in ViewProjection.MODES else "top")
	world_view.view = view
	router.view_toggled.connect(_toggle_view)
	add_child(world_view)
	hud = Hud.new()
	hud.world = world
	hud.layout = layout
	hud.router = router
	hud.view = view
	add_child(hud)
	overlay = Overlay.new()
	overlay.device = router.device
	add_child(overlay)
	overlay.action.connect(_run_action)
	bible = BiblePage.new()
	bible.db = world.db
	add_child(bible)
	bible.closed.connect(func(): _sync_overlay(_size.y > _size.x))
	_resize()


func _initial_device() -> String:
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile"):
		return "touch"
	if not Input.get_connected_joypads().is_empty():
		return "pad"
	return "kbm"


func _input(ev: InputEvent) -> void:
	# Every event, menus included, so hints follow the last device used.
	router.note_device(ev)


func _unhandled_input(ev: InputEvent) -> void:
	if router.handle(ev):
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# Raw frame time capped at 50 ms, like the reference build.
	var now := Time.get_ticks_usec()
	var rdt := 1.0 / 60.0 if _last_us == 0 else minf(0.05, (now - _last_us) / 1e6)
	_last_us = now
	_resize()
	layout.update(_size.x, _size.y, world.loop.slots.size())
	var portrait := _size.y > _size.x
	if not portrait:
		# The stick / keys point on screen; turn that into a ground direction for this camera.
		world.update(rdt, view.screen_dir_to_ground(router.move_vector()))
	view.update_camera(world.W, world.FL, world.P.pos(), rdt, _snap_camera)
	_snap_camera = false
	world.update_pops(rdt)
	_sync_overlay(portrait)
	world_view.refresh()
	hud.queue_redraw()


func _resize() -> void:
	var s := get_viewport_rect().size
	if s == _size or s.x < 1 or s.y < 1:
		return
	_size = s
	world.resize(s.x, s.y)
	layout.update(s.x, s.y, world.loop.slots.size())
	if overlay != null and overlay.is_open():
		overlay.show_overlay(overlay.key, _blocks(overlay.key), _size)


func _sync_overlay(portrait: bool) -> void:
	if _starting or bible.is_open():
		return
	var k := ""
	if portrait:
		k = "portrait"
	elif world.phase != "play":
		k = "%s:%d" % [world.phase, world.wave]
	if k == overlay.key:
		return
	router.cancel_all()
	if k == "":
		overlay.hide_overlay()
	else:
		overlay.show_overlay(k, _blocks(k), _size)


func _on_device_changed(d: String) -> void:
	overlay.set_device(d)
	if overlay.is_open():
		overlay.show_overlay(overlay.key, _blocks(overlay.key), _size)


func _run_action(a: String) -> void:
	if a == "start":
		if _starting:
			return
		if world.phase == "title" and OS.has_feature("web") and not OS.has_feature("web_ios"):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_starting = true
		overlay.hide_overlay()
		# Give fullscreen / rotation a moment to settle, like the reference.
		get_tree().create_timer(0.12).timeout.connect(func():
			_resize()
			world.start()
			_starting = false)
	elif a == "view":
		_toggle_view()
		overlay.show_overlay(overlay.key, _blocks(overlay.key), _size)
	elif a == "bible":
		router.cancel_all()
		overlay.hide_overlay()
		bible.open()
	elif a.begins_with("pick:"):
		world.pick_reward(a.substr(5))


func _toggle_view() -> void:
	view.set_mode(view.next_mode())
	Settings.set_value("view", "mode", view.mode)
	_snap_camera = true


func _blocks(k: String) -> Array:
	var w := world
	if k == "portrait":
		return [
			{"kind": "h2", "text": "Turn your phone sideways"},
			{"kind": "p", "text": "Lucid plays in landscape."},
		]
	var found: Array = w.forms.keys().map(func(f): return w.db.form(f).name if w.db.form(f) else f)
	var found_text := ", ".join(found)
	if w.phase == "title":
		return [
			{"kind": "h1", "text": "Lucid"},
			{"kind": "p", "text": "Feel test · %d cards · %d Dreamforms to find" % [w.db.card_ids.size(), w.form_count()]},
			{"kind": "list", "items": _title_lines()},
			{"kind": "button", "text": "Fall asleep", "action": "start"},
			{"kind": "button", "text": "Camera: %s" % view.label(), "action": "view"},
			{"kind": "button", "text": "Visual bible", "action": "bible"},
		]
	if w.phase == "reward" and w.reward != null:
		var r: Dictionary = w.reward
		var msg := "Your pick goes into your Pocket."
		if r.slot:
			msg = "+1 Loop slot. Your pick goes into the new slot."
		elif w.loop.pocket.size() >= UiLayout.POCKET_SIZE:
			msg = "Pocket full: your pick replaces the top pocket card."
		var picks: Array = []
		for id in r.options:
			var c: Dictionary = w.db.card(id)
			var t: Dictionary = CardText.TEXT[id]
			picks.append({"title": c.name, "body": "%s · %s\nInverted: %s" % [c.kind, t.d, t.di], "color": Palette.KIND[c.kind], "action": "pick:" + id})
		return [
			{"kind": "h2", "text": "Wave %d cleared" % w.wave},
			{"kind": "p", "text": msg},
			{"kind": "picks", "picks": picks},
			{"kind": "p", "size": 14, "text": "Dreamforms found %d/%d: %s" % [found.size(), w.form_count(), found_text if found_text != "" else "none yet"]},
		]
	# game over
	return [
		{"kind": "h2", "text": "You almost woke up"},
		{"kind": "p", "text": "Reached wave %d. Dreamforms found %d/%d%s." % [w.wave, found.size(), w.form_count(), (": " + found_text) if found_text != "" else ""]},
		{"kind": "p", "text": "Final Loop: " + " › ".join(w.loop.slots.map(func(c): return w.db.card(c.id).name))},
		{"kind": "button", "text": "Dream again", "action": "start"},
	]


func _title_lines() -> Array:
	var common := [
		"Neighbors react. A card glows gold when it primes: the next card releases a Dreamform, or a dud where the second card fizzles.",
		"Invert turns the next card into its opposite, and inverted cards never react.",
		"Camera test: switch views with the View button (top right), V or Y. The arena and speeds stay the same.",
	]
	match router.device:
		"kbm":
			return [
				"WASD or the arrow keys to move. Space or Shift to dash.",
				"Your cards fire by themselves, left to right. Drag a card with the mouse, or press its key (1–8 for the Loop, Z X C for the Pocket) and then another to swap. Time slows while you hold a card; hold Q or right mouse to slow it without one.",
			] + common
		"pad":
			return [
				"Left stick to move. A to dash.",
				"Your cards fire by themselves, left to right. Hold LT to slow time: the D-pad moves a cursor, A picks a card up and A again swaps it. Let go of LT to resume.",
			] + common
	return [
		"Left thumb: drag on the left half to move. Right thumb: tap the right half or DASH.",
		"Your cards fire by themselves, left to right. Hold & drag a card to slow time and reorder or swap with the Pocket.",
	] + common
