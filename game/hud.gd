## Everything drawn over the world: slow-motion tint, joystick, HUD, Loop strip, Pocket, DASH,
## the dragged card and the controller cursor. Hints follow the input method in use.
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
var _boxes := {}


func _sb(fill: Color, radius: int, border := 0, border_col := Color.TRANSPARENT, top := -1, glow := Color.TRANSPARENT, draw_fill := true) -> StyleBoxFlat:
	var key := "%s|%d|%d|%s|%d|%s|%s" % [fill, radius, border, border_col, top, glow, draw_fill]
	if not _boxes.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = fill
		s.draw_center = draw_fill
		s.set_corner_radius_all(radius)
		s.set_border_width_all(border)
		if top >= 0:
			s.border_width_top = top
		s.border_color = border_col
		s.anti_aliasing = true
		if glow.a > 0.0:
			s.shadow_color = glow
			s.shadow_size = 9
		_boxes[key] = s
	return _boxes[key]


func _rrect(r: Rect2, fill: Color, radius: int, border := 0, border_col := Color.TRANSPARENT, top := -1, glow := Color.TRANSPARENT, draw_fill := true) -> void:
	_sb(fill, radius, border, border_col, top, glow, draw_fill).draw(get_canvas_item(), r)


## Text helper. pos is the anchor; ax / ay: 0 = left/top, 0.5 = center, 1 = right/bottom.
func _text(pos: Vector2, s: String, size: int, col: Color, ax := 0.0, ay := 0.0, weight := 700) -> float:
	var f := Palette.font(weight)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := f.get_ascent(size)
	var hgt := asc + f.get_descent(size)
	draw_string(f, Vector2(pos.x - w * ax, pos.y - hgt * ay + asc), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w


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

	# ---- over the world: joystick, flash, slow motion ----
	if router.joy.id >= 0:
		var o: Vector2 = router.joy.o
		var d: Vector2 = (router.joy.p - o).clamp(Vector2(-48, -48), Vector2(48, 48))
		draw_arc(o, 48.0, 0, TAU, 48, Color(1, 1, 1, 0.25), 2.0)
		draw_circle(o + d, 20.0, Color(1, 1, 1, 0.25))
	if w.flash > 0.0:
		draw_rect(Rect2(0, 0, W, H), Color("#fff6c2", w.flash))
	if w.slow:
		draw_rect(Rect2(0, 0, W, H), Color("#785aff", 0.16))
		_text(Vector2(W / 2.0, w.FL * 0.22), "LUCID", 24, Color("#d9ccff"), 0.5, 0.8)

	# ---- HUD ----
	for k in 5:
		_heart(Vector2(22 + k * 19, 17), 15.0, Color("#ff86b0"), k < P.hp)
	# Frame rate, for checking Safari performance on the phone.
	_text(Vector2(14, 30), "%d fps" % Engine.get_frames_per_second(), 11, Color(Palette.MUTE, 0.6), 0.0, 0.0, 500)
	_text(Vector2(W / 2.0, 16), "Wave %d" % maxi(1, w.wave), 15, Palette.INK, 0.5, 0.5)
	_text(Vector2(W - 14, 16), "Dreamforms %d/%d" % [w.forms.size(), w.form_count()], 15, Palette.INK, 1.0, 0.5)
	var lw := minf(420.0, (W - 28.0) * 0.6)
	var lx := (W - lw) / 2.0
	_rrect(Rect2(lx, 28, lw, 8), Palette.CARD, 4)
	if w.luc > 0.5:
		_rrect(Rect2(lx, 28, maxf(8.0, lw * w.luc / 100.0), 8), Palette.LUC, 4)
	var status := ""
	if L.silenced:
		status = "Shushed: your next card will be silenced"
	elif L.primed != null:
		status = w.db.card(L.primed.card).name + " is primed…"
	elif L.pending_echo:
		status = "Echo ready: next card repeats"
	elif L.pending_invert:
		status = "Invert ready: next card reverses"
	elif w.origin != null:
		status = "Reflection ready: next Cast fires from it"
	if status != "":
		_text(Vector2(W / 2.0, 46), status, 13, Palette.SHUSH, 0.5, 0.0)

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
		_card(layout.loop_slots[i], w.db.card(L.slots[i].id), st)

	# ---- Pocket ----
	var pk := layout.pocket
	_text(Vector2(pk.get_center().x, pk.position.y), "POCKET", 13, Palette.MUTE, 0.5, 0.0)
	for i in layout.pocket_slots.size():
		var card = w.db.card(L.pocket[i].id) if i < L.pocket.size() else null
		_card(layout.pocket_slots[i], card, {"src": _is_src("pocket", i), "held": _is_held("pocket", i), "key": POCKET_KEYS[i] if dev == "kbm" else ""})

	# ---- controller cursor ----
	if ctl.cursor_on:
		var cr := layout.slot_rect(ctl.cursor.zone, ctl.cursor.i).grow(5)
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 120.0)
		_rrect(cr, Color.TRANSPARENT, 13, 3, Color(1, 1, 1, pulse), -1, Color.TRANSPARENT, false)

	# ---- DASH ----
	var da := 0.45 if P.dcd > 0.0 else 1.0
	draw_circle(layout.dash_c, UiLayout.DASH_R, Color(1, 1, 1, 0.1 * da))
	draw_arc(layout.dash_c, 36.5, 0, TAU, 48, Color(1, 1, 1, 0.2 * da), 3.0)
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
		_card(Rect2(gp, Vector2(gw, gh)), w.db.card(id), {"ghost": true})


func _is_src(zone: String, i: int) -> bool:
	return router.drag != null and router.drag.zone == zone and router.drag.i == i


func _is_held(zone: String, i: int) -> bool:
	var h = router.control.held
	return router.drag == null and h != null and h.zone == zone and h.i == i


## One card tile: Loop strip, Pocket and the drag ghost all use it.
func _card(r: Rect2, card, st: Dictionary) -> void:
	if card == null:
		_dashed_rect(r, Palette.LINE)
		var k: String = st.get("key", "")
		if k != "":
			_text(r.get_center(), k, 11, Color(Palette.MUTE, 0.6), 0.5, 0.5)
		return
	var al := 0.3 if st.get("src", false) else 1.0
	var kc: Color = Palette.KIND[card.kind]
	if st.get("on", false):
		r.position.y -= 4
	if st.get("held", false):
		r.position.y -= 6
	if st.get("ghost", false):
		_rrect(Rect2(r.position + Vector2(2, 8), r.size), Color(0, 0, 0, 0.35), 10)
	var outer := r.grow(2)
	if st.get("prime", false):
		_rrect(outer, Color.TRANSPARENT, 12, 2, Color(Palette.SHAPER, al), -1, Color(Palette.SHAPER, 0.55 * al), false)
	elif st.get("held", false):
		_rrect(outer, Color.TRANSPARENT, 12, 2, Palette.LUC, -1, Color(Palette.LUC, 0.6), false)
	elif st.get("on", false):
		_rrect(outer, Color.TRANSPARENT, 12, 2, Color(1, 1, 1, al), -1, Color(kc, 0.5 * al), false)
	# body with the kind color as the top band and outline
	_rrect(r, Color(Palette.CARD, al), 10, 2, Color(kc, al), 7)
	var size := 14 if st.get("ghost", false) else 13
	var f := Palette.font(700)
	var max_w := maxf(10.0, r.size.x - 12.0)
	var text_size := f.get_multiline_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, max_w, size)
	var base := r.end.y - 5.0 - text_size.y + f.get_ascent(size)
	draw_multiline_string(f, Vector2(r.position.x + 6, base), card.name, HORIZONTAL_ALIGNMENT_LEFT, max_w, size, -1, Color(Palette.INK, al))
	var key: String = st.get("key", "")
	if key != "":
		_text(Vector2(r.end.x - 6, r.position.y + 9), key, 11, Color(Palette.MUTE, al), 1.0, 0.0)


func _dashed_rect(r: Rect2, col: Color) -> void:
	var dash := 6.0
	var R := 10.0
	var x := r.position.x + R
	while x < r.end.x - R:
		var x2 := minf(x + dash, r.end.x - R)
		draw_line(Vector2(x, r.position.y + 1), Vector2(x2, r.position.y + 1), col, 2.0)
		draw_line(Vector2(x, r.end.y - 1), Vector2(x2, r.end.y - 1), col, 2.0)
		x += dash * 2.0
	var y := r.position.y + R
	while y < r.end.y - R:
		var y2 := minf(y + dash, r.end.y - R)
		draw_line(Vector2(r.position.x + 1, y), Vector2(r.position.x + 1, y2), col, 2.0)
		draw_line(Vector2(r.end.x - 1, y), Vector2(r.end.x - 1, y2), col, 2.0)
		y += dash * 2.0
