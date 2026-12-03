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
## Generated floors only. Maximal floor rectangles overlap at bends, so an
## inset by the actor radius gives continuous clearance across tile seams.
var floor_cells := {}
var floor_rects: Array[Rect2] = []
var outline: Array = []
var central_block := false
var treads := false
var favoured_enemy := ""


func build_walls(cells: Vector2i) -> void:
	for cell: Vector2i in floor_cells:
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if floor_cells.has(cell + dir):
				continue
			var normal := Vector2(dir)
			var mid := (Vector2(cell) + Vector2.ONE * 0.5 + normal * 0.5) * tile
			var half := normal.orthogonal() * tile * 0.5
			outline.append({"a": mid - half, "b": mid + half, "n": normal})
	# Intersect successive rows. Keep horizontal runs only when neither
	# adjacent row can extend the entire run.
	for top in cells.y:
		var columns := PackedByteArray()
		columns.resize(cells.x + 1)
		columns.fill(1)
		columns[cells.x] = 0
		for bottom in range(top, cells.y):
			var left := 0
			for x in cells.x + 1:
				if not floor_cells.has(Vector2i(x, bottom)):
					columns[x] = 0
				if columns[x] == 1:
					continue
				if left < x and not _row_covers(top - 1, left, x) and not _row_covers(bottom + 1, left, x):
					floor_rects.append(Rect2(left * tile, top * tile, (x - left) * tile, (bottom - top + 1) * tile))
				left = x + 1


func _row_covers(y: int, left: int, right: int) -> bool:
	for x in range(left, right):
		if not floor_cells.has(Vector2i(x, y)):
			return false
	return true


func constrain_to_floor(c: Vector2, radius: float) -> Vector2:
	if floor_rects.is_empty():
		return c
	var nearest := c
	var distance := INF
	for rect in floor_rects:
		var inset := rect.grow(-radius)
		if inset.size.x < 0 or inset.size.y < 0:
			continue
		var point := c.clamp(inset.position, inset.end)
		if point == c:
			return c
		var d := point.distance_squared_to(c)
		if d < distance:
			distance = d
			nearest = point
	return nearest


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
	var out := constrain_to_floor(c, r)
	for p in props:
		var moved := push_out_of(p, out, r)
		if constrain_to_floor(moved, r) != moved:
			# Furniture against a wall can only eject onto a floor-facing side.
			var rect := rect_of(p).grow(r)
			var best := INF
			for candidate: Vector2 in [Vector2(rect.position.x, out.y), Vector2(rect.end.x, out.y),
					Vector2(out.x, rect.position.y), Vector2(out.x, rect.end.y)]:
				var dist := candidate.distance_squared_to(out)
				if dist < best and constrain_to_floor(candidate, r) == candidate:
					best = dist
					moved = candidate
		out = moved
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
	if constrain_to_floor(c, r) != c:
		return true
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
