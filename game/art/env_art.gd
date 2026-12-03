## The environment layer: floor tiles, walls, island edges, props and the dream-logic backdrop.
## Like Art (characters), the world view never draws scenery itself: it asks EnvArt, and EnvArt
## asks the painter registered for that kind. Today every painter is code-drawn from
## design/art/env-pursuit-v2-ai.png (camera: env-isometric-v1-ai.png). When the painted tiles and
## props arrive, register() a texture painter per kind; the arena data and the sim don't change.
##
## Kinds:  floor (tiles A01 center, A02 edge, A03 corner, A04 walkway), island (the visible drop),
##         wall_B01 corridor wall with doors, wall_B02 window wall, wall_B03 open arcade,
##         wall_B04 gate, rail (a near edge: low, so it never hides play), prop_bench,
##         prop_lamppost, prop_flower_box, prop_notice_board, lamp_pool, backdrop.
## Context (ctx): { view, arena, t, alpha, flat (optional Color: draw everything in it) } plus
##         per kind: seg { side, kind, a, b, n } for walls, prop {kind, x, y, w, d, r, h} for props,
##         rect for the backdrop.
## Rules from the visual bible: mid-value floor, low texture noise, no decorative red, and
## decorative lamps dimmer than threats, the player and interactables (test_env_art.gd).
class_name EnvArt
extends RefCounted

const TILES := ["A01", "A02", "A03", "A04"]
const WALLS := ["B01", "B02", "B03", "B04"]
const PROPS := ["bench", "lamppost", "flower_box", "notice_board"]
const WALL_H := 64.0
const WALL_T := 16.0
const RAIL_H := 9.0
## How far the island's edge drops into the void (ground units).
const DROP := 46.0
## Decorative light: lantern cores and windows are dim, ground pools barely there.
const LAMP_ALPHA := 0.55
const WINDOW_ALPHA := 0.3
const POOL_ALPHA := 0.05
## The backdrop stays low contrast: it's mood, not gameplay.
const BACKDROP_ALPHA := 0.35
const BACKDROP_CELL := Vector2(190, 130)
const PARALLAX := 0.25
## A prop that hides the Sleeper fades to this.
const FADE := 0.35

var painters := {}


func _init() -> void:
	register("floor", _paint_floor)
	register("island", _paint_island)
	register("lamp_pool", _paint_lamp_pool)
	register("backdrop", _paint_backdrop)
	register("rail", _paint_rail)
	for k in WALLS:
		register("wall_" + k, _paint_wall)
	register("prop_bench", _paint_bench)
	register("prop_lamppost", _paint_lamppost)
	register("prop_flower_box", _paint_flower_box)
	register("prop_notice_board", _paint_notice_board)


func register(kind: String, painter: Callable) -> void:
	painters[kind] = painter


func draw(ci: CanvasItem, kind: String, ctx: Dictionary) -> void:
	painters[kind].call(ci, ctx)


# ---------------- layout (pure; used by painters, the world view and tests) ----------------
## Which floor tile sits at column i, row j: A03 corners, A04 the walkway along the near (south)
## edge, A02 the other edges, A01 everywhere else.
static func tile_kind(a: Arena, i: int, j: int) -> String:
	var nx := ceili(a.size.x / a.tile)
	var ny := ceili(a.size.y / a.tile)
	var edge_x := i == 0 or i == nx - 1
	var edge_y := j == 0 or j == ny - 1
	if edge_x and edge_y:
		return "A03"
	if j == ny - 1:
		return "A04"
	if edge_x or edge_y:
		return "A02"
	return "A01"


## Wall modules along each side: [{ side, kind, a, b, n }] with n the outward normal.
static func wall_segments(a: Arena) -> Array:
	var W := a.size.x
	var D := a.size.y
	var sides := {
		"north": [Vector2(0, 0), Vector2(W, 0), Vector2(0, -1)],
		"west": [Vector2(0, 0), Vector2(0, D), Vector2(-1, 0)],
		"east": [Vector2(W, 0), Vector2(W, D), Vector2(1, 0)],
		"south": [Vector2(0, D), Vector2(W, D), Vector2(0, 1)],
	}
	var out: Array = []
	for side in sides:
		var mods: Array = a.edges.get(side, [])
		var p0: Vector2 = sides[side][0]
		var p1: Vector2 = sides[side][1]
		for i in mods.size():
			out.append({"side": side, "kind": mods[i], "a": p0.lerp(p1, float(i) / mods.size()),
				"b": p0.lerp(p1, float(i + 1) / mods.size()), "n": sides[side][2]})
	return out


## A side is "near" when it faces the camera: it gets a low rail instead of a tall wall.
static func is_near(view: ViewProjection, n: Vector2) -> bool:
	return view.dir_to_screen(n).y > 0.01


## The painter kind for a wall module in this view.
static func wall_kind(view: ViewProjection, seg: Dictionary) -> String:
	if seg.kind == "edge" or is_near(view, seg.n):
		return "rail"
	return "wall_" + seg.kind


## Ground footprint of a prop as a polygon (circles as an octagon).
static func footprint(p: Dictionary) -> Array:
	if Arena.is_round(p):
		var out := []
		for k in 8:
			out.append(Vector2(p.x, p.y) + Vector2.from_angle(TAU * k / 8.0) * p.r)
		return out
	var r := Arena.rect_of(p)
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


## Screen rectangle a prop covers (for fading props that hide the Sleeper).
static func prop_bounds(view: ViewProjection, p: Dictionary) -> Rect2:
	var pts := footprint(p)
	var r := Rect2(view.ground(pts[0]), Vector2.ZERO)
	for q in pts:
		r = r.expand(view.ground(q)).expand(view.point(q, p.h))
	return r


## Depth key: props sort by the projected center of their footprint, characters by their feet.
static func prop_depth(view: ViewProjection, p: Dictionary) -> float:
	return view.ground(Vector2(p.x, p.y)).y


static func _hash(i: int, j: int) -> float:
	var h := (i * 73856093) ^ (j * 19349663)
	return float(posmod(h, 1000)) / 1000.0


# ---------------- colors ----------------
static func _c(ctx: Dictionary, role: String, alpha := 1.0) -> Color:
	var a: float = alpha * ctx.get("alpha", 1.0)
	if ctx.has("flat"):
		return Color(ctx.flat, ctx.flat.a * a)
	return ArtPalette.c(role, a)


# ---------------- box drawing (walls and props) ----------------
## Draw an upright box: a convex ground footprint raised from z0 to z1. Faces turned toward the
## camera are drawn (lit by how squarely they face it), then the top. Returns nothing.
static func box(ci: CanvasItem, ctx: Dictionary, foot: Array, z0: float, z1: float, top: String, face: String, side: String) -> void:
	var v: ViewProjection = ctx.view
	var c := Vector2.ZERO
	for q in foot:
		c += q
	c /= foot.size()
	for i in foot.size():
		var p: Vector2 = foot[i]
		var q: Vector2 = foot[(i + 1) % foot.size()]
		var n := (q - p).orthogonal()
		if n.dot((p + q) / 2.0 - c) < 0.0:
			n = -n
		var s := v.dir_to_screen(n.normalized())
		if s.y <= 0.001:
			continue
		var role := face if absf(s.x) < s.y * 1.5 else side
		ci.draw_colored_polygon(PackedVector2Array([v.point(p, z0), v.point(q, z0), v.point(q, z1), v.point(p, z1)]), _c(ctx, role))
	var tp := PackedVector2Array()
	for q in foot:
		tp.append(v.point(q, z1))
	ci.draw_colored_polygon(tp, _c(ctx, top))


## A point on a vertical face from a to b: u along it (0..1), z height in units.
static func _fp(ctx: Dictionary, a: Vector2, b: Vector2, u: float, z: float) -> Vector2:
	return (ctx.view as ViewProjection).point(a.lerp(b, u), z)


static func _face_quad(ci: CanvasItem, ctx: Dictionary, a: Vector2, b: Vector2, u0: float, u1: float, z0: float, z1: float, role: String, alpha := 1.0) -> void:
	ci.draw_colored_polygon(PackedVector2Array([_fp(ctx, a, b, u0, z0), _fp(ctx, a, b, u1, z0), _fp(ctx, a, b, u1, z1), _fp(ctx, a, b, u0, z1)]), _c(ctx, role, alpha))


## An arched opening on a face: square below, a round top.
static func _face_arch(ci: CanvasItem, ctx: Dictionary, a: Vector2, b: Vector2, u0: float, u1: float, z1: float, role: String, alpha := 1.0) -> void:
	var len := a.distance_to(b)
	var r := (u1 - u0) * len / 2.0
	var spring := maxf(0.0, z1 - r)
	var pts := PackedVector2Array([_fp(ctx, a, b, u0, 0.0), _fp(ctx, a, b, u1, 0.0)])
	for k in 9:
		var th := PI * k / 8.0
		pts.append(_fp(ctx, a, b, (u0 + u1) / 2.0 + cos(th) * (u1 - u0) / 2.0, spring + sin(th) * r))
	ci.draw_colored_polygon(pts, _c(ctx, role, alpha))


# ---------------- painters ----------------
## Floor tiles, drawn in ground space (the caller sets the ground transform).
func _paint_floor(ci: CanvasItem, ctx: Dictionary) -> void:
	var ar: Arena = ctx.arena
	if not ar.floor_cells.is_empty():
		_paint_mask(ci, ctx, ar)
		return
	var T := ar.tile
	var W := ar.size.x
	var D := ar.size.y
	var nx := ceili(W / T)
	var ny := ceili(D / T)
	var whole := Rect2(0, 0, W, D)
	ci.draw_rect(whole, _c(ctx, "env_floor"))
	for j in ny:
		for i in nx:
			var r := Rect2(i * T, j * T, T, T).intersection(whole)
			var h := _hash(i, j)
			# low texture noise: a few tiles a shade lighter or darker
			if h < 0.16:
				ci.draw_rect(r, _c(ctx, "env_floor_hi", 0.5))
			elif h > 0.86:
				ci.draw_rect(r, _c(ctx, "env_floor_lo", 0.5))
			var band := 5.0
			match tile_kind(ar, i, j):
				"A02":
					# edge tile: a lighter curb band along the wall side
					if j == 0:
						ci.draw_rect(Rect2(r.position, Vector2(r.size.x, band)), _c(ctx, "env_floor_hi", 0.8))
					elif i == 0:
						ci.draw_rect(Rect2(r.position, Vector2(band, r.size.y)), _c(ctx, "env_floor_hi", 0.8))
					else:
						ci.draw_rect(Rect2(r.end.x - band, r.position.y, band, r.size.y), _c(ctx, "env_floor_hi", 0.8))
				"A03":
					var sx := r.position.x if i == 0 else r.end.x - band
					var sy := r.position.y if j == 0 else r.end.y - band
					ci.draw_rect(Rect2(sx, r.position.y, band, r.size.y), _c(ctx, "env_floor_hi", 0.8))
					ci.draw_rect(Rect2(r.position.x, sy, r.size.x, band), _c(ctx, "env_floor_hi", 0.8))
				"A04":
					# walkway: long slabs offset by half a tile, with a curb at the island's edge
					ci.draw_rect(r, _c(ctx, "env_floor_hi", 0.3))
					ci.draw_line(Vector2(r.position.x + T / 2.0, r.position.y), Vector2(r.position.x + T / 2.0, r.end.y), _c(ctx, "env_grout", 0.6), 1.0)
					ci.draw_rect(Rect2(r.position.x, r.end.y - band, r.size.x, band), _c(ctx, "env_floor_hi", 0.8))
	# grout lines (the walkway row has its own offset joints)
	var gc := _c(ctx, "env_grout", 0.75)
	for i in range(1, nx):
		ci.draw_line(Vector2(i * T, 0), Vector2(i * T, (ny - 1) * T), gc, 1.2)
	for j in range(1, ny):
		ci.draw_line(Vector2(0, j * T), Vector2(W, j * T), gc, 1.2)
	# the center inlay (A01 medallion): a quiet square kawung motif, deliberately not a ring,
	# so it can never be mistaken for the pounce circle or the Old Hag's circle
	var c := Vector2(W / 2.0, D / 2.0)
	var s := T * 1.4
	var ink := _c(ctx, "env_inlay", 0.22)
	ci.draw_polyline(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0), c + Vector2(0, -s)]), ink, 2.0)
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2.0 + PI / 4.0)
		var pts := PackedVector2Array()
		for m in 13:
			var th := TAU * m / 12.0
			pts.append(c + d * s * 0.42 + d * cos(th) * s * 0.3 + d.orthogonal() * sin(th) * s * 0.14)
		ci.draw_polyline(pts, ink, 1.6)
	# the edge lip, where the floor meets walls and the drop
	ci.draw_rect(whole, _c(ctx, "env_floor_hi", 0.7), false, 2.0)


## Ground-space walls follow every exposed tile edge, including interior courtyards.
func _paint_mask(ci: CanvasItem, ctx: Dictionary, ar: Arena) -> void:
	if ar.central_block:
		# The ring surrounds a solid masonry block. Its cap occupies exactly the
		# missing tiles, leaving the same inner rim the player collides with.
		var cells := Vector2i(ar.size / ar.tile)
		for y in cells.y:
			for x in cells.x:
				if not ar.floor_cells.has(Vector2i(x, y)):
					var cap := Rect2(Vector2(x, y) * ar.tile, Vector2.ONE * ar.tile)
					ci.draw_rect(cap, _c(ctx, "env_wall_dark"))
					ci.draw_rect(cap.grow(-2), _c(ctx, "env_trim", 0.4), false, 2.0)
	for cell: Vector2i in ar.floor_cells:
		var rect := Rect2(Vector2(cell) * ar.tile, Vector2.ONE * ar.tile)
		ci.draw_rect(rect, _c(ctx, "env_floor"))
		ci.draw_rect(rect, _c(ctx, "env_grout", 0.5), false, 1.0)
		if ar.treads:
			for fraction in [0.33, 0.67]:
				var start := rect.position + Vector2(0, fraction * ar.tile)
				ci.draw_line(start, start + Vector2.RIGHT * ar.tile, _c(ctx, "env_inlay", 0.45), 2.0)
	for edge in ar.outline:
		ci.draw_line(edge.a, edge.b, _c(ctx, "env_cliff"), 6.0)
		var inset: Vector2 = edge.n * 2.0
		ci.draw_line(edge.a - inset, edge.b - inset, _c(ctx, "env_wall_top"), 2.0)


## Soft light under a lamppost (ground space). Barely there: lamps are decoration.
func _paint_lamp_pool(ci: CanvasItem, ctx: Dictionary) -> void:
	var p: Dictionary = ctx.prop
	ci.draw_circle(Vector2(p.x, p.y), 46.0, _c(ctx, "env_lamp", POOL_ALPHA))


## The island under the arena, and the drop on every edge that faces the camera (screen space).
func _paint_island(ci: CanvasItem, ctx: Dictionary) -> void:
	var v: ViewProjection = ctx.view
	var ar: Arena = ctx.arena
	if not ar.floor_cells.is_empty():
		if v.mode != "top":
			var drop := Vector2.DOWN * DROP * v.hs
			for edge in ar.outline:
				if is_near(v, edge.n):
					var a := v.ground(edge.a)
					var b := v.ground(edge.b)
					ci.draw_colored_polygon(PackedVector2Array([a, b, b + drop, a + drop]), _c(ctx, "env_cliff"))
		return
	var W := ar.size.x
	var D := ar.size.y
	var g := WALL_T
	var corners := [Vector2(-g, -g), Vector2(W + g, -g), Vector2(W + g, D + g), Vector2(-g, D + g)]
	# the island's top, a little wider than the floor: it carries the walls
	var top := PackedVector2Array()
	for q in corners:
		top.append(v.ground(q))
	ci.draw_colored_polygon(top, _c(ctx, "env_cliff"))
	var depth := DROP * v.hs
	if v.mode == "top":
		return
	var mid := v.ground(Vector2(W / 2.0, D / 2.0))
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var sa := v.ground(a)
		var sb := v.ground(b)
		var n := (sb - sa).orthogonal()
		if n.dot((sa + sb) / 2.0 - mid) < 0.0:
			n = -n
		if n.y <= 0.01:
			continue
		var dn := Vector2(0, depth)
		ci.draw_colored_polygon(PackedVector2Array([sa, sb, sb + dn, sa + dn]), _c(ctx, "env_cliff"))
		# strata, and the lower half falling into shadow
		for k in 3:
			var f := 0.25 + 0.22 * k
			ci.draw_line(sa + dn * f, sb + dn * f, _c(ctx, "env_far", 0.5), 1.0)
		ci.draw_colored_polygon(PackedVector2Array([sa + dn * 0.55, sb + dn * 0.55, sb + dn, sa + dn]), _c(ctx, "shadow", 0.45))
		# the lip: the floor edge catches a little light, so it separates from the drop
		ci.draw_line(sa, sb, _c(ctx, "env_wall_top", 0.6), 1.5)


## The non-walkable dream-logic backdrop (screen space): a corridor of identical doorways, an
## unending staircase and a street of the same house, repeating. Low contrast, slight parallax.
func _paint_backdrop(ci: CanvasItem, ctx: Dictionary) -> void:
	var rect: Rect2 = ctx.rect
	var v = ctx.get("view")
	var cam: Vector2 = v.cam if v != null else Vector2.ZERO
	var cell: Vector2 = BACKDROP_CELL * float(ctx.get("zoom", 1.0))
	var off := Vector2(fposmod(cam.x * PARALLAX, cell.x), fposmod(cam.y * PARALLAX, cell.y))
	var ink := _c(ctx, "env_far", BACKDROP_ALPHA)
	var glow := _c(ctx, "env_lamp", BACKDROP_ALPHA * 0.25)
	var cols := ceili(rect.size.x / cell.x) + 2
	var rows := ceili(rect.size.y / cell.y) + 2
	for j in rows:
		for i in cols:
			var o := rect.position + Vector2((i - 1) * cell.x + off.x + (cell.x * 0.5 if j % 2 else 0.0), (j - 1) * cell.y + off.y)
			match posmod(i + j * 2, 3):
				0:
					_corridor(ci, o, cell, ink)
				1:
					_staircase(ci, o, cell, ink)
				_:
					_street(ci, o, cell, ink, glow)


## The endless corridor: the same doorway, again and again, shrinking toward a vanishing point.
static func _corridor(ci: CanvasItem, o: Vector2, cell: Vector2, ink: Color) -> void:
	var vp := o + Vector2(cell.x * 0.5, cell.y * 0.42)
	var w := cell.x * 0.62
	var h := cell.y * 0.78
	for k in 6:
		var s := pow(0.66, k)
		var bl := vp + Vector2(-w / 2.0, h * 0.55) * s
		var br := vp + Vector2(w / 2.0, h * 0.55) * s
		var top := h * s
		ci.draw_polyline(PackedVector2Array([bl, bl - Vector2(0, top * 0.7), vp - Vector2(0, top * 0.45), br - Vector2(0, top * 0.7), br]), ink, 1.5)
	ci.draw_line(vp + Vector2(-w / 2.0, cell.y * 0.43), vp, ink, 1.0)
	ci.draw_line(vp + Vector2(w / 2.0, cell.y * 0.43), vp, ink, 1.0)


## The unending staircase: flights that turn back on themselves and keep climbing.
static func _staircase(ci: CanvasItem, o: Vector2, cell: Vector2, ink: Color) -> void:
	var p := o + Vector2(cell.x * 0.2, cell.y * 0.92)
	var dir := 1.0
	var step := Vector2(cell.x * 0.06, cell.y * 0.045)
	for flight in 4:
		var pts := PackedVector2Array([p])
		for s in 8:
			p += Vector2(0, -step.y)
			pts.append(p)
			p += Vector2(step.x * dir, 0)
			pts.append(p)
		ci.draw_polyline(pts, Color(ink, ink.a * (1.0 - flight * 0.2)), 1.5)
		dir = -dir


## The repeating street: one house, copied down the road.
static func _street(ci: CanvasItem, o: Vector2, cell: Vector2, ink: Color, glow: Color) -> void:
	var base := o + Vector2(cell.x * 0.08, cell.y * 0.86)
	for k in 4:
		var s := pow(0.8, k)
		var w := cell.x * 0.2 * s
		var h := cell.y * 0.32 * s
		var at := base + Vector2(k * cell.x * 0.24, -k * cell.y * 0.06)
		ci.draw_polyline(PackedVector2Array([at, at + Vector2(0, -h), at + Vector2(w / 2.0, -h * 1.45), at + Vector2(w, -h), at + Vector2(w, 0), at]), ink, 1.4)
		ci.draw_rect(Rect2(at + Vector2(w * 0.2, -h * 0.72), Vector2(w * 0.18, h * 0.2)), glow)
		ci.draw_rect(Rect2(at + Vector2(w * 0.62, -h * 0.72), Vector2(w * 0.18, h * 0.2)), glow)


## A far wall module (B01..B04): a stone block with its details on the face toward the arena.
func _paint_wall(ci: CanvasItem, ctx: Dictionary) -> void:
	var seg: Dictionary = ctx.seg
	var a: Vector2 = seg.a
	var b: Vector2 = seg.b
	var n: Vector2 = seg.n
	var h := WALL_H
	box(ci, ctx, [a, b, b + n * WALL_T, a + n * WALL_T], 0.0, h, "env_wall_top", "env_wall", "env_trim")
	var v: ViewProjection = ctx.view
	if v.dir_to_screen(-n).y <= 0.01:
		return # the inner face isn't visible from here: only the top shows
	# cornice and a plinth
	_face_quad(ci, ctx, a, b, 0.0, 1.0, h - 5.0, h, "env_wall_top", 0.8)
	_face_quad(ci, ctx, a, b, 0.0, 1.0, 0.0, 4.0, "env_trim", 0.8)
	match seg.kind:
		"B01":
			# corridor wall: a door between two pilasters, a small sconce
			_face_quad(ci, ctx, a, b, 0.02, 0.07, 0.0, h - 5.0, "env_trim", 0.7)
			_face_quad(ci, ctx, a, b, 0.93, 0.98, 0.0, h - 5.0, "env_trim", 0.7)
			_face_arch(ci, ctx, a, b, 0.36, 0.64, 40.0, "env_wall_dark")
			_face_arch(ci, ctx, a, b, 0.39, 0.61, 36.0, "env_wood", 0.9)
			ci.draw_line(_fp(ctx, a, b, 0.5, 0.0), _fp(ctx, a, b, 0.5, 30.0), _c(ctx, "env_wall_dark", 0.8), 1.0)
			ci.draw_circle(_fp(ctx, a, b, 0.2, 38.0), 2.6 * v.hs, _c(ctx, "env_metal"))
			ci.draw_circle(_fp(ctx, a, b, 0.2, 38.0), 1.6 * v.hs, _c(ctx, "env_lamp", LAMP_ALPHA))
		"B02":
			# window wall: two tall windows, dimly lit from inside
			for u in [0.18, 0.6]:
				_face_quad(ci, ctx, a, b, u, u + 0.22, 20.0, 50.0, "env_wall_dark")
				_face_quad(ci, ctx, a, b, u + 0.02, u + 0.2, 22.0, 48.0, "env_lamp", WINDOW_ALPHA)
				ci.draw_line(_fp(ctx, a, b, u + 0.11, 20.0), _fp(ctx, a, b, u + 0.11, 50.0), _c(ctx, "env_wall_dark"), 1.5)
				ci.draw_line(_fp(ctx, a, b, u, 35.0), _fp(ctx, a, b, u + 0.22, 35.0), _c(ctx, "env_wall_dark"), 1.5)
		"B03":
			# open arcade: two arches you can see straight through
			_face_arch(ci, ctx, a, b, 0.08, 0.46, 50.0, "env_wall_dark")
			_face_arch(ci, ctx, a, b, 0.54, 0.92, 50.0, "env_wall_dark")
		"B04":
			# the gate: a tall arch with iron bars (Phobetor comes through here)
			_face_arch(ci, ctx, a, b, 0.14, 0.86, 58.0, "env_wall_dark")
			for k in 9:
				var u := 0.2 + k * 0.075
				ci.draw_line(_fp(ctx, a, b, u, 0.0), _fp(ctx, a, b, u, 46.0 + 8.0 * sin(PI * (u - 0.14) / 0.72)), _c(ctx, "env_wall_top", 0.75), 1.6)
			ci.draw_line(_fp(ctx, a, b, 0.17, 24.0), _fp(ctx, a, b, 0.83, 24.0), _c(ctx, "env_wall_top", 0.75), 1.6)


## A near edge: a low balustrade so nothing in play hides behind it.
func _paint_rail(ci: CanvasItem, ctx: Dictionary) -> void:
	var seg: Dictionary = ctx.seg
	var a: Vector2 = seg.a
	var b: Vector2 = seg.b
	var n: Vector2 = seg.n
	box(ci, ctx, [a, b, b + n * 6.0, a + n * 6.0], 0.0, RAIL_H, "env_wall_top", "env_wall", "env_trim")
	var len := a.distance_to(b)
	var posts := maxi(2, floori(len / 60.0))
	for k in posts + 1:
		var q := a.lerp(b, float(k) / posts) + n * 3.0
		box(ci, ctx, [q + Vector2(-3, -3), q + Vector2(3, -3), q + Vector2(3, 3), q + Vector2(-3, 3)], 0.0, RAIL_H + 4.0, "env_wall_top", "env_wall", "env_trim")


## Bench: a wooden seat on an iron frame, backrest on the far long side.
func _paint_bench(ci: CanvasItem, ctx: Dictionary) -> void:
	var p: Dictionary = ctx.prop
	var r := Arena.rect_of(p)
	var long_x := r.size.x >= r.size.y
	for c in [r.position + Vector2(3, 3), r.end - Vector2(3, 3)]:
		box(ci, ctx, [c + Vector2(-2, -2), c + Vector2(2, -2), c + Vector2(2, 2), c + Vector2(-2, 2)], 0.0, 6.0, "env_metal", "env_metal", "env_metal")
	box(ci, ctx, footprint(p), 6.0, 9.0, "env_wood", "env_metal", "env_metal")
	var back: Array
	if long_x:
		back = [r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + 3), Vector2(r.position.x, r.position.y + 3)]
	else:
		back = [r.position, Vector2(r.position.x + 3, r.position.y), Vector2(r.position.x + 3, r.end.y), Vector2(r.position.x, r.end.y)]
	box(ci, ctx, back, 9.0, p.h + 4.0, "env_wood", "env_wood", "env_metal")


## Lamppost: an iron pole and a lantern. Dim on purpose (bible: decorative lamps never outshine
## threats, the player or interactables).
func _paint_lamppost(ci: CanvasItem, ctx: Dictionary) -> void:
	var p: Dictionary = ctx.prop
	var v: ViewProjection = ctx.view
	var c := Vector2(p.x, p.y)
	box(ci, ctx, footprint(p), 0.0, 5.0, "env_trim", "env_metal", "env_metal")
	ci.draw_line(v.point(c, 5.0), v.point(c, p.h - 10.0), _c(ctx, "env_metal"), 3.0 * ctx.get("zoom", 1.0))
	var top := v.point(c, p.h - 5.0)
	var s: float = 5.0 * ctx.get("zoom", 1.0)
	ci.draw_circle(top, s * 2.6, _c(ctx, "env_lamp", 0.08))
	ci.draw_rect(Rect2(top - Vector2(s, s * 1.2), Vector2(s * 2.0, s * 2.4)), _c(ctx, "env_metal"))
	ci.draw_rect(Rect2(top - Vector2(s * 0.6, s * 0.8), Vector2(s * 1.2, s * 1.6)), _c(ctx, "env_lamp", LAMP_ALPHA))
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-s * 1.3, -s * 1.2), top + Vector2(s * 1.3, -s * 1.2), top + Vector2(0, -s * 2.2)]), _c(ctx, "env_metal"))


## Flower box: a stone planter with lavender blooms.
func _paint_flower_box(ci: CanvasItem, ctx: Dictionary) -> void:
	var p: Dictionary = ctx.prop
	var v: ViewProjection = ctx.view
	box(ci, ctx, footprint(p), 0.0, 11.0, "env_floor_lo", "env_wall", "env_trim")
	var r := Arena.rect_of(p)
	var z: float = ctx.get("zoom", 1.0)
	for k in 7:
		var u := (k + 0.5) / 7.0
		var q := Vector2(lerpf(r.position.x + 4, r.end.x - 4, u), lerpf(r.position.y + 4, r.end.y - 4, fposmod(u * 2.3, 1.0)))
		if r.size.y > r.size.x:
			q = Vector2(lerpf(r.position.x + 4, r.end.x - 4, fposmod(u * 2.3, 1.0)), lerpf(r.position.y + 4, r.end.y - 4, u))
		ci.draw_circle(v.point(q, 14.0), 3.4 * z, _c(ctx, "env_leaf"))
		ci.draw_circle(v.point(q, 17.0), 2.4 * z, _c(ctx, "env_flower"))


## Notice board: two posts and a board with pinned notes. Tall: it fades if it hides the Sleeper.
func _paint_notice_board(ci: CanvasItem, ctx: Dictionary) -> void:
	var p: Dictionary = ctx.prop
	var r := Arena.rect_of(p)
	var along_y := r.size.y > r.size.x
	var a := Vector2(p.x, r.position.y) if along_y else Vector2(r.position.x, p.y)
	var b := Vector2(p.x, r.end.y) if along_y else Vector2(r.end.x, p.y)
	for q in [a.lerp(b, 0.1), a.lerp(b, 0.9)]:
		box(ci, ctx, [q + Vector2(-2, -2), q + Vector2(2, -2), q + Vector2(2, 2), q + Vector2(-2, 2)], 0.0, p.h, "env_wood", "env_wood", "env_metal")
	var th := Vector2(3, 0) if along_y else Vector2(0, 3)
	box(ci, ctx, [a - th, b - th, b + th, a + th], 16.0, p.h - 2.0, "env_wood", "env_wood", "env_wood")
	# notes on the face that's turned toward the camera
	var v: ViewProjection = ctx.view
	var n := Vector2(1, 0) if along_y else Vector2(0, 1)
	if v.dir_to_screen(n).y < 0.0:
		n = -n
	var fa := a + n * 3.5
	var fb := b + n * 3.5
	for k in 3:
		var u0 := 0.15 + k * 0.25
		_face_quad(ci, ctx, fa, fb, u0, u0 + 0.18, 22.0 + (k % 2) * 4.0, 34.0 + (k % 2) * 4.0, "env_paper", 0.7)
