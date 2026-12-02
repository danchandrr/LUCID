## Card icons in the visual bible's Loop grammar, as data so tests can check the rules:
##   Casts are solid (at least one filled shape).
##   Shapers are framing or directional (outlines only, with a frame).
##   Payoffs carry a position marker (pips and a caret: where in the Loop they pay off).
##   Inverting changes orientation or shape, never just the color.
## Each family draws from its own vocabulary (tags below). Shapes live in a [-1, 1] box, y down.
## A primitive is { p: PackedVector2Array, closed, fill, tag }.
class_name CardIcons
extends RefCounted

const FAMILY := {
	"falling_piano": "falling", "freefall": "falling", "avalanche": "falling", "updraft": "falling",
	"milktooth": "teeth", "spit": "teeth",
	"wrongway": "doors", "hallways": "doors", "mirror_step": "doors",
	"pursuit": "pursuit", "footfall": "pursuit", "heavyfoot": "pursuit", "catchup": "pursuit",
	"echo": "late",
}
const VOCAB := {
	"falling": ["wedge", "impact", "gravity"],
	"late": ["clock", "tick", "delay"],
	"teeth": ["shard", "cone", "tooth"],
	"doors": ["frame", "keyhole", "portal"],
	"pursuit": ["footprint", "shadow", "trail"],
}
const FAMILY_NAMES := {"falling": "Falling", "late": "Being late", "teeth": "Teeth", "doors": "Wrong doors", "pursuit": "Pursuit"}
## Shapers can't be inverted.
const NOT_INVERTIBLE := ["echo", "invert"]


static func _s(pts, closed := false, fill := false, tag := "") -> Dictionary:
	return {"p": PackedVector2Array(pts), "closed": closed, "fill": fill, "tag": tag}


static func _circle(c: Vector2, r: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		out.append(c + Vector2.from_angle(TAU * k / n) * r)
	return out


static func _ellipse(c: Vector2, rx: float, ry: float, n := 14) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func _arc(c: Vector2, r: float, a0: float, a1: float, n := 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in n + 1:
		out.append(c + Vector2.from_angle(lerpf(a0, a1, float(k) / n)) * r)
	return out


static func _xf(prims: Array, f: Callable) -> Array:
	var out := []
	for q in prims:
		var d: Dictionary = q.duplicate()
		var pts := PackedVector2Array()
		for v in q.p:
			pts.append(f.call(v))
		d.p = pts
		out.append(d)
	return out


static func _vflip(prims: Array) -> Array:
	return _xf(prims, func(v: Vector2): return Vector2(v.x, -v.y))


static func _hflip(prims: Array) -> Array:
	return _xf(prims, func(v: Vector2): return Vector2(-v.x, v.y))


static func _move(prims: Array, off: Vector2, k := 1.0) -> Array:
	return _xf(prims, func(v: Vector2): return v * k + off)


static func _rot(prims: Array, a: float) -> Array:
	return _xf(prims, func(v: Vector2): return v.rotated(a))


## Payoff position marker: four pips and a caret. fill: "before" | "after" | "first" | "last" | "ramp_up" | "ramp_down".
static func _marker(kind: String) -> Array:
	var out := []
	var xs := [-0.6, -0.2, 0.2, 0.6]
	var caret_x := 0.0
	match kind:
		"before", "last", "ramp_up":
			caret_x = 0.6
		_:
			caret_x = -0.6
	for i in 4:
		var x: float = xs[i]
		var r := 0.1
		var filled := false
		match kind:
			"before":
				filled = x < caret_x
			"after":
				filled = x > caret_x
			"first", "last":
				filled = is_equal_approx(x, caret_x)
				r = 0.14 if filled else 0.08
			"ramp_up":
				r = 0.06 + 0.035 * i
				filled = true
			"ramp_down":
				r = 0.165 - 0.035 * i
				filled = true
		out.append(_s(_circle(Vector2(x, 0.72), r, 8), true, filled, "marker"))
	out.append(_s([Vector2(caret_x - 0.16, 1.0), Vector2(caret_x, 0.88), Vector2(caret_x + 0.16, 1.0)], false, false, "marker"))
	return out


static func _footprint(c: Vector2, k := 1.0, a := 0.0) -> Array:
	var prims := [_s(_ellipse(Vector2(0, 0.12), 0.2, 0.32, 10), true, true, "footprint")]
	for x in [-0.14, 0.0, 0.14]:
		prims.append(_s(_circle(Vector2(x, -0.32), 0.06, 6), true, true, "footprint"))
	return _move(_rot(prims, a), c, k)


static func _droplet(c: Vector2, k: float, up := true) -> PackedVector2Array:
	var d := PackedVector2Array([Vector2(0, -1)])
	for i in 9:
		d.append(Vector2(0, 0.35) + Vector2.from_angle(deg_to_rad(-30.0 + i * 30.0)) * 0.62)
	var out := PackedVector2Array()
	for v in d:
		out.append(c + Vector2(v.x, v.y if up else -v.y) * k)
	return out


static func _moth(c: Vector2, k: float, a := 0.0) -> Array:
	return _move(_rot([
		_s([Vector2(0, 0), Vector2(-0.7, -0.55), Vector2(-0.5, 0.4)], true, true),
		_s([Vector2(0, 0), Vector2(0.7, -0.55), Vector2(0.5, 0.4)], true, true),
	], a), c, k)


static func _tooth(c: Vector2, k: float) -> Array:
	return _move([_s([Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(0.55, -0.2), Vector2(0.3, 0.5),
		Vector2(0.12, 0.0), Vector2(-0.12, 0.0), Vector2(-0.3, 0.5), Vector2(-0.55, -0.2)], true, true, "tooth")], c, k)


static func _figure(c: Vector2, k: float, fill: bool, tag := "") -> Array:
	return _move([
		_s(_circle(Vector2(0, -0.55), 0.22, 10), true, fill, tag),
		_s([Vector2(-0.3, 0.75), Vector2(0.3, 0.75), Vector2(0.12, -0.25), Vector2(-0.12, -0.25)], true, fill, tag),
	], c, k)


static func _arrow(a: Vector2, b: Vector2, tag := "") -> Array:
	var d := (b - a).normalized() * 0.22
	return [_s([a, b], false, false, tag), _s([b - d + d.orthogonal() * 0.8, b, b - d - d.orthogonal() * 0.8], false, false, tag)]


## The icon for a card. Shapers ignore `inverted`.
static func icon(id: String, inverted := false) -> Array:
	match id:
		"moth_swarm":
			if not inverted:
				return _moth(Vector2(-0.2, 0.2), 0.8) + [_s([Vector2(0.65, -0.95), Vector2(0.72, -0.72), Vector2(0.95, -0.65),
					Vector2(0.72, -0.58), Vector2(0.65, -0.35), Vector2(0.58, -0.58), Vector2(0.35, -0.65), Vector2(0.58, -0.72)], true)]
			var out := [_s(_circle(Vector2.ZERO, 0.75, 16), true), _s(_circle(Vector2.ZERO, 0.16, 8), true)]
			for i in 3:
				var a := TAU * i / 3.0 - PI / 2.0
				out += _moth(Vector2.from_angle(a) * 0.75, 0.35, a + PI / 2.0)
			return out
		"rain":
			if not inverted:
				return [_s(_droplet(Vector2(-0.5, -0.3), 0.38), true, true), _s(_droplet(Vector2(0.1, 0.25), 0.38), true, true),
					_s(_droplet(Vector2(0.6, -0.45), 0.38), true, true),
					_s([Vector2(-0.75, 0.55), Vector2(-0.6, 0.9)]), _s([Vector2(0.45, 0.45), Vector2(0.6, 0.8)])]
			return [_s(_droplet(Vector2(0, 0.45), 0.5, false), true, true),
				_s([Vector2(-0.5, -0.1), Vector2(-0.6, -0.4), Vector2(-0.45, -0.65), Vector2(-0.55, -0.95)]),
				_s([Vector2(0.0, -0.2), Vector2(-0.1, -0.5), Vector2(0.05, -0.75), Vector2(-0.05, -1.0)]),
				_s([Vector2(0.5, -0.1), Vector2(0.4, -0.4), Vector2(0.55, -0.65), Vector2(0.45, -0.95)])]
		"frost":
			if not inverted:
				var out := [_s(_circle(Vector2.ZERO, 0.3, 6), true, true)]
				for i in 6:
					var v := Vector2.from_angle(TAU * i / 6.0 + PI / 6.0)
					out.append(_s([v * 0.3, v * 0.95]))
				return out
			var shards := []
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				var c := Vector2.from_angle(a) * 0.5
				shards.append(_s([c + Vector2.from_angle(a) * 0.4, c + Vector2.from_angle(a + 2.2) * 0.28, c + Vector2.from_angle(a - 2.2) * 0.28], true, true))
			return shards
		"lamp":
			if not inverted:
				var out := [_s(_circle(Vector2(0, -0.15), 0.35, 12), true, true), _s(_rect(-0.2, 0.3, 0.2, 0.55), true, true)]
				for i in 5:
					var v := Vector2.from_angle(PI + PI * (i + 0.5) / 5.0)
					out.append(_s([Vector2(0, -0.15) + v * 0.5, Vector2(0, -0.15) + v * 0.85]))
				return out
			var cres := _arc(Vector2.ZERO, 0.75, deg_to_rad(60), deg_to_rad(300), 14)
			cres.append_array(_arc(Vector2(0.3, 0), 0.6, deg_to_rad(250), deg_to_rad(110), 12))
			return [_s(cres, true, true), _s(_circle(Vector2(0.45, 0.0), 0.12, 8), true)]
		"falling_piano":
			var prims := [_s(_rect(-0.55, -0.95, 0.55, -0.45), true, true),
				_s([Vector2(-0.28, -0.32), Vector2(0.28, -0.32), Vector2(0, 0.25)], true, true, "wedge"),
				_s(_ellipse(Vector2(0, 0.68), 0.8, 0.22), true, false, "impact")]
			return _vflip(prims) if inverted else prims
		"mirror_step":
			var prims := [_s(_rect(-0.95, -0.95, 0.95, 0.95), true, false, "frame"), _s([Vector2(0, -0.95), Vector2(0, 0.95)], false, false, "portal")]
			prims += _figure(Vector2(-0.48, 0.05), 0.75, true)
			prims += _figure(Vector2(0.48, 0.05), 0.75, false, "portal")
			return _hflip(prims) + _arrow(Vector2(0.75, -1.15), Vector2(-0.75, -1.15)) if inverted else prims
		"updraft", "freefall":
			var up := id == "updraft"
			var prims := [_s([Vector2(-0.45, 0.1), Vector2(0.45, 0.1), Vector2(0, -0.75)] if up else [Vector2(-0.45, -0.55), Vector2(0.45, -0.55), Vector2(0, 0.2)], true, true, "wedge")]
			if up:
				for x in [-0.55, 0.0, 0.55]:
					prims.append(_s([Vector2(x, 0.3), Vector2(x, 0.5)], false, false, "gravity"))
					prims.append(_s([Vector2(x, 0.65), Vector2(x, 0.9)], false, false, "gravity"))
			else:
				prims.append(_s(_ellipse(Vector2(0, 0.65), 0.8, 0.22), true, false, "impact"))
				for x in [-0.55, 0.55]:
					prims.append(_s([Vector2(x, -0.95), Vector2(x, -0.8)], false, false, "gravity"))
					prims.append(_s([Vector2(x, -0.65), Vector2(x, -0.4)], false, false, "gravity"))
			return _vflip(prims) if inverted else prims
		"milktooth":
			if not inverted:
				return _tooth(Vector2(0, -0.15), 0.85) + [_s([Vector2(-0.35, 0.65), Vector2(-0.35, 0.95)], false, false, "shard"),
					_s([Vector2(0.35, 0.65), Vector2(0.35, 0.95)], false, false, "shard")]
			var out := [_s(_circle(Vector2.ZERO, 0.22, 10), true)]
			for i in 3:
				var a := TAU * i / 3.0 - PI / 2.0
				out += _tooth(Vector2.from_angle(a) * 0.68, 0.32)
			return out
		"spit":
			var out := [_s(_circle(Vector2.ZERO, 0.14, 8), true)]
			for i in 3:
				var a := TAU * i / 3.0 - PI / 2.0
				var v := Vector2.from_angle(a)
				var n := v.orthogonal()
				if inverted:
					out.append(_s([v * 0.35 + n * 0.16, v * 0.35 - n * 0.16, v * 1.0], true, true, "cone"))
				else:
					out.append(_s([v * 1.0 + n * 0.18, v * 1.0 - n * 0.18, v * 0.3], true, true, "cone"))
			return out
		"wrongway":
			var prims := [_s(_rect(-0.35, -0.8, 0.35, 0.8), true, false, "frame"), _s(_rect(-0.25, -0.7, 0.25, 0.8), true, true),
				_s(_circle(Vector2(0.12, 0.05), 0.07, 6), true, false, "keyhole")]
			if not inverted:
				prims += _arrow(Vector2(-0.85, -0.3), Vector2(0.85, -0.3)) + _arrow(Vector2(0.85, 0.35), Vector2(-0.85, 0.35))
			else:
				prims += _arrow(Vector2(-0.45, 0), Vector2(-1.0, 0)) + _arrow(Vector2(0.45, 0), Vector2(1.0, 0))
			return prims
		"heavyfoot":
			if not inverted:
				return _footprint(Vector2(0, -0.2), 1.3) + [_s(_rect(-0.6, 0.62, 0.6, 0.85), true, false, "trail")]
			return _footprint(Vector2(0.25, -0.05), 1.2, deg_to_rad(40)) + [
				_s([Vector2(-0.95, 0.1), Vector2(-0.35, 0.1)], false, false, "trail"),
				_s([Vector2(-0.85, 0.4), Vector2(-0.25, 0.4)], false, false, "trail"),
				_s([Vector2(-0.95, 0.7), Vector2(-0.45, 0.7)], false, false, "trail")]
		"pursuit":
			var prims := [_s(_ellipse(Vector2(-0.3, 0.2), 0.62, 0.32), true, true, "shadow")]
			prims += _figure(Vector2(0.3, -0.25), 0.7, true, "shadow")
			prims += _footprint(Vector2(0.72, 0.75), 0.4, PI / 2.0) + _footprint(Vector2(-0.85, 0.75), 0.35, PI / 2.0)
			return _hflip(prims) if inverted else prims
		"footfall":
			var prims := _footprint(Vector2(-0.6, 0.55), 0.5, deg_to_rad(50)) + _footprint(Vector2(-0.1, 0.15), 0.5, deg_to_rad(50))
			if not inverted:
				prims += _footprint(Vector2(0.35, -0.25), 0.5, deg_to_rad(50))
				prims.append(_s(_circle(Vector2(0.6, -0.55), 0.35, 12), true, false, "trail"))
			else:
				prims.append(_s(_arc(Vector2(-0.3, 0.3), 0.85, PI * 1.05, PI * 1.95, 12), false, false, "trail"))
			return prims
		# ---- shapers: framing / directional, outlines only ----
		"echo":
			return [_s([Vector2(-0.6, -0.9), Vector2(-0.9, -0.9), Vector2(-0.9, 0.9), Vector2(-0.6, 0.9)], false, false, "frame"),
				_s([Vector2(0.6, -0.9), Vector2(0.9, -0.9), Vector2(0.9, 0.9), Vector2(0.6, 0.9)], false, false, "frame"),
				_s(_arc(Vector2(-0.45, 0), 0.35, -PI / 2.6, PI / 2.6, 8), false, false, "delay"),
				_s(_arc(Vector2(-0.45, 0), 0.75, -PI / 3.2, PI / 3.2, 10), false, false, "delay"),
				_s([Vector2(0.38, -0.15), Vector2(0.38, 0.15)], false, false, "tick")]
		"invert":
			return [_s([Vector2(-0.6, -0.9), Vector2(-0.9, -0.9), Vector2(-0.9, 0.9), Vector2(-0.6, 0.9)], false, false, "frame"),
				_s([Vector2(0.6, -0.9), Vector2(0.9, -0.9), Vector2(0.9, 0.9), Vector2(0.6, 0.9)], false, false, "frame")] \
				+ _arrow(Vector2(-0.5, -0.3), Vector2(0.5, -0.3)) + _arrow(Vector2(0.5, 0.3), Vector2(-0.5, 0.3))
		# ---- payoffs: a motif plus the position marker ----
		"avalanche":
			var prims := [_s(_circle(Vector2(-0.3, -0.1), 0.22, 10), true), _s(_circle(Vector2(0.3, -0.1), 0.22, 10), true),
				_s(_circle(Vector2(0, -0.5), 0.22, 10), true), _s([Vector2(-0.15, -1.0), Vector2(0.15, -1.0), Vector2(0, -0.8)], true, true, "wedge")]
			return prims + _marker("after" if inverted else "before")
		"first_light":
			if not inverted:
				return [_s(_arc(Vector2(0, 0.35), 0.5, PI, TAU, 10), false, false), _s([Vector2(-0.95, 0.35), Vector2(0.95, 0.35)]),
					_s([Vector2(0, -0.25), Vector2(0, -0.55)]), _s([Vector2(-0.5, -0.05), Vector2(-0.7, -0.25)]), _s([Vector2(0.5, -0.05), Vector2(0.7, -0.25)])] + _marker("first")
			var cres := _arc(Vector2(0, -0.1), 0.5, deg_to_rad(60), deg_to_rad(300), 12)
			cres.append_array(_arc(Vector2(0.2, -0.1), 0.4, deg_to_rad(250), deg_to_rad(110), 10))
			return [_s(cres, true, false), _s([Vector2(-0.95, 0.45), Vector2(0.95, 0.45)])] + _marker("last")
		"hallways":
			return [_s(_rect(-0.8, -0.95, 0.8, 0.5), true, false, "portal"), _s(_rect(-0.5, -0.7, 0.5, 0.3), true, false, "frame"),
				_s(_rect(-0.25, -0.48, 0.25, 0.15), true, false, "frame")] + _marker("after" if inverted else "before")
		"catchup":
			return [_s(_arc(Vector2(0.1, -0.3), 0.5, -PI / 2.0, PI, 12), false, false, "trail"), _s([Vector2(0.1, -0.3), Vector2(0.1, -0.65)]),
				_s([Vector2(0.1, -0.3), Vector2(0.35, -0.3)]), _s([Vector2(-0.95, -0.55), Vector2(-0.55, -0.55)], false, false, "trail"),
				_s([Vector2(-0.95, -0.2), Vector2(-0.6, -0.2)], false, false, "trail")] + _marker("ramp_down" if inverted else "ramp_up")
	assert(false, "No icon for card '%s'" % id)
	return []


## A comparable fingerprint of an icon's geometry (for tests).
static func signature(prims: Array) -> String:
	var parts := PackedStringArray()
	for q in prims:
		var s := "f" if q.fill else ("c" if q.closed else "l")
		for v in q.p:
			s += "%d,%d;" % [roundi(v.x * 50.0), roundi(v.y * 50.0)]
		parts.append(s)
	parts.sort()
	return "|".join(parts)


## Draw a card icon centered at c, `size` pixels across.
static func draw(ci: CanvasItem, id: String, inverted: bool, c: Vector2, size: float, ink: Color, width := 1.5) -> void:
	var s := size / 2.0
	for q in icon(id, inverted and not (id in NOT_INVERTIBLE)):
		var pts := PackedVector2Array()
		for v in q.p:
			pts.append(c + v * s)
		if q.fill and pts.size() >= 3:
			ci.draw_colored_polygon(pts, ink)
		else:
			if q.closed:
				pts.append(pts[0])
			ci.draw_polyline(pts, ink, width, true)
