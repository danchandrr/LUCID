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
	var want := ["soaked", "lit", "airborne", "pinned", "chilled", "slowed", "primed", "slot_flipped"]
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
	var art := Art.new()
	for kind in Art.ANIMS:
		assert_true(art.painters.has(kind), "%s has a painter" % kind)
		assert_true(Art.HEIGHT.has(kind), "%s has a height" % kind)


func test_proposals_cover_the_mapped_roster() -> void:
	var map := {"Charger": "mare", "Wisp": "oneiroi", "Starer": "alp", "Snorer": "old_hag", "Shusher": "makura_gaeshi"}
	assert_eq(Proposals.LIST.size(), 5)
	for p in Proposals.LIST:
		assert_eq(map[p.replaces], p.kind)
		for k in ["feature", "silhouette", "tell", "behavior"]:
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
