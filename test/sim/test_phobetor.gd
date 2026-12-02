## Phobetor, the Pursuer (CLAUDE.md, "Cast and Phase 2 roster"): every attack's marker shows
## before it can hurt, recovery windows exist, phase 2 starts at half health, crowd control is
## reduced on him, and he never touches the Loop.
extends GutTest

const STILL := Vector2.ZERO
const DT := 1.0 / 60.0


func arena(seed_in := 1) -> World:
	var w := World.new(seed_in)
	w.resize(800, 400)
	w.reset()
	w.phase = "play"
	w.wave = 1
	w.loop.slots = ["catchup", "catchup", "catchup", "catchup"].map(func(id): return w.loop.make(id))
	w.loop.tuning.pulse = 1000.0
	return w


func step(w: World, seconds: float, mv := STILL) -> void:
	for i in roundi(seconds / DT):
		w.update(DT, mv)


func boss_at(w: World, offset: Vector2) -> SimEnemy:
	var e := w.spawn("phobetor", w.P.pos() + offset)
	e.cd = 100.0 # attacks start only when a test begins one
	return e


# ---------------- telegraph before damage ----------------
func _check_marked_first(atk: String, offset: Vector2, shape: String) -> void:
	var w := arena()
	var e := boss_at(w, offset)
	Phobetor.begin(w, e, atk, w.P.x, w.P.y)
	var m := Phobetor.marker(e)
	assert_eq(m.get("shape", ""), shape, "%s shows its marker as soon as the tell starts" % atk)
	step(w, Phobetor.tell_time(e, atk) - 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts, "%s: no damage during the tell" % atk)
	assert_false(Phobetor.marker(e).is_empty(), "%s: the marker is still shown" % atk)
	assert_gt(Phobetor.marker(e).k, 0.7, "%s: the marker fills toward impact" % atk)
	step(w, 1.2)
	assert_eq(w.P.hp, World.TUNING.hearts - 1, "%s lands if you stay in the marker" % atk)


func test_lunge_wedge_shows_before_damage() -> void:
	_check_marked_first("lunge", Vector2(200, 0), "wedge")


func test_pounce_circle_shows_before_damage() -> void:
	_check_marked_first("pounce", Vector2(260, 0), "circle")


func test_sweep_arc_shows_before_damage() -> void:
	_check_marked_first("sweep", Vector2(80, 0), "arc")


func test_every_attack_can_be_avoided_by_moving_during_the_tell() -> void:
	for row in [["lunge", Vector2(200, 0), Vector2(0, -1)], ["pounce", Vector2(260, 0), Vector2(0, -1)], ["sweep", Vector2(80, 0), Vector2(-1, 0)]]:
		for quickened in [false, true]:
			var w := arena()
			var e := boss_at(w, row[1])
			e.phase2 = quickened
			Phobetor.begin(w, e, row[0], w.P.x, w.P.y)
			step(w, Phobetor.tell_time(e, row[0]), row[2])
			step(w, 1.2)
			assert_eq(w.P.hp, World.TUNING.hearts, "%s is avoidable (quickened: %s)" % [row[0], quickened])


# ---------------- recovery ----------------
func test_ice_under_an_intercept_cannot_displace_or_suspend_the_leap() -> void:
	var w := arena()
	w.use_arena(w.realms.arena("pursuit_square"))
	w.P.x = 640
	w.P.y = 50
	var e := boss_at(w, Vector2(-140, 30))
	Phobetor.begin(w, e, "pounce", 920, -60)
	var mark := Vector2(e.ax, e.ay)
	assert_gte(mark.y, e.r)
	assert_lte(mark.x, w.W - e.r)
	assert_false(w.arena.blocks(mark, e.r))
	step(w, Phobetor.tell_time(e, "pounce") + DT)
	assert_true(e.leap)
	w.zones.append({"type": "ice", "x": e.x, "y": e.y, "r": 500.0, "t": 2.0, "max": 2.0})
	step(w, Phobetor.ATK.pounce.air + DT)
	assert_false(e.leap)
	assert_eq(e.st, "rest")
	assert_eq(e.pos(), mark)


func test_second_attack_reads_inward_and_outward_dodges() -> void:
	for outward in [false, true]:
		var w := arena()
		var e := boss_at(w, Vector2(-90, 0))
		e.st = "gap"
		e.atk = "pounce"
		e.phase2 = true
		e.ox = e.x
		e.oy = e.y
		e.target_at_tell = w.P.pos() + Vector2(-40 if outward else 40, 0)
		step(w, DT)
		assert_eq(e.atk, "lunge" if outward else "sweep")
		assert_eq(e.st, "tell")
		assert_false(Phobetor.marker(e).is_empty())


func test_hunt_leads_a_runner_and_locks_the_mark_on_commitment() -> void:
	var found_pounce := false
	for seed_in in range(1, 25):
		var w := arena(seed_in)
		var e := boss_at(w, Vector2(-170, 0))
		step(w, DT, Vector2.UP)
		Phobetor.hunt(w, e, w.P, 170.0)
		if e.atk != "pounce":
			continue
		found_pounce = true
		var landing := Vector2(e.ax, e.ay)
		assert_lt(landing.y, w.P.y, "he cuts ahead of a runner")
		assert_lte(w.P.pos().distance_to(landing), World.TUNING.move_speed * Phobetor.LEAD_SECONDS + 0.01)
		step(w, 0.2, Vector2.DOWN)
		assert_eq(Phobetor.marker(e).c, landing, "changing course after the tell beats tracking")
		break
	assert_true(found_pounce)


func test_hidden_sleeper_can_break_targeting_between_chained_attacks() -> void:
	var w := arena()
	var e := boss_at(w, Vector2(100, 0))
	e.phase2 = true
	e.st = "gap"
	e.atk = "lunge"
	e.wt = DT / 2
	w.P.hidden = 1.0
	step(w, DT)
	assert_eq(e.st, "rest")
	assert_true(Phobetor.marker(e).is_empty())


func test_committed_run_is_intercepted_but_reversing_escapes() -> void:
	for quickened in [false, true]:
		for reverse in [false, true]:
			var w := arena(11)
			w.P.x = 190.0
			var e := boss_at(w, Vector2(130, -100))
			step(w, 0.35, Vector2.RIGHT)
			e.phase2 = quickened
			e.recent = ["lunge", "lunge"]
			Phobetor.hunt(w, e, w.P, 160.0)
			assert_eq(e.atk, "pounce")
			var mark := Vector2(e.ax, e.ay)
			var duration := Phobetor.tell_time(e, "pounce") + float(Phobetor.ATK.pounce.air)
			assert_almost_eq(mark.x, w.P.x + duration * World.TUNING.move_speed, 0.1)
			step(w, duration + 0.05, Vector2.LEFT if reverse else Vector2.RIGHT)
			assert_eq(w.P.hp, World.TUNING.hearts if reverse else World.TUNING.hearts - 1)


func test_every_attack_ends_in_a_recovery_window() -> void:
	for p2 in [false, true]:
		for atk in Phobetor.ATTACKS:
			var w := arena()
			var e := boss_at(w, Vector2(200, 0))
			e.phase2 = p2
			w.P.inv = 100.0
			Phobetor.begin(w, e, atk, w.P.x, w.P.y)
			e.chain = 0
			var t := 0.0
			while e.st != "rest" and t < 5.0:
				step(w, DT)
				t += DT
			assert_eq(e.st, "rest", "%s ends in recovery" % atk)
			assert_gte(e.wt, 0.75, "%s recovery is a real window (phase 2: %s)" % [atk, p2])
			assert_false(Phobetor.biting(e), "he doesn't bite while recovering")
			var hp := e.hp
			w.hurt(e, 10.0)
			assert_almost_eq(hp - e.hp, 10.0 * Phobetor.RECOVER_DMG, 0.01, "recovery takes extra damage")


# ---------------- phase 2 ----------------
func test_phase_2_triggers_at_half_health() -> void:
	var w := arena()
	var e := boss_at(w, Vector2(200, 0))
	w.hurt(e, e.max_hp * 0.5 - 1.0)
	assert_false(e.phase2, "not yet above half")
	w.hurt(e, 2.0)
	assert_true(e.phase2, "quickens at half health")
	assert_gt(Phobetor.speed(e), Phobetor.STATS.sp, "he's faster")


func test_phase_2_chains_two_attacks_with_a_clear_gap() -> void:
	var w := arena()
	var e := boss_at(w, Vector2(80, 0))
	e.phase2 = true
	e.cd = 0.0
	w.P.inv = 100.0
	step(w, DT)
	assert_eq(e.st, "tell")
	var first := e.atk
	var t := 0.0
	while e.st != "gap" and t < 5.0:
		step(w, DT)
		t += DT
	assert_eq(e.st, "gap", "a gap follows the first attack")
	var gap := 0.0
	while e.st == "gap":
		assert_true(Phobetor.marker(e).is_empty(), "no marker during the gap")
		assert_false(Phobetor.biting(e), "no damage during the gap")
		step(w, DT)
		gap += DT
	assert_gte(gap, 0.5, "the gap is clear")
	assert_eq(e.st, "tell", "then a fresh, marked attack")
	assert_ne(e.atk, first, "never the same attack twice in a chain")
	while e.st != "rest" and t < 10.0:
		step(w, DT)
		t += DT
	assert_eq(e.st, "rest", "two attacks, then recovery")


# ---------------- crowd control ----------------
func test_updraft_lifts_him_briefly() -> void:
	var w := arena()
	var e := boss_at(w, Vector2(200, 0))
	var mare := w.spawn("mare", w.P.pos() + Vector2(-200, 0))
	e.air = 1.3
	mare.air = 1.3
	step(w, 0.4)
	assert_true(e.air > 0.0 or e.guard > 0.0, "it still lifts him")
	step(w, 0.3)
	assert_eq(e.air, 0.0, "but briefly")
	assert_gt(mare.air, 0.0, "a normal enemy stays up longer")


func test_heavyfoot_slows_him_less() -> void:
	var w := arena()
	var e := boss_at(w, Vector2(200, 0))
	var base := Phobetor.speed(e)
	e.heavy = 1
	assert_lt(Phobetor.speed(e), base, "Heavyfoot still slows him")
	assert_gt(Phobetor.speed(e), base * 0.3, "but less than other enemies")


func test_control_mid_attack_knocks_him_into_recovery_then_steadfast() -> void:
	var w := arena()
	var e := boss_at(w, Vector2(200, 0))
	Phobetor.begin(w, e, "lunge", w.P.x, w.P.y)
	e.pin = 0.5
	step(w, DT)
	assert_eq(e.st, "rest", "pinned mid-tell: the attack breaks")
	step(w, 0.5)
	assert_gt(e.guard, 0.0, "then he's steadfast for a moment")
	e.pin = 1.0
	step(w, DT)
	assert_eq(e.pin, 0.0, "control slides off while steadfast")


# ---------------- the Loop ----------------
func test_he_never_changes_the_loop() -> void:
	var w := arena(3)
	var order := w.loop.slots.map(func(s): return s.id)
	var e := w.spawn("phobetor", w.P.pos() + Vector2(150, 0))
	e.cd = 0.0
	for i in 40:
		step(w, 0.5, Vector2(cos(i), sin(i)))
		if w.phase != "play":
			break
		if i == 10:
			w.hurt(e, e.max_hp * 0.55) # into phase 2
	assert_eq(w.loop.slots.map(func(s): return s.id), order, "slot order unchanged")
	assert_true(w.loop.flips.is_empty(), "no slot flipped")
	assert_false(w.loop.silenced, "nothing silenced")
	var src := FileAccess.get_file_as_string("res://sim/phobetor.gd")
	assert_false(src.contains("loop"), "phobetor.gd never references the Loop")


# ---------------- the run ----------------
func test_room_six_is_phobetor_and_clearing_it_ends_the_realm() -> void:
	var w := World.new(1)
	w.start()
	assert_eq(w.rooms.size(), 6)
	assert_eq(w.rooms[5].kind, "boss")
	w.room = 5
	w.start_room()
	assert_true(w.is_boss_room())
	step(w, 1.2)
	var b := w.boss()
	assert_not_null(b, "Phobetor walks in")
	w.kill(b)
	step(w, 3.0)
	assert_eq(w.phase, "cleared", "Realm cleared")
	assert_eq(w.run_summary().result, "cleared")


func test_dying_records_the_room() -> void:
	var w := World.new(1)
	w.start()
	w.P.hp = 1
	w.hit_player()
	assert_eq(w.phase, "over")
	var s := w.run_summary()
	assert_eq(s.death_room, 1)
	assert_true(s.rooms[0].died)


func test_room_rewards_advance_once_and_pause_run_stats() -> void:
	var w := World.new(1)
	w.start()
	for n in range(1, 6):
		assert_eq(w.room, n)
		step(w, 0.2)
		w.enemies = []; w.spawn_q = [] # a real clear only happens once the room is empty
		w.room_cleared()
		assert_eq(w.phase, "play", "the doors open in the courtyard")
		assert_false(w.exits.is_empty())
		var snapshot := w.run_summary()
		step(w, 1.0)
		assert_eq(w.run_summary(), snapshot)
		assert_almost_eq(float(snapshot.rooms.back().time), 0.2, 0.05)
		w.take_exit({"kind": "card"})
		assert_eq(w.phase, "reward")
		assert_eq(w.reward.options.size(), 3)
		var card: String = w.reward.options[0]
		w.pick_reward(card)
		assert_eq(w.loop.pocket.back().id, card)
		w.pick_reward(card)
		assert_eq(w.room, n + 1)
	assert_true(w.is_boss_room())
	assert_eq(w.stats.size(), 6)
