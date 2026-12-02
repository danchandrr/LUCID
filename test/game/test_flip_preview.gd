## Makura-gaeshi's slot flip must be previewed on the slot before it fires (CLAUDE.md;
## bestiary guardrail: telegraph every slot disruption before it happens).
## Drives the real sim and reads what the HUD would draw for each Loop slot.
extends GutTest

const DT := 1.0 / 60.0


func step(w: World, seconds: float) -> void:
	for i in roundi(seconds / DT):
		w.update(DT, Vector2.ZERO)


func test_the_hud_previews_then_marks_the_flipped_slot_until_it_fires() -> void:
	var w := World.new(2)
	w.resize(800, 400)
	w.reset()
	w.phase = "play"
	w.wave = 1
	w.loop.slots = ["rain", "lamp", "moth_swarm", "catchup"].map(func(id): return w.loop.make(id))
	w.loop.tuning.pulse = 1000.0
	w.baku.hungry = false # small Baku has eaten this room, so the pillow's flip lands
	var hud := Hud.new()
	hud.world = w
	autofree(hud)
	var e := w.spawn("makura_gaeshi", w.P.pos() + Vector2(200, 0))
	e.cd = 0.0
	step(w, DT)
	var s := e.slot
	var fx: Dictionary = hud._slot_fx()
	assert_true(fx.get(s, {}).has("flip_pending"), "targeted slot pulses during the tell")
	assert_false(fx.get(s, {}).get("flip", false), "not marked yet")
	for i in 4:
		if i != s:
			assert_false(fx.get(i, {}).has("flip_pending"), "only the target is previewed")
	step(w, World.FOE.makura_tell + 0.05)
	assert_true(hud._slot_fx().get(s, {}).has("flip_pending"), "still previewed while the pillow flies")
	step(w, 1.4)
	fx = hud._slot_fx()
	assert_true(fx.get(s, {}).get("flip", false), "marked: flip symbol and inverted icon")
	# The mark holds through every pulse until its own slot fires.
	while w.loop.next != s:
		for ev in w.loop.fire_next():
			w.handle(ev)
		assert_true(hud._slot_fx().get(s, {}).get("flip", false), "still shown before slot %d fires" % (s + 1))
	var evs := w.loop.fire_next()
	for ev in evs:
		w.handle(ev)
	assert_true(evs.any(func(ev): return ev.type == "flipped" and ev.slot == s))
	assert_false(hud._slot_fx().get(s, {}).get("flip", false), "spent")


func test_card_tile_draws_the_pending_and_marked_flip() -> void:
	var probe := TileProbe.new()
	add_child_autofree(probe)
	await wait_process_frames(2)
	assert_eq(probe.drawn, 3)


class TileProbe extends Node2D:
	var drawn := 0

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		var card := CardDb.get_default().card("rain")
		for st in [{}, {"flip_pending": 0.5}, {"flip": true}]:
			CardTile.draw(self, Rect2(10, 10, 96, 52), card, st)
			drawn += 1
