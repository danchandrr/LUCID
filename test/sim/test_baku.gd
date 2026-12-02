## Small Baku, the companion (decisions log, "Ally: Baku, in two forms"): travels with the
## Sleeper and, once per room, eats one dream hazard that would have hit or one negative slot
## modifier (a Makura-gaeshi flip mark), whichever comes first.
extends GutTest

const DT := 1.0 / 60.0


func arena(seed_in := 1) -> World:
	var w := World.new(seed_in)
	w.resize(800, 400)
	w.reset()
	w.phase = "play"
	w.spawn_q = [{"t": 1e9, "type": "mare"}] # still being fought: an empty room would open its doors
	return w


func step(w: World, seconds: float, mv := Vector2.ZERO) -> void:
	for i in roundi(seconds / DT):
		w.update(DT, mv)


func test_baku_starts_hungry_at_the_sleepers_heel() -> void:
	var w := arena()
	assert_true(w.baku.hungry)
	assert_lt(w.baku.pos().distance_to(w.P.pos()), 40.0)


func test_baku_follows_the_sleeper() -> void:
	var w := arena()
	step(w, 1.5, Vector2.RIGHT)
	assert_lt(w.baku.pos().distance_to(w.baku.heel(w.P)), 10.0, "keeps up with a walk")
	assert_lt(w.baku.x, w.P.x, "trails behind")


func test_baku_never_blocks_or_takes_hits() -> void:
	var w := arena()
	w.spawn("mare", w.baku.pos())
	step(w, 0.1)
	assert_true(w.baku.hungry, "contact with an enemy doesn't spend Baku's bite")


func test_baku_eats_the_first_hazard_that_would_hit() -> void:
	var w := arena()
	var h := DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts, "no heart lost")
	assert_false(w.baku.hungry)
	assert_false(w.perils.has(h))
	assert_true(w.pops.any(func(p): return p.text == "Baku ate the Falling Memory"))


func test_after_eating_once_the_next_hazard_lands() -> void:
	var w := arena()
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.8)
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts - 1)


func test_a_dodged_hazard_doesnt_spend_bakus_bite() -> void:
	var w := arena()
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.2, Vector2.RIGHT)
	assert_true(w.baku.hungry)
	DreamHazards.spawn(w, "unstable_floor")
	step(w, DreamHazards.HAZ.unstable_floor.tell - 0.05)
	w.dash()
	step(w, 0.4)
	assert_true(w.baku.hungry, "dashing through isn't a hit either")


func test_baku_eats_a_pillow_flip_mark() -> void:
	var w := arena()
	var slot := 2
	assert_true(w.loop.can_flip(slot))
	w._pillow_hits({"slot": slot})
	assert_false(w.loop.is_flipped(slot), "the mark is eaten off the slot")
	assert_false(w.baku.hungry)
	var other := 3
	w._pillow_hits({"slot": other})
	assert_true(w.loop.is_flipped(other), "the second pillow this room flips")


func test_a_flip_eaten_first_means_the_next_hazard_lands() -> void:
	var w := arena()
	w._pillow_hits({"slot": 2})
	DreamHazards.spawn(w, "falling_memory")
	step(w, DreamHazards.HAZ.falling_memory.tell + 0.1)
	assert_eq(w.P.hp, World.TUNING.hearts - 1, "one bite per room, whichever comes first")


func test_every_room_feeds_baku_again() -> void:
	var w := World.new(3)
	w.start()
	w.baku.hungry = false
	w.enemies = []; w.spawn_q = []
	w.room_cleared()
	w.take_exit({"kind": "rest"})
	assert_eq(w.room, 2)
	assert_true(w.baku.hungry)
	assert_lt(w.baku.pos().distance_to(w.P.pos()), 40.0, "arrives with the Sleeper")
