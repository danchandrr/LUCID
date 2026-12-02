## One card tile, shared by the HUD (Loop strip, Pocket, drag ghost) and the visual-bible page.
## Loop grammar (visual bible): the firing slot pulses; a valid primed pair is linked;
## a dud collapses quietly and ticks back; a flipped slot shows its inverted preview before it fires.
##
## st keys (all optional): on, pulse (0..1), prime, held, src, ghost, key, inverted,
##   dud (0..1 progress), flip (bool: this slot's next firing is inverted),
##   flip_pending (0..1 pulse: a Makura-gaeshi is aiming its pillow at this slot)
class_name CardTile
extends RefCounted

static var _boxes := {}


static func sb(fill: Color, radius: int, border := 0, border_col := Color.TRANSPARENT, top := -1, glow := Color.TRANSPARENT, draw_fill := true) -> StyleBoxFlat:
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


static func rrect(ci: CanvasItem, r: Rect2, fill: Color, radius: int, border := 0, border_col := Color.TRANSPARENT, top := -1, glow := Color.TRANSPARENT, draw_fill := true) -> void:
	sb(fill, radius, border, border_col, top, glow, draw_fill).draw(ci.get_canvas_item(), r)


## Text helper. pos is the anchor; ax / ay: 0 = left/top, 0.5 = center, 1 = right/bottom.
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, ax := 0.0, ay := 0.0, weight := 700) -> float:
	var f := Palette.font(weight)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var asc := f.get_ascent(size)
	var hgt := asc + f.get_descent(size)
	ci.draw_string(f, Vector2(pos.x - w * ax, pos.y - hgt * ay + asc), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w


static func dashed_rect(ci: CanvasItem, r: Rect2, col: Color) -> void:
	var dash := 6.0
	var R := 10.0
	var x := r.position.x + R
	while x < r.end.x - R:
		var x2 := minf(x + dash, r.end.x - R)
		ci.draw_line(Vector2(x, r.position.y + 1), Vector2(x2, r.position.y + 1), col, 2.0)
		ci.draw_line(Vector2(x, r.end.y - 1), Vector2(x2, r.end.y - 1), col, 2.0)
		x += dash * 2.0
	var y := r.position.y + R
	while y < r.end.y - R:
		var y2 := minf(y + dash, r.end.y - R)
		ci.draw_line(Vector2(r.position.x + 1, y), Vector2(r.position.x + 1, y2), col, 2.0)
		ci.draw_line(Vector2(r.end.x - 1, y), Vector2(r.end.x - 1, y2), col, 2.0)
		y += dash * 2.0


static func empty(ci: CanvasItem, r: Rect2, key := "") -> void:
	dashed_rect(ci, r, Palette.LINE)
	if key != "":
		text(ci, r.get_center(), key, 11, Color(Palette.MUTE, 0.6), 0.5, 0.5)


static func draw(ci: CanvasItem, r: Rect2, card: Dictionary, st: Dictionary) -> void:
	var al := 0.3 if st.get("src", false) else 1.0
	var kc: Color = Palette.KIND[card.kind]
	var dud: float = st.get("dud", 0.0)
	if st.get("on", false):
		r.position.y -= 4
	if st.get("held", false):
		r.position.y -= 6
	if dud > 0.0:
		# quiet collapse: the tile sinks and narrows, then settles back
		var k := sin(clampf(dud, 0.0, 1.0) * PI)
		r = r.grow_individual(-r.size.x * 0.12 * k, -r.size.y * 0.2 * k, -r.size.x * 0.12 * k, 0.0)
		al *= 1.0 - 0.45 * k
	if st.get("ghost", false):
		rrect(ci, Rect2(r.position + Vector2(2, 8), r.size), ArtPalette.c("shadow", 0.5), 10)
	var outer := r.grow(2)
	if st.get("prime", false):
		rrect(ci, outer, Color.TRANSPARENT, 12, 2, ArtPalette.c("loop_prime", al), -1, ArtPalette.c("loop_prime", 0.55 * al), false)
	elif st.get("held", false):
		rrect(ci, outer, Color.TRANSPARENT, 12, 2, Palette.LUC, -1, Color(Palette.LUC, 0.6), false)
	elif st.get("on", false):
		rrect(ci, outer, Color.TRANSPARENT, 12, 2, ArtPalette.c("loop_active", al), -1, Color(kc, 0.5 * al), false)
	if st.get("flip", false):
		rrect(ci, r.grow(4), Color.TRANSPARENT, 13, 2, ArtPalette.c("loop_flip", al), -1, Color.TRANSPARENT, false)
	elif st.has("flip_pending"):
		# targeted, not yet marked: a pulsing dashed frame
		var k: float = st.flip_pending
		dashed_rect(ci, r.grow(5), ArtPalette.c("loop_flip", (0.45 + 0.55 * k) * al))
	# body with the kind color as the top band and outline
	rrect(ci, r, Color(Palette.CARD, al), 10, 2, Color(kc, al), 7)
	var pulse: float = st.get("pulse", 0.0)
	if pulse > 0.0:
		# firing pulse: a ring that leaves the tile
		rrect(ci, r.grow(2.0 + (1.0 - pulse) * 8.0), Color.TRANSPARENT, 12, 2, ArtPalette.c("loop_active", pulse * 0.8 * al), -1, Color.TRANSPARENT, false)
	var inverted: bool = st.get("inverted", false) or st.get("flip", false)
	var isz := clampf(r.size.y * 0.42, 16.0, 26.0)
	var ic := Vector2(r.end.x - isz / 2.0 - 5.0, r.position.y + 9.0 + isz / 2.0 + 3.0)
	CardIcons.draw(ci, card.id, inverted, ic, isz, Color(kc.lightened(0.25), al), 1.5)
	if st.get("flip", false):
		Glyphs.draw(ci, "slot_flipped", r.position + Vector2(10, 17), 11.0, ArtPalette.c("loop_flip", al), ArtPalette.c("shadow", al))
	elif st.has("flip_pending"):
		Glyphs.draw(ci, "slot_flipped", r.position + Vector2(10, 17), 11.0, ArtPalette.c("loop_flip", (0.35 + 0.65 * float(st.flip_pending)) * al), ArtPalette.c("shadow", al))
	var size := 14 if st.get("ghost", false) else 13
	var f := Palette.font(700)
	var max_w := maxf(10.0, r.size.x - 12.0 - isz - 2.0)
	var text_size := f.get_multiline_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, max_w, size)
	var base := r.end.y - 5.0 - text_size.y + f.get_ascent(size)
	ci.draw_multiline_string(f, Vector2(r.position.x + 6, base), card.name, HORIZONTAL_ALIGNMENT_LEFT, max_w, size, -1, Color(Palette.INK, al))
	var key: String = st.get("key", "")
	if key != "":
		text(ci, Vector2(r.end.x - 6, r.position.y + 9), key, 11, Color(Palette.MUTE, al), 1.0, 0.0)
	if dud > 0.4:
		# the return tick: a small hook back toward the Loop line
		var k2 := clampf((dud - 0.4) / 0.6, 0.0, 1.0)
		var c := Vector2(r.get_center().x, r.position.y - 6.0 - 6.0 * (1.0 - k2))
		var col := ArtPalette.c("loop_dud", (1.0 - absf(k2 - 0.5) * 1.2))
		ci.draw_polyline(PackedVector2Array([c + Vector2(6, -4), c + Vector2(-2, -4), c + Vector2(-5, 0), c + Vector2(-2, 4)]), col, 2.0, true)
		ci.draw_line(c + Vector2(-5, 0), c + Vector2(-1, -1), col, 2.0)


## The link between a primed card and its partner: a short bridge with a bead.
static func prime_link(ci: CanvasItem, a: Rect2, b: Rect2, t: float) -> void:
	var p := Vector2(a.end.x - 2, a.position.y + a.size.y * 0.35)
	var q := Vector2(b.position.x + 2, b.position.y + b.size.y * 0.35)
	var col := ArtPalette.c("loop_prime")
	ci.draw_line(p, q, col, 3.0, true)
	var k := fmod(t * 1.6, 1.0)
	ci.draw_circle(p.lerp(q, k), 3.0, col)
