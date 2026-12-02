## Ported from src/loop/engine.test.ts, with Daniel's Dec 2 dud rule applied:
## the first card fires normally and only the second card fizzles.
extends GutTest

## Catchup has no reactions with anything, so it is a neutral filler card.
const FILL := "catchup"

var db: CardDb


func before_all() -> void:
	db = CardDb.get_default()


func eng(slot_ids: Array, pocket_ids: Array = []) -> LoopEngine:
	return LoopEngine.new(db, slot_ids, pocket_ids)


func of(evs: Array, type: String) -> Array:
	return evs.filter(func(e): return e.type == type)


func cards(evs: Array) -> Array:
	return of(evs, "card")


func fired(evs: Array, id: String) -> Array:
	return cards(evs).filter(func(e): return e.card == id)


func pair_name(r: Dictionary) -> String:
	return "%s > %s%s" % [r.first, r.then, (" (%s)" % r.name) if r.name != null else ""]


func reacting() -> Array:
	return db.forms + db.duds


# ---------------- card data ----------------
func test_card_data_counts() -> void:
	assert_eq(db.cards.size(), 20, "20 cards")
	assert_eq(db.forms.size(), 12, "12 Dreamforms")
	assert_eq(db.duds.size(), 10, "10 duds")
	assert_eq(db.normals.size(), 2, "2 normal reverse orders")
	assert_eq(db.rules.size(), 14, "14 combat rules")


func test_every_dreamform_has_a_unique_id() -> void:
	var ids := {}
	for f in db.forms:
		assert_true(f.form_id != null and f.form_id != "", "form id for %s" % f.name)
		ids[f.form_id] = true
	assert_eq(ids.size(), 12)


func test_cards_json_carries_the_dec_2_decisions() -> void:
	assert_string_contains(db.card("heavyfoot").effect, "until the Loop ends")
	for id in ["freefall", "rain", "frost", "updraft", "footfall", "catchup"]:
		assert_ne(db.card(id).fallback, "", "%s lists its fallback" % id)
	var dud_rule = db.rules.filter(func(r): return r.mechanic == "Dud")[0]
	assert_string_contains(dud_rule.rule, "second card fizzles")
	for d in db.duds:
		assert_string_contains(d.result, "second card fizzles", pair_name(d))


func test_only_echo_and_invert_are_shapers() -> void:
	var shapers := db.card_ids.filter(func(id): return db.kind(id) == "shaper")
	shapers.sort()
	assert_eq(shapers, ["echo", "invert"])


# ---------------- every card fires ----------------
func test_every_card_fires_normally() -> void:
	for id in db.card_ids:
		if db.kind(id) == "shaper":
			continue
		var evs := eng([id, FILL, FILL, FILL]).fire_next()
		var f := fired(evs, id)
		assert_eq(f.size(), 1, "%s fires" % id)
		if f.size() == 1:
			assert_false(f[0].inverted, "%s not inverted" % id)


func test_every_card_fires_inverted_after_invert() -> void:
	for id in db.card_ids:
		if db.kind(id) == "shaper":
			continue
		var e := eng(["invert", id, FILL, FILL])
		var evs := e.fire_next() + e.fire_next()
		var f := fired(evs, id)
		assert_eq(f.size(), 1, "%s fires inverted" % id)
		if f.size() == 1:
			assert_true(f[0].inverted, "%s inverted" % id)


func test_shapers_ready_themselves_instead_of_firing() -> void:
	for id in ["echo", "invert"]:
		var evs := eng([id, FILL, FILL, FILL]).fire_next()
		assert_eq(of(evs, "shaper"), [{"type": "shaper", "slot": 0, "card": id}], id)
		assert_eq(cards(evs).size(), 0, id)


# ---------------- Dreamforms ----------------
func test_each_dreamform_triggers() -> void:
	for f in db.forms:
		var e := eng([f.first, f.then, FILL, FILL])
		var first := e.fire_next()
		assert_eq(of(first, "prime"), [{"type": "prime", "slot": 0, "card": f.first}], pair_name(f) + " primes")
		assert_eq(cards(first).size(), 0, pair_name(f) + " holds its effect")
		var second := e.fire_next()
		var forms := of(second, "dreamform")
		assert_eq(forms.size(), 1, pair_name(f) + " fuses")
		if forms.size() == 1:
			assert_eq(forms[0].form, f.form_id, pair_name(f))
			assert_eq(forms[0].name, f.name, pair_name(f))
			assert_eq([forms[0].first, forms[0].second, forms[0].slot, forms[0].primed_slot], [f.first, f.then, 1, 0], pair_name(f))
		# The fusion replaces both normal effects.
		assert_eq(cards(second).size(), 0, pair_name(f) + " replaces both effects")
		assert_null(e.primed, pair_name(f))


func test_a_card_joins_at_most_one_dreamform_per_cycle() -> void:
	# Rain+Frost = Ice Rink. Frost+Footfall would be Thin Ice, but Frost is already spent.
	var evs := eng(["rain", "frost", "footfall", FILL]).fire_loop()
	assert_eq(of(evs, "dreamform").map(func(d): return d.form), ["ice_rink"])
	assert_eq(fired(evs, "footfall").size(), 1)


func test_a_card_joins_at_most_one_reaction_per_cycle() -> void:
	# Wrongway+Pursuit = Neverwhere. Pursuit+Heavyfoot would be a dud, but Pursuit is spent.
	var evs := eng(["wrongway", "pursuit", "heavyfoot", FILL]).fire_loop()
	assert_eq(of(evs, "dreamform").map(func(d): return d.form), ["neverwhere"])
	assert_eq(of(evs, "dud").size(), 0)
	assert_eq(fired(evs, "heavyfoot").size(), 1)


func test_chains_resolve_left_to_right_in_pairs() -> void:
	var evs := eng(["updraft", "freefall", "milktooth", "frost"]).fire_loop()
	assert_eq(of(evs, "dreamform").map(func(d): return d.form), ["skyfall", "ivory_hail"])
	assert_eq(cards(evs).size(), 0)


func test_both_fused_cards_count_as_casts_for_avalanche() -> void:
	var evs := eng(["rain", "frost", "moth_swarm", "avalanche"]).fire_loop()
	assert_eq(fired(evs, "avalanche")[0].casts_before, 3)


# ---------------- duds (Dec 2 rule) ----------------
func test_each_dud_fires_the_first_card_and_fizzles_the_second() -> void:
	for d in db.duds:
		var e := eng([d.first, d.then, FILL, FILL])
		var evs := e.fire_next() + e.fire_next()
		assert_eq(of(evs, "prime").size(), 1, pair_name(d) + " primes")
		var duds := of(evs, "dud")
		assert_eq(duds.size(), 1, pair_name(d) + " duds")
		if duds.size() == 1:
			assert_eq([duds[0].first, duds[0].second, duds[0].refund, duds[0].reason], [d.first, d.then, 15.0, d.dream_logic], pair_name(d))
		var first := fired(evs, d.first)
		assert_eq(first.size(), 1, pair_name(d) + ": first card fires normally")
		if first.size() == 1:
			assert_false(first[0].inverted, pair_name(d))
			assert_false(first[0].broken, pair_name(d))
		assert_eq(fired(evs, d.then).size(), 0, pair_name(d) + ": second card fizzles")
		assert_eq(of(evs, "dreamform").size(), 0, pair_name(d))


func test_a_duds_first_card_counts_as_a_cast_but_the_fizzled_one_does_not() -> void:
	var evs := eng(["frost", "rain", "moth_swarm", "avalanche"]).fire_loop()
	assert_eq(fired(evs, "avalanche")[0].casts_before, 2)


func test_echo_before_a_dud_repeats_the_first_card() -> void:
	var evs := eng(["echo", "frost", "rain", "moth_swarm"]).fire_loop()
	assert_eq(fired(evs, "frost").map(func(c): return c.strength), [1.0, 0.6])
	assert_eq(fired(evs, "rain").size(), 0)
	assert_eq(fired(evs, "moth_swarm").size(), 1, "the Echo was used up by the first card")


# ---------------- dud refund ----------------
func test_refund_is_capped_at_once_per_loop() -> void:
	var e := eng(["frost", "rain", "pursuit", "wrongway"])
	assert_eq(of(e.fire_loop(), "dud").map(func(d): return d.refund), [15.0, 0.0])


func test_refund_resets_each_loop() -> void:
	var e := eng(["frost", "rain", "pursuit", "wrongway"])
	e.fire_loop()
	assert_eq(of(e.fire_loop(), "dud").map(func(d): return d.refund), [15.0, 0.0])
	assert_eq(of(e.fire_loop(), "dud").map(func(d): return d.refund), [15.0, 0.0])


# ---------------- normal reverse orders ----------------
func test_normal_pairs_fire_independently() -> void:
	for r in db.normals:
		var evs := eng([r.first, r.then, FILL, FILL]).fire_loop()
		assert_eq(of(evs, "prime").size(), 0, pair_name(r))
		assert_eq(of(evs, "dud").size(), 0, pair_name(r))
		assert_eq(of(evs, "dreamform").size(), 0, pair_name(r))
		assert_eq(fired(evs, r.first).size(), 1, pair_name(r))
		assert_eq(fired(evs, r.then).size(), 1, pair_name(r))


# ---------------- inverted cards never react ----------------
func test_inverted_cards_never_react() -> void:
	for r in reacting():
		var evs := eng(["invert", r.first, r.then, FILL]).fire_loop()
		assert_eq(of(evs, "prime").size(), 0, "Invert > " + pair_name(r))
		assert_eq(of(evs, "dreamform").size(), 0, "Invert > " + pair_name(r))
		assert_eq(of(evs, "dud").size(), 0, "Invert > " + pair_name(r))
		var first := fired(evs, r.first)
		assert_eq(first.size(), 1, pair_name(r))
		if first.size() == 1:
			assert_true(first[0].inverted, pair_name(r))
		var then := fired(evs, r.then)
		assert_eq(then.size(), 1, pair_name(r))
		if then.size() == 1:
			assert_false(then[0].inverted, pair_name(r))


# ---------------- the Loop boundary ----------------
func test_nothing_reacts_across_the_loop_boundary() -> void:
	for r in reacting():
		var e := eng([r.then, FILL, FILL, r.first])
		var evs := e.fire_loop() + e.fire_loop()
		assert_eq(of(evs, "prime").size(), 0, pair_name(r))
		assert_eq(of(evs, "dreamform").size(), 0, pair_name(r))
		assert_eq(of(evs, "dud").size(), 0, pair_name(r))
		assert_eq(fired(evs, r.first).size(), 2, pair_name(r))
		assert_eq(fired(evs, r.then).size(), 2, pair_name(r))


func test_echo_in_the_last_slot_does_not_repeat_slot_0() -> void:
	var e := eng(["rain", FILL, FILL, "echo"])
	e.fire_loop()
	var rain := fired(e.fire_next(), "rain")
	assert_eq(rain.size(), 1)
	assert_false(rain[0].echo)


func test_invert_in_the_last_slot_does_not_invert_slot_0() -> void:
	var e := eng(["rain", FILL, FILL, "invert"])
	e.fire_loop()
	assert_false(fired(e.fire_next(), "rain")[0].inverted)


func test_cast_count_resets_each_loop() -> void:
	var e := eng(["rain", "moth_swarm", "avalanche", FILL])
	assert_eq(fired(e.fire_loop(), "avalanche")[0].casts_before, 2)
	assert_eq(fired(e.fire_loop(), "avalanche")[0].casts_before, 2)


# ---------------- broken primes ----------------
func test_broken_prime_when_the_primed_card_is_swapped_out() -> void:
	var e := eng(["rain", "frost", FILL, FILL], ["lamp"])
	assert_eq(of(e.fire_next(), "prime").size(), 1)
	e.swap("loop", 0, "pocket", 0)
	var evs := e.fire_next()
	var rain := fired(evs, "rain")
	assert_eq(rain.size(), 1)
	assert_true(rain[0].broken)
	assert_false(rain[0].inverted)
	assert_eq(rain[0].slot, 0)
	assert_eq(of(evs, "dreamform").size(), 0)
	assert_eq(fired(evs, "frost").size(), 1, "Frost carries on normally")
	assert_eq(cards(evs).map(func(c): return c.card), ["rain", "frost"], "primed card fires first")


func test_broken_prime_when_its_partner_is_swapped_out() -> void:
	var e := eng(["rain", "frost", FILL, FILL], ["lamp"])
	e.fire_next()
	e.swap("loop", 1, "pocket", 0)
	var evs := e.fire_next()
	assert_true(fired(evs, "rain")[0].broken)
	assert_eq(fired(evs, "lamp").size(), 1)
	assert_eq(of(evs, "dreamform").size(), 0)


func test_broken_prime_leaving_a_normal_pair() -> void:
	var e := eng(["spit", "lamp", FILL, FILL], ["moth_swarm"])
	assert_eq(of(e.fire_next(), "prime").size(), 1)
	e.swap("loop", 0, "pocket", 0)
	var evs := e.fire_next()
	assert_true(fired(evs, "spit")[0].broken)
	assert_eq(of(evs, "dreamform").size(), 0)


func test_a_new_partner_swapped_in_releases_its_own_reaction() -> void:
	var e := eng(["rain", "frost", FILL, FILL], ["footfall"])
	e.fire_next()
	e.swap("loop", 1, "pocket", 0)
	assert_eq(of(e.fire_next(), "dreamform").map(func(d): return d.form), ["undertow"])


func test_a_prime_cut_off_by_the_boundary_fires_alone_at_slot_0() -> void:
	var e := eng(["rain", "frost", FILL, FILL])
	e.fire_next()
	e.next = 0
	assert_true(fired(e.fire_next(), "rain")[0].broken)


# ---------------- Echo ----------------
func test_echo_repeats_at_60_percent_delayed() -> void:
	var rain := fired(eng(["echo", "rain", FILL, FILL]).fire_loop(), "rain")
	assert_eq(rain.map(func(r): return [r.strength, r.echo]), [[1.0, false], [0.6, true]])
	assert_gt(rain[1].delay, 0.0)


func test_echo_never_duplicates_a_dreamform_and_carries_over() -> void:
	var evs := eng(["echo", "rain", "frost", "moth_swarm"]).fire_loop()
	assert_eq(of(evs, "dreamform").size(), 1)
	assert_eq(fired(evs, "moth_swarm").map(func(m): return m.strength), [1.0, 0.6])


func test_echo_skips_over_invert() -> void:
	var evs := eng(["echo", "invert", "rain", FILL]).fire_loop()
	assert_eq(of(evs, "shaper").size(), 2)
	var rain := fired(evs, "rain")
	assert_eq(rain.size(), 2)
	assert_true(rain.all(func(r): return r.inverted))


func test_echo_repeats_a_payoff() -> void:
	var evs := eng(["echo", "avalanche", FILL, FILL]).fire_loop()
	assert_eq(fired(evs, "avalanche").map(func(a): return a.strength), [1.0, 0.6])


func test_echo_repeats_do_not_count_as_extra_casts() -> void:
	var evs := eng(["echo", "rain", "avalanche", FILL]).fire_loop()
	assert_eq(fired(evs, "avalanche")[0].casts_before, 1)


# ---------------- Invert ----------------
func test_invert_skips_over_echo() -> void:
	var rain := fired(eng(["invert", "echo", "rain", FILL]).fire_loop(), "rain")
	assert_eq(rain.size(), 2)
	assert_true(rain.all(func(r): return r.inverted))


func test_two_inverts_do_not_cancel_out() -> void:
	assert_true(fired(eng(["invert", "invert", "rain", FILL]).fire_loop(), "rain")[0].inverted)


func test_inverted_avalanche_counts_casts_after_it() -> void:
	var a = fired(eng(["invert", "avalanche", "rain", "moth_swarm"]).fire_loop(), "avalanche")[0]
	assert_true(a.inverted)
	assert_eq(a.casts_after, 2)


# ---------------- silence ----------------
func test_silence_cancels_the_next_card() -> void:
	var e := eng(["rain", FILL, FILL, FILL])
	e.silence_next()
	var evs := e.fire_next()
	assert_eq(of(evs, "silenced"), [{"type": "silenced", "slot": 0, "card": "rain"}])
	assert_eq(cards(evs).size(), 0)
	assert_false(e.silenced)


# ---------------- flip marks (Makura-gaeshi) ----------------
func test_a_flipped_slot_fires_inverted_once() -> void:
	var e := eng([FILL, "rain", FILL, FILL])
	assert_true(e.flip_slot(1))
	assert_true(e.is_flipped(1), "the mark shows on the slot before it fires")
	var evs := e.fire_loop()
	assert_eq(of(evs, "flipped"), [{"type": "flipped", "slot": 1, "card": "rain"}])
	assert_true(fired(evs, "rain")[0].inverted)
	assert_false(e.is_flipped(1), "spent")
	assert_false(fired(e.fire_loop(), "rain")[0].inverted, "only once")


func test_flip_is_never_placed_on_the_slot_about_to_fire() -> void:
	var e := eng(["rain", "lamp", FILL, FILL])
	assert_eq(e.next, 0)
	assert_false(e.flip_slot(0), "slot 0 fires next: no time to see the mark")
	e.fire_next()
	assert_false(e.flip_slot(1))
	assert_true(e.flip_slot(0), "slot 0 now has a whole Loop of warning")
	assert_false(e.flip_slot(0), "one mark per slot")


func test_shapers_cannot_be_flipped() -> void:
	var e := eng([FILL, "echo", "invert", FILL])
	assert_false(e.flip_slot(1))
	assert_false(e.flip_slot(2))
	assert_false(e.flip_slot(9))


func test_the_mark_stays_with_the_slot_so_moving_the_card_out_is_counterplay() -> void:
	var e := eng([FILL, "rain", FILL, FILL], ["lamp"])
	e.flip_slot(1)
	e.swap("loop", 1, "pocket", 0)
	assert_true(e.is_flipped(1))
	var evs := e.fire_loop()
	assert_true(fired(evs, "lamp")[0].inverted, "the card now in the slot is inverted")
	assert_eq(fired(evs, "rain").size(), 0)
	assert_eq(e.order(), [FILL, "lamp", FILL, FILL], "the Loop is never reordered")


func test_a_card_does_not_prime_into_a_flipped_slot() -> void:
	var e := eng([FILL, "rain", "frost", FILL])
	e.flip_slot(2)
	var evs := e.fire_loop()
	assert_eq(of(evs, "prime").size(), 0)
	assert_eq(of(evs, "dreamform").size(), 0)
	assert_false(fired(evs, "rain")[0].inverted)
	assert_true(fired(evs, "frost")[0].inverted)


func test_a_primed_pair_cannot_be_flipped_mid_pair() -> void:
	var e := eng([FILL, "rain", "frost", FILL])
	e.fire_next()
	assert_eq(of(e.fire_next(), "prime").size(), 1, "rain primes with frost")
	assert_false(e.flip_slot(2), "frost fires next, so it can't be flipped now")
	e = eng([FILL, FILL, "rain", "frost"])
	e.fire_next()
	e.flip_slot(3)
	var evs := e.fire_loop()
	assert_eq(of(evs, "prime").size(), 0, "rain sees the mark and fires alone")
	assert_true(fired(evs, "frost")[0].inverted)


func test_a_flip_never_moves_cards() -> void:
	var e := eng(["rain", "frost", "moth_swarm", "avalanche"])
	var before := e.order()
	e.fire_next()
	for i in 4:
		e.flip_slot(i)
	e.fire_loop()
	e.fire_loop()
	assert_eq(e.order(), before)


# ---------------- timing and reordering ----------------
func test_fires_one_slot_per_pulse_left_to_right() -> void:
	var e := eng(["rain", "lamp", "moth_swarm", FILL])
	var order: Array = []
	for k in 6 * 60:
		for ev in e.tick(1.0 / 60.0):
			if ev.type == "pulse":
				order.append(ev.slot)
	assert_between(order.size(), 9, 10)
	assert_eq(order.slice(0, 9), [0, 1, 2, 3, 0, 1, 2, 3, 0])


func test_reordering_does_not_reset_the_timer_or_refire_slots() -> void:
	var e := eng(["rain", "lamp", "moth_swarm", FILL])
	e.fire_next()
	e.fire_next()
	e.tick(0.3)
	var before := [e.next, e.timer]
	e.swap("loop", 0, "loop", 3)
	assert_eq([e.next, e.timer], before)
	assert_eq(cards(e.fire_next())[0].slot, 2)


func test_loop_slots_cannot_be_emptied() -> void:
	var e := eng(["rain", "lamp", "moth_swarm", FILL], ["frost"])
	assert_false(e.swap("loop", 0, "pocket", 2))
	assert_eq(e.slots.size(), 4)
	assert_true(e.swap("loop", 0, "pocket", 0))
	assert_eq(e.slots[0].id, "frost")
	assert_eq(e.pocket[0].id, "rain")


func test_a_full_pocket_replaces_its_top_card() -> void:
	var e := eng([FILL], ["rain", "frost", "lamp"])
	e.add_to_pocket("echo")
	assert_eq(e.order("pocket"), ["frost", "lamp", "echo"])


# ---------------- engine purity ----------------
func test_loop_scripts_have_no_scene_or_node_dependencies() -> void:
	var dir := DirAccess.open("res://loop")
	assert_not_null(dir)
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		n += 1
		var src := FileAccess.get_file_as_string("res://loop/" + f)
		assert_true(src.contains("extends RefCounted"), "%s extends RefCounted" % f)
		for bad in ["extends Node", "get_tree(", "get_node(", "preload(\"res://game", "PackedScene"]:
			assert_false(src.contains(bad), "%s must not use %s" % [f, bad])
	assert_gt(n, 1)
