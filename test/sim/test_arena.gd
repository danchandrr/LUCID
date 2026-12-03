extends GutTest


func test_prop_footprints_push_actors_out_and_stop_shots() -> void:
	var arena := RealmDb.get_default().arena("pursuit_square")
	for prop in arena.props:
		var center := Vector2(prop.x, prop.y)
		var radius := 6.0
		# Approach from the right, with one unit of overlap.
		var half_width: float = prop.r if Arena.is_round(prop) else prop.w / 2.0
		var contact := center + Vector2.RIGHT * (half_width + radius)
		assert_true(arena.blocks(contact - Vector2.RIGHT, radius), prop.kind)
		assert_eq(arena.push_out(contact - Vector2.RIGHT, radius), contact, prop.kind)
		assert_false(arena.blocks(contact + Vector2.RIGHT, radius), prop.kind)
		assert_false(arena.blocks(arena.push_out(center, radius), radius), prop.kind)


## All generated solids have tile-aligned footprints. With a radius below half
## a tile, adjacent open centers have a clear swept path between them.
func check_floor(a: Arena, tile_aligned := true) -> String:
	var open := {}
	var radius := SimPlayer.new().r
	var cells := Vector2i(a.size / a.tile)
	for y in cells.y:
		for x in cells.x:
			var cell := Vector2i(x, y)
			if not a.blocks((Vector2(cell) + Vector2.ONE * 0.5) * a.tile, radius):
				open[cell] = true
	var entry := Vector2i(a.start / a.tile)
	if not open.has(entry) or a.blocks(a.start, radius):
		return "blocked entry"
	var queue := [entry]
	var seen := {entry: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var has_lane := false
		for side in [Vector2i.LEFT, Vector2i.RIGHT]:
			for end in [Vector2i.UP, Vector2i.DOWN]:
				if open.has(cell + side) and open.has(cell + end) and open.has(cell + side + end):
					has_lane = true
		if tile_aligned and not has_lane:
			return "one-tile pocket at %s" % cell
		var neighbors := 0
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + dir
			if not open.has(next):
				continue
			if not tile_aligned:
				# The fixed courtyard has small props between cell centers.
				var center := (Vector2(cell) + Vector2.ONE * 0.5) * a.tile
				var clear := true
				for offset in range(1, int(a.tile)):
					if a.blocks(center + Vector2(dir) * offset, radius):
						clear = false
						break
				if not clear:
					continue
			neighbors += 1
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
		if neighbors < 2:
			return "dead end at %s" % cell
	if seen.size() != open.size():
		return "disconnected floor"
	var exits := a.exits.duplicate()
	exits.append(Vector2(a.size.x / 2, a.exits[0].y))
	for spot: Vector2 in exits:
		if not seen.has(Vector2i(spot / a.tile)) or a.blocks(spot, radius):
			return "unreachable door"
	return ""


func test_every_authored_layout_variant_is_connected_and_leaves_two_tile_lanes() -> void:
	var db := RealmDb.get_default()
	for plan in db.realms.pursuit.templates:
		for pitch in [40, 44]:
			for mirror in [false, true]:
				for furniture in plan.furniture.size():
					for entry in plan.entries:
						var a := db.build_template(plan, pitch, mirror, furniture, entry, 0)
						assert_eq(check_floor(a), "", "%s %d mirror=%s furniture=%d entry=%d" % [a.id, pitch, mirror, furniture, entry])


func test_seed_replays_rooms_independently_of_combat_draws_and_preserves_boss() -> void:
	for run_seed in [0, 42, 4294967295]:
		var a := World.new(run_seed)
		var b := World.new(run_seed)
		a.start()
		b.start()
		var first_four := {}
		for i in 5:
			if i < 4:
				first_four[a.arena.id] = true
			assert_eq([a.arena.id, a.arena.size, a.arena.start, a.arena.exits, a.arena.spawns, a.arena.props],
				[b.arena.id, b.arena.size, b.arena.start, b.arena.exits, b.arena.spawns, b.arena.props])
			a.spawn_entry("oneiroi")
			a.start_room()
			b.start_room()
		assert_eq(first_four.size(), 4)
		assert_same(a.arena, a.realms.arena("pursuit_square"))
		assert_eq(check_floor(a.arena, false), "")
		assert_eq(Art.HEIGHT.phobetor, 2.0 * Art.HEIGHT.sleeper)
		# The center line accommodates a full lunge or pounce, plus the boss footprint.
		var half_range: float = maxf(Phobetor.ATK.lunge.len, Phobetor.ATK.pounce.range) / 2
		for offset in range(-ceili(half_range), ceili(half_range) + 1, 4):
			assert_false(a.arena.blocks(a.arena.size / 2 + Vector2(offset, 0), Phobetor.STATS.r))
		assert_false(a.arena.blocks(a.arena.size / 2, Phobetor.ATK.sweep.reach))
		a.P.x = a.arena.size.x / 2
		a.P.y = 14
		var boss := a.spawn("phobetor")
		assert_gte(boss.pos().distance_to(a.P.pos()), World.MIN_SPAWN_TILES * a.arena.tile)


func test_delayed_wave_spawns_clear_the_current_player_including_flock_members() -> void:
	var w := World.new(51)
	w.start()
	for i in 5:
		for gap in w.arena.spawns:
			w.P.x = gap.x
			w.P.y = gap.y
			for foe in World.DODGE_ENEMIES:
				w.enemies.clear()
				w.spawn_entry(foe)
				for e in w.enemies:
					assert_gte(e.pos().distance_to(w.P.pos()), World.MIN_SPAWN_TILES * w.arena.tile)
					assert_false(w.arena.blocks(e.pos(), e.r))
		w.start_room()


func test_both_arcade_variants_always_have_a_safe_mouth_even_for_a_full_flock() -> void:
	var db := RealmDb.get_default()
	var spread := Vector2.ONE.length() * World.FLOCK_SPREAD
	for plan in db.realms.pursuit.templates:
		for pitch in [40, 44]:
			for mirror in [false, true]:
				for furniture in plan.furniture.size():
					for arcade in [0, 1]:
						var a := db.build_template(plan, pitch, mirror, furniture, plan.entries[0], arcade)
						var left := Vector2(a.spawns[0].x, a.spawns[0].y)
						var right := Vector2(a.spawns[1].x, a.spawns[1].y)
						assert_gt(left.distance_to(right), 2 * (World.MIN_SPAWN_TILES * pitch + spread))
						for gap in [left, right]:
							assert_false(a.blocks(gap, spread + World.TYPES.oneiroi.r))
