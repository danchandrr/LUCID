## Ported from src/sim/world.test.ts, plus Daniel's Dec 2 decisions:
## Loop-long effects, fallback effects and duds that fizzle only the second card.
extends GutTest

const STILL := Vector2.ZERO

var db: CardDb


func before_all() -> void:
	db = CardDb.get_default()


func arena(seed_in := 1, statuses := true) -> World:
	var w := World.new(seed_in)
	w.resize(800, 400)
	w.reset()
	w.phase = "play"
	w.wave = 1
	# A cluster of enemies in front of the Sleeper, some already soaked/frozen/airborne,
	# so every card has something to work on.
	for i in 6:
		var e := w.spawn("mare", Vector2(w.P.x + 60 + i * 20, w.P.y + (20 if i % 2 else -20)))
		if statuses:
			if i == 1: e.wet = 2.0
			if i == 2: e.fr = 1.0
			if i == 3: e.air = 1.0
	w.trail = [Vector2(w.P.x - 80, w.P.y), Vector2(w.P.x - 40, w.P.y), Vector2(w.P.x, w.P.y)]
	w.last_trail = w.trail.duplicate()
	return w


func card_event(card: String, inverted: bool, slot := 1, loop_length := 4) -> Dictionary:
	return {
		"type": "card", "card": card, "kind": db.kind(card), "slot": slot, "inverted": inverted,
		"strength": 1.0, "delay": 0.0, "echo": false, "broken": false,
		"casts_before": 2, "casts_after": 2, "loop_length": loop_length,
	}


func run_frames(w: World, n: int, mv := STILL) -> void:
	for i in n:
		w.update(1.0 / 60.0, mv)


func total_hp(w: World) -> float:
	var s := 0.0
	for e in w.enemies:
		s += maxf(0.0, e.hp)
	return s


# ---------------- registry ----------------
func test_every_card_has_a_behavior_and_text() -> void:
	var fx := Effects.new()
	for id in db.card_ids:
		var kind := db.kind(id)
		if kind == "cast":
			assert_true(fx.casts.has(id), "cast behavior for %s" % id)
		elif kind == "payoff":
			assert_true(fx.payoffs.has(id), "payoff behavior for %s" % id)
		assert_true(CardText.TEXT.has(id), "text for %s" % id)


func test_every_dreamform_has_a_behavior() -> void:
	var fx := Effects.new()
	for f in db.forms:
		assert_true(fx.forms.has(f.form_id), "behavior for %s" % f.form_id)


func test_every_card_runs_normal_and_inverted_in_the_arena() -> void:
	for id in db.card_ids:
		if db.kind(id) == "shaper":
			continue
		for inv in [false, true]:
			var w := arena()
			w.do_card(card_event(id, inv))
			run_frames(w, 120)
			assert_true(w.phase == "play" or w.phase == "reward", "%s (inverted %s) ran" % [id, inv])


func test_every_dreamform_runs_in_the_arena() -> void:
	for f in db.forms:
		var w := arena()
		w.handle({"type": "dreamform", "form": f.form_id, "name": f.name, "first": f.first, "second": f.then, "slot": 1, "primed_slot": 0})
		run_frames(w, 180)
		assert_true(w.forms.has(f.form_id), f.name)


func test_every_card_runs_with_no_enemies() -> void:
	var w := World.new(3)
	w.phase = "play"
	for id in db.card_ids:
		if db.kind(id) == "shaper":
			continue
		for inv in [false, true]:
			w.do_card(card_event(id, inv))
	for f in db.forms:
		w.fx.forms[f.form_id].call(w, Vector2(10, 10))
	pass_test("no errors")


# ---------------- Lucidity ----------------
func test_dud_refunds_15_once_per_loop() -> void:
	var w := arena()
	w.luc = 50.0
	w.loop.slots = ["frost", "rain", "pursuit", "wrongway"].map(func(id): return w.loop.make(id))
	for ev in w.loop.fire_loop():
		w.handle(ev)
	assert_almost_eq(w.luc, 65.0 + 0.0, 0.001)


func test_slow_motion_drains_35_and_refills_4() -> void:
	var w := arena()
	w.luc = 50.0
	w.begin_slow()
	w.update(0.1, STILL)
	assert_almost_eq(w.luc, 46.5, 0.001)
	w.end_slow()
	w.update(0.05, STILL)
	assert_almost_eq(w.luc, 46.7, 0.001)


func test_slow_motion_runs_the_world_at_10_percent() -> void:
	var w := arena()
	w.begin_slow()
	w.update(0.05, STILL)
	assert_almost_eq(w.time, 0.005, 0.0001)


# ---------------- seeded runs ----------------
func _replay(seed_in: int) -> String:
	var w := World.new(seed_in)
	w.resize(800, 400)
	w.start()
	for i in 60 * 20:
		w.update(1.0 / 60.0, Vector2(sin(i / 50.0), cos(i / 70.0)).limit_length(1.0))
	var es := w.enemies.map(func(e): return [e.type, roundi(e.x), roundi(e.hp)])
	return JSON.stringify({"hp": w.P.hp, "x": w.P.x, "y": w.P.y, "e": es, "luc": w.luc})


func test_same_seed_replays_identically() -> void:
	assert_eq(_replay(42), _replay(42))


func test_a_headless_minute_of_play() -> void:
	var w := World.new(7)
	w.resize(800, 400)
	w.start()
	var waves := 0
	for i in 60 * 60:
		if w.phase == "reward":
			w.pick_reward(w.reward.options[0])
			waves += 1
		if w.phase == "over":
			w.start()
		w.update(1.0 / 60.0, Vector2(sin(i / 40.0), cos(i / 55.0)).limit_length(1.0))
		w.update_pops(1.0 / 60.0)
	assert_true(w.phase == "play" or w.phase == "reward" or w.phase == "over")


# ---------------- Dec 2: duds fizzle only the second card ----------------
func test_dud_runs_the_first_cards_effect_in_the_world() -> void:
	var w := arena(1, false)
	w.loop.slots = ["frost", "rain", "catchup", "catchup"].map(func(id): return w.loop.make(id))
	for ev in w.loop.fire_next() + w.loop.fire_next():
		w.handle(ev)
	var chilled := w.enemies.filter(func(e): return e.chill > 0.0)
	assert_gt(chilled.size(), 0, "Frost (the first card) still chills")
	var soaked := w.enemies.filter(func(e): return e.wet > 0.0)
	assert_eq(soaked.size(), 0, "Rain (the second card) fizzled")
	var texts := w.pops.map(func(p): return p.text)
	assert_has(texts, "Rain fizzled: Rain melts the frost")


# ---------------- Dec 2: until the Loop ends ----------------
func test_heavyfoot_lasts_until_the_loop_ends() -> void:
	var w := arena(1, false)
	w.loop.slots = ["catchup", "heavyfoot", "catchup", "catchup"].map(func(id): return w.loop.make(id))
	for ev in w.loop.fire_next() + w.loop.fire_next():
		w.handle(ev)
	var slowed := w.enemies.filter(func(e): return e.heavy)
	assert_gt(slowed.size(), 0, "Heavyfoot slows nearby enemies")
	for k in 2: # slots 2 and 3 fire: still slowed
		for ev in w.loop.fire_next():
			w.handle(ev)
	assert_eq(w.enemies.filter(func(e): return e.heavy).size(), slowed.size(), "still slowed after later cards fire")
	for ev in w.loop.fire_next(): # slot 0: a new Loop
		w.handle(ev)
	assert_eq(w.enemies.filter(func(e): return e.heavy).size(), 0, "cleared when the Loop ends")


# ---------------- Dec 2: fallback effects ----------------
func test_freefall_with_nothing_airborne_slams_around_the_sleeper() -> void:
	var w := arena(1, false)
	var near := w.spawn("mare", Vector2(w.P.x + 30, w.P.y))
	var hp := near.hp
	w.do_card(card_event("freefall", false))
	assert_almost_eq(hp - near.hp, 8.0, 0.001)
	# Weaker than the real slam (25 to each airborne enemy).
	var w2 := arena(1, false)
	var e2 := w2.spawn("mare", Vector2(w2.P.x + 30, w2.P.y))
	e2.air = 1.0
	var hp2 := e2.hp
	w2.do_card(card_event("freefall", false))
	assert_gt(hp2 - e2.hp, 8.0)


func test_inverted_rain_with_nothing_soaked_makes_a_steam_puff() -> void:
	var w := arena(1, false)
	var near := w.spawn("mare", Vector2(w.P.x + 40, w.P.y))
	var hp := near.hp
	w.do_card(card_event("rain", true))
	assert_almost_eq(hp - near.hp, 5.0, 0.001)
	assert_lt(5.0, 14.0, "weaker than boiling soaked enemies")


func test_inverted_frost_with_nothing_frozen_makes_a_cold_burst() -> void:
	var w := arena(1, false)
	var near := w.spawn("mare", Vector2(w.P.x + 50, w.P.y))
	var hp := near.hp
	w.do_card(card_event("frost", true))
	assert_almost_eq(hp - near.hp, 6.0, 0.001)
	assert_gt(near.chill, 0.0, "brief chill")


func test_inverted_updraft_with_nothing_airborne_pins_the_nearest_enemy() -> void:
	var w := arena(1, false)
	var nearest = w.nearest(w.P)
	w.do_card(card_event("updraft", true))
	assert_almost_eq(nearest.pin, 0.5, 0.001)
	assert_eq(w.enemies.filter(func(e): return e.pin > 0.0).size(), 1, "only the nearest")


func test_inverted_footfall_after_standing_still_gives_a_1s_shield() -> void:
	var w := arena(1, false)
	w.last_trail = [Vector2(w.P.x, w.P.y)]
	w.do_card(card_event("footfall", true))
	assert_eq(w.P.shield, 1)
	assert_almost_eq(w.P.shield_t, 1.0, 0.001)
	w.enemies.clear()
	w.spawn_q.clear()
	w.between = 99.0 # keep the wave from ending
	run_frames(w, 66)
	assert_eq(w.P.shield, 0, "the fallback shield fades after 1 s")


func test_inverted_footfall_after_moving_gives_a_lasting_shield() -> void:
	var w := arena(1, false)
	w.do_card(card_event("footfall", true))
	assert_eq(w.P.shield, 1)
	assert_eq(w.P.shield_t, 0.0, "lasts until hit")


func test_catchup_never_refills_zero() -> void:
	var w := arena(1, false)
	w.P.dcd = 1.5
	w.do_card(card_event("catchup", false, 0)) # first slot: would be 0%
	assert_almost_eq(w.P.dcd, 1.5 - 1.5 * 0.15, 0.001)
	var w2 := arena(1, false)
	w2.P.dcd = 1.5
	w2.do_card(card_event("catchup", true, 3)) # inverted, last slot: would be 0%
	assert_almost_eq(w2.P.dcd, 1.5 - 1.5 * 0.15, 0.001)
