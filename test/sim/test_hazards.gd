## The Pursuit hazards (Daniel, Dec 2): Falling Memory (a marked zone), Unstable Floor (cracks,
## then erupts) and Chasing Shadow (a sweeping band). Every one is telegraphed before it can hurt
## and every one is avoidable: step out, dash through, or (the band) use its gap.
extends GutTest

const DT := 1.0 / 60.0


## An open arena, no enemies, small Baku already fed (so hits land on the Sleeper).
func arena(seed_in := 1) -> World:
	var w := World.new(seed_in)
	w.resize(800, 400)
	w.reset()
	w.phase = "play"
	w.baku.hungry = false
	w.spawn_q = [{"t": 1e9, "type": "mare"}] # still being fought: an empty room would open its doors
	return w


func step(w: World, seconds: float, mv := Vector2.ZERO) -> void:
	for i in roundi(seconds / DT):
		w.update(DT, mv)


func test_every_hazard_is_telegraphed_long_enough_to_step_out() -> void:
	for k in DreamHazards.KINDS:
		assert_gte(DreamHazards.HAZ[k].tell, 1.0, "%s's tell gives a full second" % k)


# ---------------- Falling Memory ----------------
func test_falling_memory_marks_where_the_sleeper_stands_and_waits() -> void:
	var w := arena()
	var h := DreamHazards.spawn(w, "falling_memory")
	assert_eq(Vector2(h.x, h.y), w.P.pos())
	step(w, DreamHazards.HAZ.falling_memory.tell - 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts, "nothing lands during the tell")
	assert_eq(h.st, "tell")


func test_falling_memory_costs_a_heart_if_you_stay() -> void:
	var w := arena()
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts - 1)


func test_walking_out_of_the_falling_memory_avoids_it() -> void:
	var w := arena()
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.2, Vector2.RIGHT)
	assert_eq(w.P.hp, World.TUNING.hearts)


func test_dashing_as_it_lands_avoids_the_falling_memory() -> void:
	var w := arena()
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell - 0.05)
	w.dash()
	step(w, 0.15)
	assert_eq(w.P.hp, World.TUNING.hearts)


func test_falling_memory_hurts_enemies_under_it() -> void:
	var w := arena()
	var h := DreamHazards.spawn(w, "falling_memory")
	w.P.x += 200.0 # step away first
	var e := w.spawn("alp", Vector2(h.x, h.y))
	var hp := e.hp
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.05)
	assert_lt(e.hp, hp)


# ---------------- Unstable Floor ----------------
func test_unstable_floor_cracks_a_tile_patch_under_the_sleeper() -> void:
	var w := arena()
	w.P.x = 333.0; w.P.y = 171.0
	var h := DreamHazards.spawn(w, "unstable_floor")
	var r: Rect2 = h.rect
	assert_true(r.has_point(w.P.pos()))
	assert_eq(fmod(r.position.x, 40.0), 0.0, "snapped to floor tiles")
	assert_eq(fmod(r.position.y, 40.0), 0.0)
	assert_eq(r.size, Vector2(80, 80))


func test_unstable_floor_erupts_after_cracking_and_hits_once() -> void:
	var w := arena()
	var h := DreamHazards.spawn(w, "unstable_floor")
	step(w, DreamHazards.HAZ.unstable_floor.tell - 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts, "cracks don't hurt")
	step(w, 0.15 + DreamHazards.HAZ.unstable_floor.act)
	assert_eq(w.P.hp, World.TUNING.hearts - 1, "one heart, however long you stand in it")
	assert_false(w.perils.has(h), "the eruption ends")


func test_leaving_the_cracks_avoids_the_eruption() -> void:
	var w := arena()
	DreamHazards.spawn(w, "unstable_floor")
	step(w, DreamHazards.HAZ.unstable_floor.tell + DreamHazards.HAZ.unstable_floor.act, Vector2.DOWN)
	assert_eq(w.P.hp, World.TUNING.hearts)


func test_unstable_floor_hurts_walkers_but_not_the_airborne() -> void:
	var w := arena()
	var h := DreamHazards.spawn(w, "unstable_floor")
	w.P.x += 250.0
	var c: Vector2 = (h.rect as Rect2).get_center()
	var a := w.spawn("alp", c - Vector2(15, 0))
	var b := w.spawn("alp", c + Vector2(18, 0))
	a.stun = 5.0 # held in place on the ground
	b.air = 5.0
	var ha := a.hp
	var hb := b.hp
	step(w, DreamHazards.HAZ.unstable_floor.tell + 0.05)
	assert_lt(a.hp, ha)
	assert_eq(b.hp, hb)


# ---------------- Chasing Shadow ----------------
func shadow(w: World) -> Dictionary:
	# retry seeds until the band runs along x, for a predictable test
	var h := DreamHazards.spawn(w, "chasing_shadow")
	while h.axis != "x":
		w.perils.erase(h)
		h = DreamHazards.spawn(w, "chasing_shadow")
	return h


func test_chasing_shadow_starts_at_the_far_edge_and_waits_for_its_tell() -> void:
	var w := arena()
	w.P.x = 150.0
	var h := shadow(w)
	assert_eq(h.dir, -1.0, "the Sleeper is on the left, so it sweeps from the right")
	assert_gt(h.pos, w.W / 2.0)
	var start: float = h.pos
	step(w, DreamHazards.HAZ.chasing_shadow.tell - 0.1)
	assert_eq(h.pos, start, "it doesn't move during the tell")


func test_chasing_shadow_hits_a_sleeper_outside_its_gap_once() -> void:
	var w := arena()
	w.P.x = 150.0
	var h := shadow(w)
	w.P.y = h.gap_c + 120.0 if h.gap_c < w.FL / 2.0 else h.gap_c - 120.0
	step(w, 8.5)
	assert_eq(w.P.hp, World.TUNING.hearts - 1)
	assert_false(w.perils.has(h), "it leaves the courtyard")


func test_standing_in_the_gap_lets_the_shadow_pass() -> void:
	var w := arena()
	w.P.x = 150.0
	var h := shadow(w)
	w.P.y = h.gap_c
	step(w, 7.0)
	assert_eq(w.P.hp, World.TUNING.hearts)


func test_dashing_through_the_shadow_avoids_it() -> void:
	var w := arena()
	w.P.x = 150.0
	var h := shadow(w)
	w.P.y = h.gap_c + 120.0 if h.gap_c < w.FL / 2.0 else h.gap_c - 120.0
	w.P.fx = 1.0; w.P.fy = 0.0
	# wait until the band is just short of the Sleeper, then dash into it
	var frames := 0
	while (h.st == "tell" or h.pos - w.P.x > 30.0) and frames < 1200:
		w.update(DT, Vector2.ZERO)
		frames += 1
	assert_lt(frames, 1200, "the band reached the Sleeper")
	w.dash()
	step(w, 2.0)
	assert_eq(w.P.hp, World.TUNING.hearts)


# ---------------- rooms ----------------
func test_rooms_use_their_listed_hazards() -> void:
	var w := World.new(5)
	w.start()
	for i in w.rooms.size():
		var spec: Dictionary = w.rooms[i]
		for k in spec.get("hazards", []):
			assert_true(DreamHazards.KINDS.has(k))
	assert_eq(w.peril_kinds, [], "room 1 teaches the enemies first")


func test_phobetors_fight_has_hazards_slower_and_one_at_a_time() -> void:
	var b := World.new(5)
	b.start_boss_practice("phobetor")
	assert_eq(b.peril_kinds.size(), 3)
	assert_eq(b.peril_max, 1)
	assert_gt(b.peril_every.x, DreamHazards.HAZ.every.x)
	b.P.inv = 1e9
	var most := 0
	var seen := 0
	for i in roundi(40.0 / DT):
		b.update(DT, Vector2.ZERO)
		most = maxi(most, b.perils.size())
		if b.perils.size() > 0:
			seen += 1
		if b.phase != "play":
			break
	assert_gt(seen, 0, "hazards come during the boss fight")
	assert_eq(most, 1)


func test_hazards_come_faster_the_longer_a_room_goes_uncleared() -> void:
	var r: Dictionary = DreamHazards.HAZ.ramp
	assert_eq(DreamHazards.pace(0.0), 1.0)
	assert_eq(DreamHazards.pace(r.after), 1.0)
	assert_lt(DreamHazards.pace((r.after + r.full) / 2.0), 1.0)
	assert_almost_eq(DreamHazards.pace(r.full), r.min, 0.001)
	assert_almost_eq(DreamHazards.pace(r.full * 3.0), r.min, 0.001, "it stops speeding up")
	# in a real room: count hazards in the first and in a later stretch of the same length
	var w := World.new(7)
	w.start()
	w.room = 4
	w.start_room()
	w.P.inv = 1e9
	w.spawn_q.append({"t": 1e9, "type": "mare"}) # the room is never cleared
	var early := 0
	var late := 0
	for i in roundi(120.0 / DT):
		w.update(DT, Vector2.ZERO)
		for h in w.perils:
			if is_equal_approx(h.t, h.max - DT) and h.st == "tell":
				if w.peril_time < 40.0:
					early += 1
				elif w.peril_time >= 80.0:
					late += 1
	assert_gt(late, early, "the last 40 s bring more hazards than the first 40 s")


func test_a_fought_room_brings_hazards_on_its_timer() -> void:
	var w := World.new(7)
	w.start()
	w.room = 4
	w.start_room() # room 5: all three hazards
	assert_eq(w.peril_kinds.size(), 3)
	w.P.inv = 1e9 # the test watches the hazards, not the fight
	w.spawn_q.append({"t": 1e9, "type": "mare"}) # the room is never cleared
	var seen := {}
	for i in roundi(30.0 / DT):
		w.update(DT, Vector2.ZERO)
		for h in w.perils:
			seen[h.kind] = true
		assert_lte(w.perils.size(), DreamHazards.HAZ.max_active)
	assert_gt(seen.size(), 0)


func test_no_new_hazards_once_the_room_is_empty() -> void:
	var w := World.new(7)
	w.start()
	w.room = 4
	w.start_room()
	w.enemies = []; w.spawn_q = []
	w.peril_cd = 0.01
	step(w, 0.5)
	assert_true(w.perils.is_empty())


func test_hazards_clear_when_the_room_is_cleared() -> void:
	var w := World.new(7)
	w.start()
	DreamHazards.spawn(w, "falling_memory")
	w.room_cleared()
	assert_true(w.perils.is_empty())


func test_same_seed_same_hazards() -> void:
	var runs: Array = []
	for n in 2:
		var w := World.new(11)
		w.start()
		w.room = 4
		w.start_room()
		w.P.inv = 1e9
		var seq: Array = []
		for i in roundi(20.0 / DT):
			w.update(DT, Vector2.ZERO)
			for h in w.perils:
				if h.st == "tell" and is_equal_approx(h.t, h.max - DT):
					seq.append([h.kind, h.get("x", 0.0), h.get("pos", 0.0)])
		runs.append(seq)
	assert_gt(runs[0].size(), 0)
	assert_eq(runs[0], runs[1])
