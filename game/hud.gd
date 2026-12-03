## Everything drawn over the world: slow-motion tint, joystick, HUD, Loop strip, Pocket, DASH,
## the camera-view pill, the dragged card and the controller cursor. Hints follow the input method.
class_name Hud
extends Node2D

const TIPS := {
	"touch": "Hold & drag a card to slow time",
	"kbm": "Drag a card, or press its key then another to swap · hold Q to slow time",
	"pad": "Hold LT to slow time · D-pad and A to swap",
}
const POCKET_KEYS := ["Z", "X", "C"]

var world: World
var layout: UiLayout
var router: InputRouter
var view: ViewProjection


func _text(pos: Vector2, s: String, size: int, col: Color, ax := 0.0, ay := 0.0, weight := 700) -> float:
	return CardTile.text(self, pos, s, size, col, ax, ay, weight)


func _rrect(r: Rect2, fill: Color, radius: int, border := 0, border_col := Color.TRANSPARENT, top := -1, glow := Color.TRANSPARENT, draw_fill := true) -> void:
	CardTile.rrect(self, r, fill, radius, border, border_col, top, glow, draw_fill)


func _fit(s: String, size: int, max_w: float, weight := 500) -> String:
	var f := Palette.font(weight)
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_w:
		return s
	var t := s
	while t.length() > 1 and f.get_string_size(t.strip_edges() + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
		t = t.left(t.length() - 1)
	return t.strip_edges() + "…"


func _heart(c: Vector2, s: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		# classic heart curve, scaled to roughly s wide
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(c + Vector2(x, y) * (s / 34.0))
	if filled:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.5, true)


func _draw() -> void:
	if world == null:
		return
	var w := world
	var L := w.loop
	var P := w.P
	var W := layout.W
	var H := layout.H
	var dev := router.device
	var now := Time.get_ticks_msec() / 1000.0

	# ---- over the world: joystick, flash, slow motion ----
	if router.joy.id != null:
		var o: Vector2 = router.joy.o
		var d: Vector2 = (router.joy.p - o).clamp(Vector2(-48, -48), Vector2(48, 48))
		draw_arc(o, 48.0, 0, TAU, 48, Color(Palette.INK, 0.25), 2.0)
		draw_circle(o + d, 20.0, Color(Palette.INK, 0.25))
	if w.flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), ArtPalette.c("fx_light", w.flash * 0.8))
	if w.slow:
		draw_rect(Rect2(0, 0, W, H), ArtPalette.c("lucid", 0.10))
		_text(Vector2(W / 2.0, (H - World.TUNING.floor_bar) * 0.22), "LUCID", 24, ArtPalette.c("lucid_text"), 0.5, 0.8)

	if w.phase == "sanctuary":
		_rrect(layout.menu_btn, Palette.BAR, 12, 1, Palette.LINE)
		_text(layout.menu_btn.get_center(), "Menu", 13, Palette.INK, 0.5, 0.5)
		_text(Vector2(W / 2, H - 48), "Javanese Sanctuary", 21, Palette.INK, 0.5, 0.5)
		_text(Vector2(W / 2, H - 22), "Walk to a diamond to interact", 14, Palette.MUTE, 0.5, 0.5)
		return

	# ---- HUD ----
	if w.phase == "play":
		_rrect(layout.menu_btn, Palette.BAR, 12, 1, Palette.LINE)
		_text(layout.menu_btn.get_center(), "Menu", 13, Palette.INK, 0.5, 0.5)
	for k in 5:
		_heart(Vector2(22 + k * 19, 17), 15.0, ArtPalette.c("ui_health"), k < P.hp)
	# Frame rate, for checking Safari performance on the phone.
	_text(Vector2(14, 30), "%d fps" % Engine.get_frames_per_second(), 11, Color(Palette.MUTE, 0.6), 0.0, 0.0, 500)
	var room_label := "Wave %d" % maxi(1, w.wave)
	if w.practice_enemy != "":
		room_label = "Dodge practice · " + World.DODGE_ENEMIES[w.practice_enemy]
	elif not w.rooms.is_empty():
		room_label = "Phobetor" if w.is_boss_room() else "Room %d / %d" % [w.room, w.rooms.size()]
	_text(Vector2(W / 2.0, 16), room_label, 15, Palette.INK, 0.5, 0.5)
	_text(Vector2(14, 44), RunLog.fmt_time(w.run_time), 11, Color(Palette.MUTE, 0.6), 0.0, 0.0, 500)
	_text(Vector2(W - 14, 16), "Dreamforms %d/%d" % [w.forms.size(), w.form_count()], 15, Palette.INK, 1.0, 0.5)
	var lw := minf(420.0, (W - 28.0) * 0.6)
	var lx := (W - lw) / 2.0
	_rrect(Rect2(lx, 28, lw, 8), Palette.CARD, 4)
	if w.luc > 0.5:
		_rrect(Rect2(lx, 28, maxf(8.0, lw * w.luc / 100.0), 8), Palette.LUC, 4)
	var status: String = {
		"mare": "Watch the reins", "alp": "Sidestep the raised hand",
		"oneiroi": "Wings fold around your Lamp Cast", "old_hag": "Leave the stitching circle",
		"makura_gaeshi": "Dodge the pillow to protect the marked slot",
	}.get(w.practice_enemy, "")
	if L.silenced:
		status = "Shushed: your next card will be silenced"
	elif not L.flips.is_empty():
		var ns := PackedStringArray()
		for i in L.flips:
			ns.append(str(i + 1))
		status = "Flipped: slot %s fires inverted once" % ", ".join(ns)
	elif L.primed != null:
		status = w.db.card(L.primed.card).name + " is primed…"
	elif L.pending_echo:
		status = "Echo ready: next card repeats"
	elif L.pending_invert:
		status = "Invert ready: next card reverses"
	elif w.origin != null:
		status = "Reflection ready: next Cast fires from it"
	var sy := 46.0
	var boss := w.boss()
	if boss != null:
		# the boss bar: a notch at half health, where he quickens and starts chaining attacks
		var by := 52.0
		_text(Vector2(W / 2.0, 40), "PHOBETOR" + (" · quickened" if boss.phase2 else ""), 11, Palette.INK, 0.5, 0.0)
		_rrect(Rect2(lx, by, lw, 7), Palette.CARD, 3)
		var f := clampf(boss.hp / boss.max_hp, 0.0, 1.0)
		if f > 0.0:
			_rrect(Rect2(lx, by, maxf(6.0, lw * f), 7), Color(Palette.INK, 0.85), 3)
		var nx := lx + lw * Phobetor.PHASE2.at
		draw_line(Vector2(nx, by - 2), Vector2(nx, by + 9), Palette.BG, 2.0)
		sy = 64.0
	if status != "":
		_text(Vector2(W / 2.0, sy), status, 13, Palette.SHUSH, 0.5, 0.0)

	# ---- camera-view pill ----
	if view != null:
		var vb := layout.view_btn
		_rrect(vb, Color(Palette.BAR, 0.85), 13, 2, Palette.LINE)
		var hint := Bindings.label("toggle_view", dev) if dev != "touch" else ""
		var label := "View: " + view.label() + ((" · " + hint) if hint != "" else "")
		_text(vb.get_center(), _fit(label, 12, vb.size.x - 14, 700), 12, Palette.INK, 0.5, 0.5)

	# ---- Loop strip ----
	var b := layout.bar
	_rrect(b, Color(Palette.BAR, 0.85), 14, 2, Palette.LINE)
	_text(b.position + Vector2(12, 7), "LOOP", 13, Palette.MUTE)
	var tip := TIPS.get(dev, TIPS.touch) as String
	var focus := router.focus_card()
	if focus != "":
		var ct: Dictionary = CardText.TEXT[focus]
		tip = "%s · Inverted: %s" % [ct.d, ct.di]
	_text(Vector2(b.end.x - 12, b.position.y + 7), _fit(tip, 13, b.size.x - 24 - 50), 13, Palette.MUTE, 1.0, 0.0, 500)
	var ctl := router.control
	var fx := _slot_fx()
	for i in layout.loop_slots.size():
		if i >= L.slots.size():
			continue
		var st := {
			"on": i == L.active and w.phase == "play",
			"prime": L.primed != null and L.primed.slot == i,
			"src": _is_src("loop", i),
			"held": _is_held("loop", i),
			"key": str(i + 1) if dev == "kbm" else "",
		}
		st.merge(fx.get(i, {}))
		CardTile.draw(self, layout.loop_slots[i], w.db.card(L.slots[i].id), st)
	if L.primed != null and L.primed.slot + 1 < layout.loop_slots.size() and L.primed.slot + 1 < L.slots.size():
		CardTile.prime_link(self, layout.loop_slots[L.primed.slot], layout.loop_slots[L.primed.slot + 1], now)

	# ---- Pocket ----
	var pk := layout.pocket
	_text(Vector2(pk.get_center().x, pk.position.y), "POCKET", 13, Palette.MUTE, 0.5, 0.0)
	for i in layout.pocket_slots.size():
		var key: String = POCKET_KEYS[i] if dev == "kbm" else ""
		if i < L.pocket.size():
			CardTile.draw(self, layout.pocket_slots[i], w.db.card(L.pocket[i].id), {"src": _is_src("pocket", i), "held": _is_held("pocket", i), "key": key})
		else:
			CardTile.empty(self, layout.pocket_slots[i], key)

	# ---- controller cursor ----
	if ctl.cursor_on:
		var cr := layout.slot_rect(ctl.cursor.zone, ctl.cursor.i).grow(5)
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
		_rrect(cr, Color.TRANSPARENT, 13, 3, Color(Palette.INK, pulse), -1, Color.TRANSPARENT, false)

	# ---- DASH ----
	var da := 0.45 if P.dcd > 0.0 else 1.0
	draw_circle(layout.dash_c, UiLayout.DASH_R, Color(Palette.INK, 0.1 * da))
	draw_arc(layout.dash_c, 36.5, 0, TAU, 48, Color(Palette.INK, 0.2 * da), 3.0)
	var dash_hint := Bindings.label("dash", dev) if dev != "touch" else ""
	_text(layout.dash_c - Vector2(0, 5 if dash_hint != "" else 0), "DASH", 15, Color(Palette.INK, da), 0.5, 0.5)
	if dash_hint != "":
		_text(layout.dash_c + Vector2(0, 12), dash_hint, 11, Color(Palette.MUTE, da), 0.5, 0.5)

	# ---- dragged card ----
	if router.drag != null and ctl.has_card(router.drag.zone, router.drag.i):
		var gw := 76.0 * 1.08
		var gh := 52.0 * 1.08
		var gp: Vector2 = router.drag.p - Vector2(gw / 2.0, gh * 0.6)
		var id: String = L.list(router.drag.zone)[router.drag.i].id
		CardTile.draw(self, Rect2(gp, Vector2(gw, gh)), w.db.card(id), {"ghost": true})


## Per-slot feedback from the world's ui_events: firing pulse, inverted firing, dud collapse.
func _slot_fx() -> Dictionary:
	var out := {}
	for ev in world.ui_events:
		var s: Dictionary = out.get(ev.slot, {})
		match ev.type:
			"pulse":
				s.pulse = ev.t / 0.3
			"fire":
				if ev.inverted:
					s.inverted = true
			"dud":
				s.dud = 1.0 - ev.t / 0.9
		out[ev.slot] = s
	# Slot flips (Makura-gaeshi): previewed while the pillow is aimed and flying, then marked
	# with the flip symbol and the inverted icon until the slot fires.
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	for i in world.flip_targets():
		var s: Dictionary = out.get(i, {})
		s.flip_pending = pulse
		out[i] = s
	for i in world.loop.flips:
		var s: Dictionary = out.get(i, {})
		s.flip = true
		out[i] = s
	return out


func _is_src(zone: String, i: int) -> bool:
	return router.drag != null and router.drag.zone == zone and router.drag.i == i


func _is_held(zone: String, i: int) -> bool:
	var h = router.control.held
	return router.drag == null and h != null and h.zone == zone and h.i == i
