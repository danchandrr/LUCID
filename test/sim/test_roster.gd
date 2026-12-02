## The Phase 2 roster's behaviors (CLAUDE.md, "Cast and Phase 2 roster") and the bestiary
## guardrails: every attack is telegraphed first, nothing is unavoidable, the Loop is never
## reordered and movement controls are never reversed.
extends GutTest

const STILL := Vector2.ZERO
const DT := 1.0 / 60.0

var F := World.FOE


func arena(seed_in := 1) -> World:
	var w := World.new(seed_in)
	w.resize(800, 400)
	w.reset()
	w.phase = "play"
	w.wave = 1
	# Harmless cards, and a pulse so slow the Loop never fires on its own during a test.
	w.loop.slots = ["catchup", "catchup", "catchup", "catchup"].map(func(id): return w.loop.make(id))
	w.loop.tuning.pulse = 1000.0
	w.baku.hungry = false # small Baku has eaten this room: pillows flip (test_baku.gd covers its bite)
	return w


func step(w: World, seconds: float, mv := STILL) -> void:
	for i in roundi(seconds / DT):
		w.update(DT, mv)


func near(w: World, type: String, offset: Vector2) -> SimEnemy:
	var e := w.spawn(type, w.P.pos() + offset)
	e.cd = 0.0
	return e


# ---------------- Mare ----------------
func test_mare_tells_then_charges_in_a_straight_line() -> void:
	var w := arena()
	var e := near(w, "mare", Vector2(150, 0))
	step(w, DT)
	assert_eq(e.st, "tell", "the reins snap taut first")
	assert_almost_eq(e.lx, -1.0, 0.01, "the lane points at where you stood")
	var at := e.pos()
	step(w, F.mare_tell - 0.1)
	assert_eq(e.st, "tell", "no charge before the tell ends")
	assert_almost_eq(e.pos().distance_to(at), 0.0, 0.5, "it holds still while telling")
	w.P.y -= 70.0 # step out of the lane
	step(w, 0.15)
	assert_eq(e.st, "act", "now it charges")
	step(w, F.mare_charge)
	assert_almost_eq(e.y, at.y, 0.5, "straight: it never turned toward you")
	assert_lt(e.x, at.x - 100.0, "it covered the lane")
	assert_eq(w.P.hp, World.TUNING.hearts, "stepping out of the lane avoids it")


func test_mare_charge_hits_if_you_stay_in_the_lane() -> void:
	var w := arena()
	near(w, "mare", Vector2(150, 0))
	step(w, F.mare_tell + F.mare_charge + 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts - 1)


# ---------------- Oneiroi ----------------
func test_oneiroi_mimic_the_last_cast_after_a_visible_wind_up() -> void:
	var w := arena()
	w.do_card({"type": "card", "card": "rain", "kind": "cast", "slot": 0, "inverted": false, "strength": 1.0,
		"delay": 0.0, "echo": false, "broken": false, "casts_before": 0, "casts_after": 0, "loop_length": 4})
	assert_eq(w.last_cast, "rain", "the world remembers the last Cast")
	var e := near(w, "oneiroi", Vector2(150, 0))
	step(w, DT)
	assert_eq(e.st, "tell")
	assert_eq(e.copy, "rain", "it shows which Cast it is copying")
	step(w, F.oneiroi_tell - 0.1)
	assert_eq(w.eproj.size(), 0, "nothing fired during the wind-up")
	step(w, 0.15)
	assert_eq(w.eproj.size(), 1)
	assert_eq(w.eproj[0].kind, "mimic")
	assert_eq(w.eproj[0].card, "rain")


func test_oneiroi_arrive_as_a_swarm() -> void:
	var w := arena()
	w.spawn_entry("oneiroi")
	assert_eq(w.enemies.filter(func(e): return e.type == "oneiroi").size(), F.oneiroi_group)


func test_area_damage_clears_oneiroi_with_no_chain_explosion() -> void:
	var w := arena()
	var swarm := []
	for k in 3:
		swarm.append(w.spawn("oneiroi", w.P.pos() + Vector2(120 + k * 8, 0)))
	var mare := w.spawn("mare", w.P.pos() + Vector2(150, 60))
	var single := w.spawn("oneiroi", w.P.pos() + Vector2(-200, 0))
	w.hurt(single, 1.0)
	assert_false(single.dead, "a single weak hit doesn't clear one")
	w.ring(w.P.x + 128, w.P.y, 30.0, 1.0, ArtPalette.c("threat"))
	assert_true(swarm.all(func(e): return e.dead), "area damage clears the swarm")
	assert_eq(mare.hp, mare.max_hp, "nothing explodes into its neighbors")
	assert_eq(w.rings.size(), 1, "no chain of blasts")
	assert_eq(w.P.hp, World.TUNING.hearts)


# ---------------- Alp ----------------
func test_alp_marks_its_cone_before_pressing() -> void:
	var w := arena()
	var e := near(w, "alp", Vector2(100, 0))
	step(w, DT)
	assert_eq(e.st, "tell", "the hand rises first")
	assert_true(w.alp_cone_hits(e, w.P.pos()), "the marked cone covers you")
	step(w, F.alp_tell - 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts, "no damage during the tell")
	step(w, 0.15)
	assert_eq(w.P.hp, World.TUNING.hearts - 1, "the press lands in the cone")


func test_alp_cone_only_hits_inside() -> void:
	var w := arena()
	var e := near(w, "alp", Vector2(100, 0))
	step(w, DT)
	w.P.y -= 60.0 # step to the side during the tell
	assert_false(w.alp_cone_hits(e, w.P.pos()))
	step(w, F.alp_tell + 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts, "outside the narrow cone is safe")
	var o := Vector2.ZERO
	assert_true(World.in_cone(o, Vector2.RIGHT, 170.0, 0.25, Vector2(120, 10)))
	assert_false(World.in_cone(o, Vector2.RIGHT, 170.0, 0.25, Vector2(60, 40)), "beside it")
	assert_false(World.in_cone(o, Vector2.RIGHT, 170.0, 0.25, Vector2(200, 0)), "past its end")
	assert_false(World.in_cone(o, Vector2.RIGHT, 170.0, 0.25, Vector2(-30, 0)), "behind it")


func test_alp_recovery_is_a_window_to_punish() -> void:
	var w := arena()
	var e := near(w, "alp", Vector2(100, 0))
	step(w, DT)
	w.P.y -= 60.0 # out of the cone, so the press misses
	step(w, F.alp_tell + 0.3)
	assert_eq(w.P.hp, World.TUNING.hearts)
	assert_eq(e.st, "rest", "recovering")
	var at := e.pos()
	w.P.x = e.x - e.r - 4.0 # walk right up to it
	w.P.y = e.y
	step(w, 0.5)
	assert_almost_eq(e.pos().distance_to(at), 0.0, 0.5, "it can't move while recovering")
	assert_eq(w.P.hp, World.TUNING.hearts, "and doesn't bite")
	var hp := e.hp
	w.hurt(e, 10.0)
	assert_almost_eq(hp - e.hp, 10.0 * F.alp_recover_dmg, 0.001, "it takes extra damage")


# ---------------- Old Hag ----------------
func test_old_hag_marks_her_circle_then_slows_until_the_knot_is_struck() -> void:
	var w := arena()
	var hag := near(w, "old_hag", Vector2(100, 0))
	step(w, DT)
	assert_eq(hag.st, "tell")
	assert_eq(Vector2(hag.ax, hag.ay), w.P.pos(), "the circle is marked where you stood")
	assert_false(w.in_hag_circle(w.P), "nothing slows you during the tell")
	step(w, F.hag_tell + 0.05)
	assert_true(w.in_hag_circle(w.P), "the circle is spun")
	var knots := w.enemies.filter(func(e): return e.type == "knot")
	assert_eq(knots.size(), 1, "with a knot at its center")
	var x0 := w.P.x
	step(w, 0.5, Vector2.LEFT)
	assert_almost_eq(x0 - w.P.x, World.TUNING.move_speed * F.hag_slow * 0.5, 2.0, "walking is slowed")
	assert_eq(w.P.hp, World.TUNING.hearts, "the circle never deals damage")
	w.hurt(knots[0], 5.0)
	assert_false(w.in_hag_circle(w.P), "striking the knot unravels it")
	x0 = w.P.x
	step(w, 0.25, Vector2.LEFT)
	assert_almost_eq(x0 - w.P.x, World.TUNING.move_speed * 0.25, 2.0, "full speed again")


func test_dashing_is_not_slowed_by_the_circle() -> void:
	var w := arena()
	near(w, "old_hag", Vector2(100, 0))
	step(w, F.hag_tell + 0.05)
	assert_true(w.in_hag_circle(w.P))
	w.P.fx = -1.0; w.P.fy = 0.0
	var x0 := w.P.x
	w.dash()
	step(w, 0.1)
	assert_almost_eq(x0 - w.P.x, World.TUNING.dash_speed * 0.1, 3.0)


func test_one_circle_per_hag_and_it_unravels_on_its_own() -> void:
	var w := arena()
	near(w, "old_hag", Vector2(100, 0))
	step(w, F.hag_tell + 4.0)
	assert_eq(w.zones.filter(func(z): return z.type == "hag_circle").size(), 1)
	for z in w.zones:
		z.t = 0.01
	step(w, 0.1)
	assert_eq(w.zones.size(), 0)
	assert_eq(w.enemies.filter(func(e): return e.type == "knot").size(), 0, "the knot goes with it")


# ---------------- Makura-gaeshi ----------------
func test_makura_previews_its_target_slot_before_the_flip() -> void:
	var w := arena()
	var e := near(w, "makura_gaeshi", Vector2(200, 0))
	step(w, DT)
	assert_eq(e.st, "tell", "the pillow lifts first")
	var s := e.slot
	assert_true(s >= 0 and s != w.loop.next, "a slot with time to see it, never the one about to fire")
	assert_eq(w.flip_targets(), [s], "previewed on the strip during the tell")
	assert_true(w.loop.flips.is_empty(), "nothing flipped yet")
	step(w, F.makura_tell + 0.05)
	assert_eq(w.eproj.size(), 1)
	assert_eq(w.eproj[0].kind, "pillow")
	assert_eq(w.flip_targets(), [s], "still previewed while the pillow flies")
	step(w, 1.4)
	assert_true(w.loop.is_flipped(s), "it connected: the slot is marked")
	assert_eq(w.flip_targets(), [], "the preview became the mark")
	assert_eq(w.P.hp, World.TUNING.hearts, "a pillow never deals damage")
	var evs: Array = w.loop.fire_loop()
	var c: Array = evs.filter(func(ev): return ev.type == "card" and ev.slot == s)
	assert_true(c[0].inverted, "the marked slot fires inverted")
	assert_false(w.loop.is_flipped(s), "once")


func test_a_missed_pillow_clears_the_preview() -> void:
	var w := arena()
	near(w, "makura_gaeshi", Vector2(200, 0))
	step(w, F.makura_tell + 0.05)
	assert_eq(w.flip_targets().size(), 1)
	w.P.y -= 120.0 # out of its path
	step(w, 2.2)
	assert_eq(w.flip_targets(), [], "the pillow is gone")
	assert_true(w.loop.flips.is_empty(), "and flipped nothing")


func test_dashing_through_the_pillow_avoids_the_flip() -> void:
	var w := arena()
	near(w, "makura_gaeshi", Vector2(200, 0))
	step(w, F.makura_tell + 0.05)
	w.P.inv = 5.0 # as if mid-dash the whole time
	step(w, 1.6)
	assert_true(w.loop.flips.is_empty())


func test_stopping_the_makura_mid_tell_cancels_the_preview() -> void:
	var w := arena()
	var e := near(w, "makura_gaeshi", Vector2(200, 0))
	step(w, DT)
	assert_eq(w.flip_targets().size(), 1)
	e.fr = 1.0 # frozen
	step(w, DT)
	assert_eq(w.flip_targets(), [])


func test_makura_never_reorders_the_loop_or_reverses_movement() -> void:
	var w := arena()
	w.loop.slots = ["rain", "frost", "moth_swarm", "avalanche"].map(func(id): return w.loop.make(id))
	var before := w.loop.order()
	near(w, "makura_gaeshi", Vector2(200, 0))
	step(w, F.makura_tell + 1.5)
	assert_false(w.loop.flips.is_empty(), "a slot was flipped")
	assert_eq(w.loop.order(), before, "same cards, same order")
	var x0 := w.P.x
	step(w, 0.2, Vector2.LEFT)
	assert_lt(w.P.x, x0, "left is still left")


# ---------------- waves ----------------
func test_waves_spawn_only_the_phase_2_roster() -> void:
	var w := World.new(5)
	w.resize(800, 400)
	w.start()
	var seen := {}
	for n in 5:
		for s in w.spawn_q:
			seen[s.type] = true
		w.start_wave()
	for t in seen:
		assert_true(t in ["mare", "oneiroi", "alp", "old_hag", "makura_gaeshi"], t)
	assert_eq(seen.size(), 5, "all five appear")
