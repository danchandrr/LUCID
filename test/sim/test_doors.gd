## Doors after a cleared room (GAME_PLAN, "A run"; Daniel, Dec 2): walk-in doors on the north
## wall, each showing its reward. Phase 2 kinds: Card (pick 1 of 3 into the Pocket), Slot (rare:
## one more Loop slot, filled from your own Pocket, no new card) and Rest (heal). Only kinds that
## would do something are offered.
extends GutTest

const DT := 1.0 / 60.0


func cleared(seed_in := 1) -> World:
	var w := World.new(seed_in)
	w.start()
	w.enemies = []; w.spawn_q = []
	w.room_cleared()
	return w


func step(w: World, seconds: float, mv := Vector2.ZERO) -> void:
	for i in roundi(seconds / DT):
		w.update(DT, mv)


func kinds(w: World) -> Array:
	return w.exits.map(func(ex): return ex.kind)


func test_a_cleared_room_opens_doors_instead_of_a_menu() -> void:
	var w := cleared()
	assert_eq(w.phase, "play")
	assert_eq(w.reward, null)
	assert_between(w.exits.size(), 1, 2)
	for ex in w.exits:
		assert_true(World.EXIT_LABELS.has(ex.kind))
		assert_eq(ex.label, World.EXIT_LABELS[ex.kind], "every door is labeled")


func test_two_doors_are_different_kinds_at_the_arena_spots() -> void:
	for s in 20:
		var w := World.new(s)
		w.start()
		w.P.hp = 3 # a lost heart makes Rest useful, so all three kinds are possible
		w.room_cleared()
		assert_eq(w.exits.size(), 2)
		assert_ne(w.exits[0].kind, w.exits[1].kind)
		assert_eq([Vector2(w.exits[0].x, w.exits[0].y), Vector2(w.exits[1].x, w.exits[1].y)], w.arena.exits)


func test_rest_is_not_offered_at_full_health() -> void:
	for s in 20:
		var w := cleared(s)
		assert_false(kinds(w).has("rest"))


func test_slot_is_not_offered_when_the_loop_is_full() -> void:
	for s in 20:
		var w := World.new(s)
		w.start()
		while w.loop.slots.size() < World.TUNING.max_slots:
			w.loop.add_slot("lamp")
		w.P.hp = 2
		w.room_cleared()
		assert_false(kinds(w).has("slot"))


func test_only_a_card_door_when_nothing_else_helps() -> void:
	var w := World.new(3)
	w.start()
	while w.loop.slots.size() < World.TUNING.max_slots:
		w.loop.add_slot("lamp")
	w.room_cleared()
	assert_eq(kinds(w), ["card"])
	assert_eq(w.exits[0].x, (w.arena.exits[0].x + w.arena.exits[1].x) / 2.0, "a single door sits between the authored thresholds")


func test_every_door_can_be_walked_into_straight_from_the_south() -> void:
	for spot: Vector2 in cleared().arena.exits:
		var w := cleared()
		w.exits = [{"kind": "card", "x": spot.x, "y": spot.y, "label": "Card"}]
		w.P.x = spot.x
		w.P.y = spot.y + w.arena.tile * 2
		assert_false(w.arena.blocks(w.P.pos(), w.P.r), "clear southern approach")
		step(w, w.FL / World.TUNING.move_speed + DT, Vector2.UP)
		assert_eq(w.phase, "reward", "no prop blocks the lane to the door at %s" % spot)


func test_same_seed_offers_the_same_doors() -> void:
	var a := cleared(42)
	var b := cleared(42)
	assert_eq(a.exits, b.exits)


func test_walking_into_a_door_takes_it() -> void:
	var w := cleared()
	var ex: Dictionary = w.exits[0]
	w.P.x = ex.x
	w.P.y = ex.y + 80.0
	step(w, 0.2, Vector2.UP)
	assert_false(w.exits.is_empty(), "not there yet")
	step(w, 0.6, Vector2.UP)
	assert_true(w.exits.is_empty(), "the doors close behind you")
	if ex.kind == "rest":
		assert_eq(w.room, 2)
	else:
		assert_eq(w.phase, "reward")


func test_standing_away_from_the_doors_keeps_them_open_and_the_room_cleared() -> void:
	var w := cleared()
	var open := w.exits.duplicate(true)
	step(w, 3.0)
	assert_eq(w.exits, open)
	assert_eq(w.room, 1, "no second clear and no new room")
	assert_true(w.enemies.is_empty())


func test_the_loop_rests_while_the_doors_are_open() -> void:
	var w := cleared()
	var t := w.loop.timer
	var nxt := w.loop.next
	step(w, 2.0)
	assert_eq(w.loop.timer, t)
	assert_eq(w.loop.next, nxt)


func test_card_door_sends_the_pick_to_the_pocket() -> void:
	var w := cleared()
	w.take_exit({"kind": "card"})
	assert_eq(w.phase, "reward")
	assert_false(w.reward.slot)
	var slots := w.loop.slots.size()
	var id: String = w.reward.options[1]
	w.pick_reward(id)
	assert_eq(w.loop.pocket.back().id, id)
	assert_eq(w.loop.slots.size(), slots)
	assert_eq(w.room, 2)


func test_slot_door_moves_a_pocket_card_into_a_new_slot_and_gives_no_card() -> void:
	var w := cleared()
	var pocket: Array = w.loop.order("pocket")
	w.take_exit({"kind": "slot"})
	assert_true(w.reward.slot)
	for id in w.reward.options:
		assert_true(pocket.has(id), "only your own Pocket cards are offered")
	var slots := w.loop.slots.size()
	var id: String = w.reward.options[1]
	w.pick_reward(id)
	assert_eq(w.loop.slots.size(), slots + 1)
	assert_eq(w.loop.slots.back().id, id)
	assert_eq(w.loop.pocket.size(), pocket.size() - 1, "the card left the Pocket: nothing new was added")
	assert_eq(w.room, 2)


func test_slot_is_not_offered_with_an_empty_pocket() -> void:
	for s in 20:
		var w := World.new(s)
		w.start()
		w.loop.pocket.clear()
		w.P.hp = 2
		w.room_cleared()
		assert_false(kinds(w).has("slot"))


func test_rest_door_heals_up_to_full_and_enters_the_next_room() -> void:
	var w := cleared()
	w.P.hp = 2
	w.take_exit({"kind": "rest"})
	assert_eq(w.P.hp, 2 + World.REST_HEAL)
	assert_eq(w.phase, "play")
	assert_eq(w.room, 2)
	var v := cleared()
	v.P.hp = World.TUNING.hearts - 1
	v.take_exit({"kind": "rest"})
	assert_eq(v.P.hp, World.TUNING.hearts, "healing never goes past full")


func test_the_last_room_opens_no_doors() -> void:
	var w := World.new(1)
	w.start()
	w.room = w.rooms.size()
	w.room_cleared()
	assert_eq(w.phase, "cleared")
	assert_true(w.exits.is_empty())
