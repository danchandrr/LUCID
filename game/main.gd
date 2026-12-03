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
var menu_page := ""
var weaver_finished := false
var _last_us := 0
## Debug grayscale over everything (G, or the title button): checks markers don't rely on red.
var gray_layer: CanvasLayer
var _last_phase := ""
var _cam_room := -1
## The run log as of the last finished run (for the end screens).
var run_book := {}
var last_run := {}
var run_id := ""


func _ready() -> void:
	Bindings.apply()
	world = World.new()
	# the title screen sits over the Pursuit courtyard
	world.use_arena(world.realms.arena(world.realms.realms[world.realms.run_realms[0]].rooms[0].arena))
	world.reset()
	run_book = RunLog.load_log()
	if Settings.get_value("progress", "sanctuary", false):
		world.enter_sanctuary()
	router = InputRouter.new(world, layout)
	router.device = _initial_device()
	router.device_changed.connect(_on_device_changed)
	world_view = WorldView.new()
	world_view.world = world
	var saved: String = Settings.get_value("view", "mode", "top")
	view.set_mode(saved if saved in ViewProjection.MODES else "top")
	world_view.view = view
	router.view_toggled.connect(_toggle_view)
	router.menu_requested.connect(func(): _run_action("pause"))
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
	gray_layer = CanvasLayer.new()
	gray_layer.layer = 15
	var gr := ColorRect.new()
	gr.set_anchors_preset(Control.PRESET_FULL_RECT)
	gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = BiblePage.GRAY_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	gr.material = mat
	gray_layer.add_child(gr)
	gray_layer.visible = Settings.get_value("debug", "gray", false)
	add_child(gray_layer)
	_resize()


func _toggle_gray() -> void:
	gray_layer.visible = not gray_layer.visible
	Settings.set_value("debug", "gray", gray_layer.visible)


func _initial_device() -> String:
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile"):
		return "touch"
	if not Input.get_connected_joypads().is_empty():
		return "pad"
	return "kbm"


func _input(ev: InputEvent) -> void:
	# Capture gameplay fingers before GUI dispatch, including drags across the HUD.
	# Menus still receive normal touch-to-mouse events for their Godot buttons.
	if (ev is InputEventScreenTouch or ev is InputEventScreenDrag) and world.phase in ["play", "sanctuary"] and not overlay.is_open() and not bible.is_open() and _size.x >= _size.y:
		router.handle(ev)
		get_viewport().set_input_as_handled()
		return
	# Every event, menus included, so hints follow the last device used.
	router.note_device(ev)


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("run_menu") and world.phase in ["play", "reward", "sanctuary"] and _size.x >= _size.y:
		_run_action("resume" if menu_page == "pause" else "pause")
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("back") and menu_page != "":
		_run_action("resume")
		get_viewport().set_input_as_handled()
	elif not overlay.is_open() and not bible.is_open() and router.handle(ev):
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("toggle_gray"):
		_toggle_gray()
		if overlay.is_open():
			overlay.show_overlay(overlay.key, _blocks(overlay.key), _size)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# Raw frame time capped at 50 ms, like the reference build.
	var now := Time.get_ticks_usec()
	var rdt := 1.0 / 60.0 if _last_us == 0 else minf(0.05, (now - _last_us) / 1e6)
	_last_us = now
	_resize()
	layout.update(_size.x, _size.y, world.loop.slots.size())
	var portrait := _size.y > _size.x
	if not portrait and menu_page.is_empty():
		# The stick / keys point on screen; turn that into a ground direction for this camera.
		world.update(rdt, view.screen_dir_to_ground(router.move_vector()))
	if world.phase == "sanctuary" and menu_page.is_empty() and not portrait:
		var nearby := world.nearby_sanctuary_marker()
		if nearby != world.sanctuary_contact:
			world.sanctuary_contact = nearby
			menu_page = nearby
			if nearby == "workshop":
				weaver_finished = false
			if nearby == "baku":
				world.P.hp = World.TUNING.hearts
	if world.phase != _last_phase:
		if (world.phase == "over" or world.phase == "cleared") and _last_phase == "play":
			last_run = world.run_summary()
			if world.practice_boss.is_empty() and world.practice_enemy.is_empty():
				last_run.run_id = run_id
				last_run.deck = world.loop.order("loop") + world.loop.order("pocket")
				run_book = RunLog.record(last_run)
				if not run_book.runs.is_empty() and run_book.runs.back().get("run_id") == run_id:
					last_run = run_book.runs.back()
		_last_phase = world.phase
	if world.phase == "play" and world.room != _cam_room:
		_cam_room = world.room
		_snap_camera = true # a new room: start the camera at the entrance
	view.update_camera(world.W, world.FL, world.P.pos(), rdt, _snap_camera)
	_snap_camera = false
	world.update_pops(rdt)
	_sync_overlay(portrait)
	hud.visible = world.phase != "title"
	world_view.refresh()
	hud.queue_redraw()


func _resize() -> void:
	var s := get_viewport_rect().size
	if s == _size or s.x < 1 or s.y < 1:
		return
	_size = s
	# the arena keeps its own size; the camera frames it in the screen above the Loop strip
	view.screen_size = Vector2(s.x, s.y - World.TUNING.floor_bar)
	_snap_camera = true
	layout.update(s.x, s.y, world.loop.slots.size())
	if overlay != null and overlay.is_open():
		overlay.show_overlay(overlay.key, _blocks(overlay.key), _size)


func _sync_overlay(portrait: bool) -> void:
	if _starting or bible.is_open():
		return
	var k := ""
	if portrait:
		k = "portrait"
	elif menu_page != "":
		k = menu_page
	elif world.phase not in ["play", "sanctuary"]:
		k = "%s:%d" % [world.phase, world.room]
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
	if a in ["help", "options", "pause", "resume", "dodge_menu"]:
		menu_page = "" if a == "resume" else a
		_sync_overlay(_size.y > _size.x)
	elif world.phase == "sanctuary" and (a == "workshop" or a.begins_with("stitch:")):
		menu_page = a
		_sync_overlay(false)
	elif world.phase == "sanctuary" and a.begins_with("upgrade:"):
		var id := a.trim_prefix("upgrade:")
		if menu_page == "stitch:" + id and RunLog.upgrade(run_book, id):
			weaver_finished = true
			menu_page = "workshop"
		_sync_overlay(false)
	elif world.phase == "sanctuary" and (a in ["shop","wardrobe"] or a.begins_with("offer:") or a.begins_with("equip:")):
		menu_page = a
		_sync_overlay(false)
	elif world.phase == "sanctuary" and a.begins_with("buy:"):
		var id := a.trim_prefix("buy:")
		if menu_page == "offer:" + id and NightMarket.buy(run_book,id):
			menu_page = "shop" if id in NightMarket.RELICS else "equip:" + id
		_sync_overlay(false)
	elif world.phase == "sanctuary" and a.begins_with("pocket:") and menu_page.begins_with("equip:"):
		if NightMarket.equip(run_book,menu_page.trim_prefix("equip:"),a.trim_prefix("pocket:").to_int()):
			menu_page = "shop"
		_sync_overlay(false)
	elif a == "sanctuary":
		Settings.set_value("progress", "sanctuary", true)
		world.enter_sanctuary()
		_snap_camera = true
		menu_page = ""
		_sync_overlay(false)
	elif a == "start" or a.begins_with("practice:") or a.begins_with("dodge:"):
		if _starting:
			return
		if world.phase == "title" and OS.has_feature("web") and not OS.has_feature("web_ios"):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_starting = true
		menu_page = ""
		overlay.hide_overlay()
		# Give fullscreen / rotation a moment to settle, like the reference.
		get_tree().create_timer(0.12).timeout.connect(func():
			_resize()
			if a == "start":
				if Settings.get_value("progress", "sanctuary", false):
					Settings.set_value("progress", "sanctuary", false)
				run_id = str(ResourceUID.create_id())
				world.start(run_book.stitches, run_book.pocket)
			elif a.begins_with("dodge:"):
				world.start_dodge_practice(a.trim_prefix("dodge:"))
			else:
				world.start_boss_practice(a.trim_prefix("practice:"))
			_cam_room = -1
			_starting = false)
	elif a == "title":
		menu_page = ""
		world.use_arena(world.realms.arena(world.realms.run_rooms()[0].arena))
		world.reset()
		world.phase = "title"
		_sync_overlay(false)
	elif a == "view":
		_toggle_view()
		overlay.show_overlay(overlay.key, _blocks(overlay.key), _size)
	elif a == "gray":
		_toggle_gray()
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
	var gray := "Grayscale check: %s" % ("on" if gray_layer != null and gray_layer.visible else "off")
	if k == "baku":
		return [
			{"kind": "h2", "text": "Rest with Big Baku"},
			{"kind": "p", "text": "All hearts restored."},
			{"kind": "button", "text": "Stand up", "action": "resume"},
		]
	if k == "workshop":
		var rows := [{"kind": "h2", "text": "Card Workshop · %d Dream Shards" % int(run_book.shards)}]
		var line := "That stitch will hold through the next night." if weaver_finished else "Choose a card. I’ll show you where the thread can go."
		rows.append({"kind": "p", "text": "The Weaver · “%s”" % line})
		rows.append({"kind": "button", "text": "Return to the court", "action": "resume"})
		var seen := []
		for id in run_book.deck + World.START_LOOP + run_book.pocket:
			if id in seen or not w.db.cards.has(id):
				continue
			seen.append(id)
			var suffix := " · +1" if id in run_book.stitches else ""
			rows.append({"kind": "button", "text": w.db.card(id).name + suffix, "action": "stitch:" + id})
		return rows
	if k.begins_with("stitch:"):
		var id := k.trim_prefix("stitch:")
		var rows := [{"kind": "h2", "text": w.db.card(id).name}]
		if id in CardStitch.BENEFITS:
			var price := RunLog.upgrade_cost(run_book)
			rows.append({"kind": "p", "text": "%s · %d Dream Shards (you have %d)" % [CardStitch.BENEFITS[id][1], price, int(run_book.shards)]})
			if id in run_book.stitches:
				rows.append({"kind": "p", "text": "Already upgraded · +1"})
			elif run_book.shards >= price:
				rows.append({"kind": "button", "text": "Confirm upgrade", "action": "upgrade:" + id})
			else:
				rows.append({"kind": "p", "text": "More Dream Shards needed."})
		else:
			rows.append({"kind": "p", "text": "This Shaper has no upgrade."})
		rows.append({"kind": "button", "text": "Back to cards", "action": "workshop"})
		return rows
	if k in ["shop","wardrobe"] or k.begins_with("offer:") or k.begins_with("equip:"):
		return NightMarket.blocks(k,run_book,w.db)
	if k == "codex":
		var descriptions := {
			"codex": ["Codex", "Baku · In Japanese folklore, Baku devours nightmares. In the Pursuit, small Baku can eat a dream hazard."],

		}
		return [
			{"kind": "h2", "text": descriptions[k][0]},
			{"kind": "p", "text": descriptions[k][1]},
			{"kind": "button", "text": "Return to the court", "action": "resume"},
		]
	if k == "alcove":
		return [
			{"kind": "h2", "text": "Sleeping alcove"},
			{"kind": "button", "text": "Start a new night", "action": "start"},
			{"kind": "button", "text": "Stay here", "action": "resume"},
		]
	if k == "portal":
		return [
			{"kind": "h2", "text": "The Pursuit"},
			{"kind": "button", "text": "Enter the dream", "action": "start"},
			{"kind": "button", "text": "Stay here", "action": "resume"},
		]
	if k == "pause" and w.phase == "sanctuary":
		return [
			{"kind": "button", "text": "Resume", "action": "resume"},
			{"kind": "button", "text": "Title screen", "action": "title"},
		]
	if k == "pause":
		if w.practice_enemy != "":
			return [
				{"kind": "button", "text": "Resume", "action": "resume"},
				{"kind": "button", "text": "Retry " + World.DODGE_ENEMIES[w.practice_enemy], "action": "dodge:" + w.practice_enemy},
				{"kind": "button", "text": "Choose enemy", "action": "dodge_menu"},
				{"kind": "button", "text": "Title screen", "action": "title"},
			]
		return [
			{"kind": "h2", "text": "Run paused"},
			{"kind": "button", "text": "Resume", "action": "resume"},
			{"kind": "button", "text": "Abandon run · Main menu", "action": "title"},
		]
	if k == "dodge_menu":
		var choices := []
		for id: String in World.DODGE_ENEMIES:
			choices.append({"kind": "button", "text": World.DODGE_ENEMIES[id], "action": "dodge:" + id})
		choices.append({"kind": "button", "text": "Title screen", "action": "title"})
		return choices
	if k == "help":
		return [{"kind": "h2", "text": "How to play"}, {"kind": "list", "items": _title_lines()}, {"kind": "button", "text": "Main menu", "action": "resume"}]
	if k == "options":
		return [
			{"kind": "h2", "text": "Display"},
			{"kind": "button", "text": "Camera: %s" % view.label(), "action": "view"},
			{"kind": "button", "text": gray, "action": "gray"},
			{"kind": "button", "text": "Main menu", "action": "resume"},
		]
	if w.phase == "title":
		var out := [
			{"kind": "button", "text": "Fall asleep", "action": "start"},
		]
		for boss_id: String in w.realms.boss_rooms():
			out.append({"kind": "button", "text": "Boss practice · " + boss_id.capitalize(), "action": "practice:" + boss_id})
		out.append_array([
			{"kind": "button", "text": "Visual bible", "action": "bible"},
			{"kind": "button", "text": "Dodge practice", "action": "dodge_menu"},
			{"kind": "button", "text": "How to play", "action": "help"},
			{"kind": "button", "text": "Display", "action": "options"},
		])
		return out
	if w.phase == "over" or w.phase == "cleared":
		return _end_blocks(gray)
	if w.phase == "reward" and w.reward != null:
		var r: Dictionary = w.reward
		var msg := "Your pick goes into your Pocket."
		if r.slot:
			msg = "+1 Loop slot. Move one of your Pocket cards into it."
		elif w.loop.pocket.size() >= UiLayout.POCKET_SIZE:
			msg = "Pocket full: your pick replaces the top pocket card."
		var picks: Array = []
		for id in r.options:
			var c: Dictionary = w.db.card(id)
			var t: Dictionary = CardText.TEXT[id]
			picks.append({"title": c.name, "body": "%s · %s\nInverted: %s" % [c.kind, t.d, t.di], "color": Palette.KIND[c.kind], "action": "pick:" + id})
		var next := "Next: Phobetor, the Pursuer." if w.room + 1 == w.rooms.size() else "Next: room %d of %d." % [w.room + 1, w.rooms.size()]
		return [
			{"kind": "h2", "text": "Room %d cleared" % w.room},
			{"kind": "p", "text": msg + " " + next},
			{"kind": "picks", "picks": picks},
			{"kind": "button", "text": "Run menu", "action": "pause"},
			{"kind": "p", "size": 14, "text": "Dreamforms found %d/%d: %s" % [found.size(), w.form_count(), found_text if found_text != "" else "none yet"]},
		]
	return []


## Game over and Realm cleared: this run's time per room, and where every logged run ended.
func _end_blocks(gray: String) -> Array:
	var w := world
	var found: Array = w.forms.keys().map(func(f): return w.db.form(f).name if w.db.form(f) else f)
	var s: Dictionary = last_run if not last_run.is_empty() else w.run_summary()
	var hits := 0
	for r in s.rooms:
		hits += r.hits
	var out: Array = []
	if w.practice_enemy != "":
		var label: String = World.DODGE_ENEMIES[w.practice_enemy]
		return [
			{"kind": "h2", "text": label + " dodge practice"},
			{"kind": "p", "text": "%s survived · %d hits taken" % [RunLog.fmt_time(s.time), hits]},
			{"kind": "button", "text": "Retry " + label, "action": "dodge:" + w.practice_enemy},
			{"kind": "button", "text": "Choose enemy", "action": "dodge_menu"},
			{"kind": "button", "text": "Title screen", "action": "title"},
		]
	if not w.practice_boss.is_empty():
		var name_label := w.practice_boss.capitalize()
		var boss := w.boss()
		var result := "Defeated" if w.phase == "cleared" else "Attempt ended"
		if w.phase == "over" and boss != null:
			result += " · %d%% HP left" % ceili(100.0 * boss.hp / boss.max_hp)
		return [
			{"kind": "h2", "text": "Boss practice · " + name_label},
			{"kind": "p", "text": "%s · %s · %d hits taken" % [result, RunLog.fmt_time(s.time), hits]},
			{"kind": "button", "text": "Retry " + name_label, "action": "practice:" + w.practice_boss},
			{"kind": "button", "text": "Title screen", "action": "title"},
		]
	if w.phase == "cleared":
		out.append({"kind": "h1", "text": "Realm cleared"})
		out.append({"kind": "p", "text": "The Pursuit, in %s. Phobetor lost the trail. %d hit%s taken." % [RunLog.fmt_time(s.time), hits, "" if hits == 1 else "s"]})
	else:
		var where := "Phobetor" if w.is_boss_room() else "room %d of %d" % [w.room, w.rooms.size()]
		out.append({"kind": "h2", "text": "You almost woke up"})
		out.append({"kind": "p", "text": "Caught in %s after %s." % [where, RunLog.fmt_time(s.time)]})
		var b := w.boss()
		if b != null:
			out.append({"kind": "p", "size": 14, "text": "Phobetor had %d%% left%s." % [roundi(100.0 * b.hp / b.max_hp), " (second phase)" if b.phase2 else ""]})
	if s.has("shards_earned"):
		out.append({"kind": "p", "text": "+%d Dream Shards · Balance %d" % [int(s.shards_earned), int(run_book.shards)]})
	out.append({"kind": "p", "size": 14, "text": "Run seed %d" % s.seed})
	if not s.rooms.is_empty():
		out.append({"kind": "p", "size": 13, "text": "This run: " + RunLog.rooms_line(s)})
	if int(run_book.get("total", 0)) > 0:
		out.append({"kind": "p", "size": 13, "text": "All %d runs, where they ended: %s" % [run_book.total, RunLog.deaths_line(run_book, w.rooms if not w.rooms.is_empty() else w.realms.run_rooms())]})
	out.append({"kind": "p", "size": 13, "text": "Dreamforms %d/%d · Final Loop: %s" % [found.size(), w.form_count(), " › ".join(w.loop.slots.map(func(c): return w.db.card(c.id).name))]})
	out.append({"kind": "button", "text": "Return to Sanctuary", "action": "sanctuary"})
	out.append({"kind": "button", "text": "Main menu", "action": "title"})
	out.append({"kind": "button", "text": gray, "action": "gray"})
	return out


func _title_lines() -> Array:
	var common := [
		"Neighbors react. A card glows gold when it primes: the next card releases a Dreamform, or a dud where the second card fizzles.",
		"Invert turns the next card into its opposite, and inverted cards never react.",
		"Camera test: switch views with the View button (top right), V or Y. The arena and speeds stay the same.",
		"Benches, lampposts, flower boxes and the notice board are light cover: they stop charges and enemy shots, never your Casts.",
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
