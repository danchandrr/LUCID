## Status markers. Each status has its own geometry, drawn in one ink color with a dark
## backing, so they read in grayscale and as silhouettes (visual bible: never color alone).
## Shapes are data in a [-1, 1] box (y down): a list of strokes { p, closed, fill }.
class_name Glyphs
extends RefCounted

## Status -> what it means (shown on the visual-bible page).
const STATUS := {
	"soaked": "Rain: next area hit ×1.5",
	"lit": "Lamp / First Light: next hit ×1.5",
	"airborne": "Updraft: in the air, can't move",
	"pinned": "Pinned or stunned in place",
	"chilled": "Frost: moving slower",
	"frozen": "Frozen solid",
	"slowed": "Heavyfoot: crawling until the Loop ends",
	"primed": "A card is primed: the next card reacts",
	"slot_flipped": "This slot's next firing is inverted",
	"steadfast": "Boss: just shook off crowd control; more slides off for a moment",
}


static func _circle(c: Vector2, r: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		out.append(c + Vector2.from_angle(TAU * k / n) * r)
	return out


static func _s(pts, closed := false, fill := false) -> Dictionary:
	return {"p": PackedVector2Array(pts), "closed": closed, "fill": fill}


static func shape(name: String) -> Array:
	match name:
		"soaked":
			# a droplet: point on top, round bottom
			var d := PackedVector2Array([Vector2(0, -1)])
			for k in 9:
				var a := deg_to_rad(-30.0 + k * 30.0)
				d.append(Vector2(0, 0.35) + Vector2.from_angle(a) * 0.62)
			return [_s(d, true, true)]
		"lit":
			return [_s([Vector2(0, -1), Vector2(0.22, -0.22), Vector2(1, 0), Vector2(0.22, 0.22),
				Vector2(0, 1), Vector2(-0.22, 0.22), Vector2(-1, 0), Vector2(-0.22, -0.22)], true, true)]
		"airborne":
			return [_s([Vector2(-0.75, 0.05), Vector2(0, -0.6), Vector2(0.75, 0.05)]),
				_s([Vector2(-0.75, 0.75), Vector2(0, 0.1), Vector2(0.75, 0.75)])]
		"pinned":
			return [_s([Vector2(-0.32, -1), Vector2(0.32, -1), Vector2(0, 0.55)], true, true),
				_s([Vector2(-0.85, 0.85), Vector2(0.85, 0.85)])]
		"chilled":
			var out := []
			for k in 3:
				var v := Vector2.from_angle(PI / 2.0 + k * PI / 3.0)
				out.append(_s([-v, v]))
			return out
		"frozen":
			return [_s(_circle(Vector2.ZERO, 1.0, 6), true), _s([Vector2(-0.45, -0.3), Vector2(0.1, 0.35)])]
		"slowed":
			return [_s([Vector2(-0.7, 1), Vector2(0.7, 1), Vector2(0.4, -0.25), Vector2(-0.4, -0.25)], true, true),
				_s(_circle(Vector2(0, -0.62), 0.32, 10), true)]
		"primed":
			var arc := PackedVector2Array()
			for k in 9:
				arc.append(Vector2.from_angle(PI + k * PI / 8.0) * 0.95 + Vector2(0, 0.2))
			return [_s(arc), _s(_circle(Vector2(-0.55, 0.45), 0.17, 6), true, true),
				_s(_circle(Vector2(0, 0.45), 0.17, 6), true, true), _s(_circle(Vector2(0.55, 0.45), 0.17, 6), true, true)]
		"slot_flipped":
			return [_s([Vector2(-0.45, 1), Vector2(-0.45, -0.9)]), _s([Vector2(-0.8, -0.5), Vector2(-0.45, -0.95), Vector2(-0.1, -0.5)]),
				_s([Vector2(0.45, -1), Vector2(0.45, 0.9)]), _s([Vector2(0.1, 0.5), Vector2(0.45, 0.95), Vector2(0.8, 0.5)])]
		"steadfast":
			# a shield with a bar across it
			return [_s([Vector2(-0.8, -0.9), Vector2(0.8, -0.9), Vector2(0.8, 0.1), Vector2(0, 1), Vector2(-0.8, 0.1)], true),
				_s([Vector2(-0.8, -0.2), Vector2(0.8, -0.2)])]
	assert(false, "No glyph '%s'" % name)
	return []


## Draw a status glyph centered at c, `size` pixels across.
static func draw(ci: CanvasItem, name: String, c: Vector2, size: float, ink: Color, backing: Color, width := 1.6) -> void:
	var s := size / 2.0
	for pass_i in 2:
		var col := backing if pass_i == 0 else ink
		var w := width + (2.4 if pass_i == 0 else 0.0)
		for st in shape(name):
			var pts := PackedVector2Array()
			for q in st.p:
				pts.append(c + q * s)
			if st.fill:
				if pass_i == 0:
					pts.append(pts[0])
					ci.draw_polyline(pts, col, w, true)
				else:
					ci.draw_colored_polygon(pts, col)
			else:
				if st.closed:
					pts.append(pts[0])
				ci.draw_polyline(pts, col, w, true)


## The statuses an enemy shows right now, in a fixed order.
static func of_enemy(e) -> Array:
	var out := []
	if e.wet > 0.0:
		out.append("soaked")
	if e.expo > 0.0:
		out.append("lit")
	if e.air > 0.0:
		out.append("airborne")
	if e.pin > 0.0 or e.stun > 0.0:
		out.append("pinned")
	if e.fr > 0.0:
		out.append("frozen")
	elif e.chill > 0.0:
		out.append("chilled")
	if e.heavy:
		out.append("slowed")
	if e.get("guard") != null and e.guard > 0.0:
		out.append("steadfast")
	return out
