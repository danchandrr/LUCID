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
			var pos := (Vector2(cell) + Vector2.ONE * 0.5) * a.tile
			if tile_aligned and (a.constrain_to_floor(pos, radius) == pos) != a.floor_cells.has(cell):
				return "collision disagrees with the painted floor at %s" % cell
			if not a.blocks(pos, radius):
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
	exits.append(a.exits[0].lerp(a.exits[1], 0.5))
	for spot: Vector2 in exits:
		if not seen.has(Vector2i(spot / a.tile)) or a.blocks(spot, radius):
			return "unreachable door"
	return ""


## Every walkable tile belongs to a square broad enough for one whole dash
## plus both ends of the Sleeper's footprint. This also checks blind pockets.
func check_dash_clearance(a: Arena) -> String:
	var side := ceili((World.TUNING.dash_speed * World.TUNING.dash_time + 2 * SimPlayer.new().r) / a.tile)
	var covered := {}
	var clear := a.floor_cells.duplicate()
	for prop in a.props:
		clear.erase(Vector2i(Vector2(prop.x, prop.y) / a.tile))
	for origin: Vector2i in clear:
		var fits := true
		for y in side:
			for x in side:
				if not clear.has(origin + Vector2i(x, y)):
					fits = false
					break
			if not fits:
				break
		if fits:
			for y in side:
				for x in side:
					covered[origin + Vector2i(x, y)] = true
	if covered.size() != clear.size():
		return "sub-dash pocket"
	return ""


func test_each_shape_across_seeds() -> void:
	var db := RealmDb.get_default()
	for plan in db.realms.pursuit.templates:
		var sizes := {}
		for layout_seed in 48:
			var a := db.build_template(plan, SeededRng.new(layout_seed))
			var label := "%s seed %d" % [a.id, layout_seed]
			sizes[a.size] = true
			assert_eq(check_floor(a), "", label)
			assert_eq(check_dash_clearance(a), "", label)
			var spread := Vector2.ONE.length() * World.FLOCK_SPREAD
			var gaps: Array[Vector2] = []
			for gap in a.spawns:
				var pos := Vector2(gap.x, gap.y)
				gaps.append(pos)
				assert_false(a.blocks(pos, spread + World.TYPES.oneiroi.r), label)
			# For any player position at least one mouth clears four tiles,
			# even after accounting for the furthest diagonal flock member.
			assert_gt(gaps[0].distance_to(gaps[1]), 2 * (World.MIN_SPAWN_TILES * a.tile + spread), label)
			for edge in a.outline:
				var mid: Vector2 = (edge.a + edge.b) * 0.5
				assert_ne(a.constrain_to_floor(mid + edge.n, 1), mid + edge.n, label)
		assert_gt(sizes.size(), 1, plan.id)


func test_seed_replays_rooms_independently_of_combat_draws_and_preserves_boss() -> void:
	for run_seed in [0, 42, 4294967295]:
		var a := World.new(run_seed)
		var b := World.new(run_seed)
		a.start()
		b.start()
		var first_five := {}
		for i in 5:
			first_five[a.arena.id] = true
			assert_eq([a.arena.id, a.arena.size, a.arena.start, a.arena.exits, a.arena.spawns, a.arena.props],
				[b.arena.id, b.arena.size, b.arena.start, b.arena.exits, b.arena.spawns, b.arena.props])
			assert_eq(a.run_summary().rooms.back().template, a.arena.name)
			a.spawn_entry("oneiroi")
			a.start_room()
			b.start_room()
		assert_eq(first_five.size(), 5)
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
	var seen := {}
	for run_seed in 24:
		var w := World.new(run_seed)
		w.start()
		for i in 5:
			seen[w.arena.id] = true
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
	assert_eq(seen.size(), RealmDb.get_default().realms.pursuit.templates.size())
