extends GutTest
## Placeholder art rules from the visual bible: card icon grammar, family vocabularies,
## status markers that don't rely on color, and relative scale.

var db := CardDb.get_default()


func _tags(prims: Array) -> Array:
	return prims.map(func(q): return q.tag)


func test_every_card_has_an_icon() -> void:
	for id in db.card_ids:
		assert_gt(CardIcons.icon(id).size(), 0, id)


func test_casts_are_solid() -> void:
	for id in db.card_ids:
		if db.kind(id) == "cast":
			for inv in [false, true]:
				assert_true(CardIcons.icon(id, inv).any(func(q): return q.fill), "%s (inverted %s) has a filled shape" % [id, inv])


func test_shapers_frame_and_point_without_fills() -> void:
	for id in db.card_ids:
		if db.kind(id) == "shaper":
			var prims := CardIcons.icon(id)
			assert_false(prims.any(func(q): return q.fill), "%s is outlines only" % id)
			assert_has(_tags(prims), "frame", "%s has a frame" % id)


func test_payoffs_carry_a_position_marker() -> void:
	for id in db.card_ids:
		if db.kind(id) == "payoff":
			for inv in [false, true]:
				assert_has(_tags(CardIcons.icon(id, inv)), "marker", "%s (inverted %s)" % [id, inv])


func test_inversion_changes_geometry_not_just_color() -> void:
	for id in db.card_ids:
		if id in CardIcons.NOT_INVERTIBLE:
			continue
		assert_ne(CardIcons.signature(CardIcons.icon(id, false)), CardIcons.signature(CardIcons.icon(id, true)), id)


func test_payoff_markers_mirror_when_inverted() -> void:
	# e.g. Avalanche counts Casts before it; inverted, after it: the caret moves to the other end.
	for id in ["avalanche", "hallways", "first_light", "catchup"]:
		var caret := func(inv: bool) -> float:
			var m: Array = CardIcons.icon(id, inv).filter(func(q): return q.tag == "marker" and not q.closed)
			return (m[0].p as PackedVector2Array)[1].x
		assert_almost_eq(caret.call(false), -caret.call(true), 0.001, id)


func test_families_use_their_vocabulary() -> void:
	for id in CardIcons.FAMILY:
		var vocab: Array = CardIcons.VOCAB[CardIcons.FAMILY[id]]
		for inv in ([false] if id in CardIcons.NOT_INVERTIBLE else [false, true]):
			var tags := _tags(CardIcons.icon(id, inv))
			assert_true(vocab.any(func(v): return v in tags), "%s (inverted %s) uses %s" % [id, inv, vocab])
	# the five families from the bible all appear
	var fams := {}
	for id in CardIcons.FAMILY:
		fams[CardIcons.FAMILY[id]] = true
	assert_eq(fams.size(), 5)


func test_status_markers_have_distinct_shapes() -> void:
	var want := ["soaked", "lit", "airborne", "pinned", "chilled", "slowed", "primed", "slot_flipped", "steadfast"]
	var seen := {}
	for s in want:
		assert_true(Glyphs.STATUS.has(s), s)
	for s in Glyphs.STATUS:
		var sig := CardIcons.signature(Glyphs.shape(s).map(func(q): return {"p": q.p, "closed": q.closed, "fill": q.fill}))
		assert_false(seen.has(sig), "%s looks like %s" % [s, seen.get(sig, "")])
		seen[sig] = s


func test_enemy_statuses_map_to_markers() -> void:
	var e := SimEnemy.new()
	assert_eq(Glyphs.of_enemy(e), [])
	e.wet = 1.0
	e.expo = 1.0
	e.air = 1.0
	e.pin = 1.0
	e.chill = 1.0
	e.heavy = 1
	assert_eq(Glyphs.of_enemy(e), ["soaked", "lit", "airborne", "pinned", "chilled", "slowed"])
	e.fr = 1.0
	assert_has(Glyphs.of_enemy(e), "frozen")
	assert_does_not_have(Glyphs.of_enemy(e), "chilled")


func test_relative_scale() -> void:
	assert_almost_eq(Art.HEIGHT.baku / Art.HEIGHT.sleeper, 0.65, 0.001)
	# CLAUDE.md roster scales, relative to the Sleeper
	var want := {"mare": 1.1, "oneiroi": 0.4, "alp": 0.8, "old_hag": 1.0, "makura_gaeshi": 0.5, "phobetor": 2.0}
	for kind in want:
		assert_almost_eq(Art.HEIGHT[kind] / Art.SLEEPER_H, want[kind], 0.001, kind)
	var art := Art.new()
	for kind in Art.ANIMS:
		assert_true(art.painters.has(kind), "%s has a painter" % kind)
		assert_true(Art.HEIGHT.has(kind), "%s has a height" % kind)


func test_every_enemy_in_the_sim_has_art_and_the_placeholders_are_gone() -> void:
	for type in World.TYPES:
		assert_true(Art.ANIMS.has(type), "%s is drawn" % type)
	for old in ["wisp", "charger", "shusher", "snorer", "starer"]:
		assert_false(World.TYPES.has(old), old)
		assert_false(Art.ANIMS.has(old), old)


func test_every_enemy_state_plays_a_listed_animation() -> void:
	for type in World.TYPES:
		if type == "knot":
			continue # it never attacks
		for st in ["move", "tell", "act", "rest"]:
			var e := SimEnemy.new()
			e.type = type
			e.st = st
			assert_has(Art.ANIMS[type], WorldView.anim_of(e), "%s %s" % [type, st])


func test_common_enemies_show_their_windups_in_a_normal_room() -> void:
	var renderer := WorldView.new()
	renderer.world = World.new(1)
	renderer.world.start()
	var bodies := {}
	var outlines := {}
	for kind: String in World.DODGE_ENEMIES:
		var foe := renderer.world.spawn(kind, renderer.world.P.pos())
		foe.st = "tell"
		foe.wt = WorldView.TELL_DURATION[kind] * 0.5
		foe.flash = 0.1 # a Cast hitting the attacker must leave its wind-up legible
		foe.copy = "rain"
		renderer.art.register(kind, func(_ci, pose):
			if pose.has("mono"):
				outlines[pose.kind] = true
			else:
				bodies[pose.kind] = pose)
	add_child_autofree(renderer)
	await wait_process_frames(2)
	for kind: String in World.DODGE_ENEMIES:
		assert_has(outlines, kind)
		assert_has(bodies, kind)
		var pose: Dictionary = bodies.get(kind, {})
		assert_eq(pose.get("anim"), "tell", kind)
		assert_eq(pose.get("windup"), 0.5, kind)
	assert_eq(bodies.get("mare", {}).get("aim_reins"), true)
	assert_eq(bodies.get("oneiroi", {}).get("card"), "rain")


static func _lum(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func test_attack_markers_do_not_rely_on_red_alone() -> void:
	# Dec 2 value check: in grayscale a red marker almost vanishes on the mid-value floor.
	var floor_l := _lum(ArtPalette.c("floor"))
	var edge := ArtPalette.c(WorldView.TELL_EDGE)
	assert_lt(absf(_lum(ArtPalette.c(WorldView.TELL_FILL)) - floor_l), 0.15, "red alone really is too close to the floor")
	assert_gt(absf(_lum(edge) - floor_l), 0.35, "the marker edge stands out in grayscale")
	assert_lt(edge.s, 0.3, "and isn't another red")
	# every enemy telegraph draws that edge
	var src := FileAccess.get_file_as_string("res://game/world_view.gd")
	var body := src.get_slice("func _draw_telegraph", 1).get_slice("\nfunc ", 0)
	for kind in ["\"alp\":", "\"old_hag\":"]:
		var branch := body.get_slice(kind, 1).get_slice("\n\t\t\"", 0)
		assert_string_contains(branch, "TELL_EDGE", kind)
	var boss_branch := body.get_slice("\"phobetor\":", 1)
	assert_string_contains(boss_branch, "draw_boss_marker(self, Phobetor.marker(e), t, TELL_EDGE)")
	var painter := src.get_slice("static func draw_boss_marker", 1).get_slice("\nfunc ", 0)
	for shape in ["wedge", "circle", "arc"]:
		var branch := painter.get_slice("\"%s\":" % shape, 1).get_slice("\n\t\t\"", 0)
		assert_string_contains(branch, "ArtPalette.c(edge,", shape)


func test_pursuit_environment_values_in_grayscale() -> void:
	var floor_color := ArtPalette.c("env_floor")
	for role in ["sleeper_trousers", "enemy_body", "backdrop_deep", "backdrop"]:
		assert_gt(_lum(floor_color) - _lum(ArtPalette.c(role)), 0.1, role)
	var lamp := floor_color.blend(ArtPalette.c("env_lamp", EnvArt.LAMP_ALPHA))
	for role in [WorldView.TELL_EDGE, "sleeper_shirt", "sleeper_thread"]:
		assert_lt(_lum(lamp), _lum(ArtPalette.c(role)), role)
	var sky := ArtPalette.c("backdrop")
	var backdrop_ink := sky.blend(ArtPalette.c("env_far", EnvArt.BACKDROP_ALPHA))
	assert_lt(absf(_lum(backdrop_ink) - _lum(sky)), 0.1)


func test_pursuit_arena_draws_every_environment_painter() -> void:
	var renderer := WorldView.new()
	renderer.world = World.new(1)
	renderer.world.start()
	var drawn := {}
	for kind in renderer.env.painters:
		var paint: Callable = renderer.env.painters[kind]
		renderer.env.register(kind, func(ci, ctx):
			paint.call(ci, ctx)
			drawn[kind] = int(drawn.get(kind, 0)) + 1)
	add_child_autofree(renderer)
	await wait_process_frames(2)
	assert_has(drawn, "prop_" + str(renderer.world.arena.props[0].kind))
	renderer.view.cam += Vector2(30, 10)
	renderer.refresh()
	await wait_process_frames(2)
	assert_eq(drawn.get("floor"), 1, "following the player reuses the floor drawing")
	assert_eq(renderer.courtyard.position, renderer.view.cam)
	renderer.view.set_mode("iso")
	renderer.refresh()
	await wait_process_frames(2)
	assert_eq(drawn.get("floor"), 2, "switching projection repaints the floor")
	renderer.world.start_boss_practice("phobetor")
	renderer.refresh()
	await wait_process_frames(2)
	for kind in renderer.env.painters:
		assert_has(drawn, kind)


func test_no_decorative_red_on_the_roster() -> void:
	# Crimson is reserved for attacks and hazards. Roster painters use "threat" only on a tell.
	var src := FileAccess.get_file_as_string("res://game/art/art.gd").get_slice("the Phase 2 roster (approved looks)", 1)
	assert_false(src.contains("enemy_accent"), "no bruised-red accents on enemy bodies")
	var tell_indent := -1 # indent of the enclosing "if tell" block, -1 when outside one
	for line: String in src.split("\n"):
		if line.strip_edges() == "":
			continue
		var indent := line.length() - line.lstrip("\t").length()
		if tell_indent >= 0 and indent <= tell_indent:
			tell_indent = -1
		if line.strip_edges().begins_with("if tell"):
			tell_indent = indent
		if line.contains("\"threat\""):
			assert_true(tell_indent >= 0 or line.contains("if tell"), "threat color only on a tell: " + line.strip_edges())


func test_roster_page_covers_the_mapped_roster() -> void:
	var map := {"Charger": "mare", "Wisp": "oneiroi", "Starer": "alp", "Snorer": "old_hag", "Shusher": "makura_gaeshi"}
	assert_eq(Roster.LIST.size(), 5)
	for p in Roster.LIST:
		assert_eq(map[p.replaces], p.kind)
		assert_true(World.TYPES.has(p.kind), "%s is in combat" % p.name)
		for k in ["silhouette", "tell", "behavior", "scale"]:
			assert_ne(str(p.get(k, "")), "", "%s has %s" % [p.name, k])


func test_painters_draw_every_animation() -> void:
	# Draw every kind and animation through a real canvas item, in every camera.
	var probe := ArtProbe.new()
	add_child_autofree(probe)
	await wait_process_frames(2)
	assert_eq(probe.drawn, probe.expected, "every pose drew")


class ArtProbe extends Node2D:
	var art := Art.new()
	var drawn := 0
	var expected := 0

	func _ready() -> void:
		for kind in Art.ANIMS:
			expected += Art.ANIMS[kind].size() * 3
		queue_redraw()

	func _draw() -> void:
		drawn = 0
		for kind in Art.ANIMS:
			for anim in Art.ANIMS[kind]:
				for hs in [1.0, 0.766]:
					art.draw(self, {"kind": kind, "feet": Vector2(100, 100), "lift": 0.0, "dir": Vector2.LEFT, "anim": anim, "t": 1.3, "s": 1.0, "hs": hs})
					drawn += 1
				art.draw(self, {"kind": kind, "feet": Vector2(100, 100), "anim": anim, "t": 0.2, "s": 2.0, "mono": ArtPalette.c("shadow")})
				drawn += 1
