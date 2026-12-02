## One room's ground: its size, wall modules, spawn gaps and props, from design/realms.json.
## Pure data plus collision. Props are light cover with real footprints: they block walking,
## charges and enemy shots, never the player's Casts. The game draws all of it through the
## environment art layer (game/art/env_art.gd), so final tiles and props replace the drawing only.
class_name Arena
extends RefCounted

## Wall modules that are gaps enemies can walk through.
const GAPS := ["B01", "B03", "B04"]
## Prop heights in ground units (the Sleeper is 40). Tall props can hide the Sleeper.
const PROP_H := {"bench": 14.0, "lamppost": 72.0, "flower_box": 16.0, "notice_board": 46.0}
const LAMP_R := 7.0

var id := ""
var name := ""
var size := Vector2(720, 440)
var tile := 40.0
var start := Vector2(360, 330)
## side ("north" | "west" | "east" | "south") -> Array of module ids, left to right / far to near
var edges := {}
## [{ x, y, via }]
var spawns: Array = []
## [{ kind, x, y, w, d, r, h }]: rectangles (w x d) centered on (x, y), or circles (r)
var props: Array = []
## Door spots (Vector2, ground units): freestanding thresholds near the north wall that open
## when the room is cleared. One door uses the middle at the first spot's depth; two doors use
## the first two spots.
var exits: Array = []


static func from_dict(arena_id: String, d: Dictionary) -> Arena:
	var a := Arena.new()
	a.id = arena_id
	a.name = d.get("name", arena_id)
	a.size = Vector2(d.size[0], d.size[1])
	a.tile = d.get("tile", 40.0)
	a.start = Vector2(d.start[0], d.start[1]) if d.has("start") else a.size * Vector2(0.5, 0.75)
	a.edges = d.get("edges", {})
	for s in d.get("spawns", []):
		a.spawns.append({"x": float(s.x), "y": float(s.y), "via": s.get("via", "")})
	for p in d.get("props", []):
		var q := {"kind": p.kind, "x": float(p.x), "y": float(p.y), "w": float(p.get("w", 0.0)), "d": float(p.get("d", 0.0)),
			"r": float(p.get("r", LAMP_R if p.kind == "lamppost" else 0.0)), "h": PROP_H.get(p.kind, 20.0)}
		a.props.append(q)
	for e in d.get("exits", []):
		a.exits.append(Vector2(e[0], e[1]))
	return a


static func is_round(p: Dictionary) -> bool:
	return p.r > 0.0


static func rect_of(p: Dictionary) -> Rect2:
	return Rect2(p.x - p.w / 2.0, p.y - p.d / 2.0, p.w, p.d)


## Push a circle (center c, radius r) out of every prop. Returns the corrected center.
func push_out(c: Vector2, r: float) -> Vector2:
	var out := c
	for p in props:
		out = push_out_of(p, out, r)
	return out


static func push_out_of(p: Dictionary, c: Vector2, r: float) -> Vector2:
	if is_round(p):
		var o := Vector2(p.x, p.y)
		var d := c - o
		var m: float = p.r + r
		if d.length_squared() >= m * m:
			return c
		if d.length_squared() < 1e-6:
			d = Vector2.DOWN
		return o + d.normalized() * m
	var rc := rect_of(p)
	var q := Vector2(clampf(c.x, rc.position.x, rc.end.x), clampf(c.y, rc.position.y, rc.end.y))
	var v := c - q
	if v.length_squared() > 1e-6:
		if v.length_squared() >= r * r:
			return c
		return q + v.normalized() * r
	# the center is inside the rectangle: leave by the nearest side
	var to_l := c.x - rc.position.x
	var to_r := rc.end.x - c.x
	var to_t := c.y - rc.position.y
	var to_b := rc.end.y - c.y
	var m := minf(minf(to_l, to_r), minf(to_t, to_b))
	if m == to_l:
		return Vector2(rc.position.x - r, c.y)
	if m == to_r:
		return Vector2(rc.end.x + r, c.y)
	if m == to_t:
		return Vector2(c.x, rc.position.y - r)
	return Vector2(c.x, rc.end.y + r)


## Does a circle at c (radius r) touch any prop? (Enemy shots stop on light cover.)
func blocks(c: Vector2, r: float) -> bool:
	for p in props:
		if push_out_of(p, c, r) != c:
			return true
	return false


## The prop a circle touches, or null.
func prop_at(c: Vector2, r: float):
	for p in props:
		if push_out_of(p, c, r) != c:
			return p
	return null


## Spawn gaps by the module they pass through ("" = any).
func spawns_via(via := "") -> Array:
	return spawns.filter(func(s): return via == "" or s.via == via)
