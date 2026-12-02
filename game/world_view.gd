## Draws the World each frame through the camera (ViewProjection).
## Two passes:
##   ground   floor, zones, hazards, telegraphs, rings and every contact shadow, drawn with the
##            ground transform, so circles become the right ellipses and match collision exactly
##   upright  characters, projectiles and props, standing on their projected feet and
##            depth-sorted by feet (lower on screen = nearer = drawn later)
## Characters go through the Art layer; status markers through Glyphs.
class_name WorldView
extends Node2D

const ZONE_ROLE := {"rain": "fx_water", "ice": "fx_ice", "light": "fx_light"}
const GRID := 48.0
const MARKER := 11.0

var world: World
var view := ViewProjection.new()
var art := Art.new()
## Render-only randomness (shake, crack jitter). Never touches the sim's seeded RNG.
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


## Called once per frame by the main scene.
func refresh() -> void:
	var sh := 10.0 * world.shake if world.shake > 0.0 else 0.0
	position = Vector2(rng.randf_range(-4, 4) * sh, rng.randf_range(-4, 4) * sh) if sh > 0.0 else Vector2.ZERO
	queue_redraw()


static func _a(c: Color, k: float) -> Color:
	return Color(c, c.a * clampf(k, 0.0, 1.0))


func _dashed_circle(c: Vector2, r: float, dash: float, col: Color, width := 2.0) -> void:
	var n := maxi(6, floori(TAU * r / (dash * 2.0)))
	var step := TAU / n
	for k in n:
		draw_arc(c, r, k * step, k * step + step / 2.0, 4, col, width)


func _draw() -> void:
	var w := world
	if w == null:
		return
	var v := view
	var t := Time.get_ticks_msec() / 1000.0
	var W := w.W
	var FL := w.FL
	var P := w.P

	draw_rect(Rect2(-40, -40, W + 80, w.H + 80), ArtPalette.c("backdrop"))
	_draw_slab(W, FL)

	# ---------------- ground pass ----------------
	draw_set_transform_matrix(v.ground_xform())
	draw_rect(Rect2(0, 0, W, FL), ArtPalette.c("floor"))
	var gl := ArtPalette.c("floor_line", 0.09)
	var x := GRID
	while x < W:
		draw_line(Vector2(x, 0), Vector2(x, FL), gl, 1.0)
		x += GRID
	var y := GRID
	while y < FL:
		draw_line(Vector2(0, y), Vector2(W, y), gl, 1.0)
		y += GRID
	draw_rect(Rect2(0, 0, W, FL), ArtPalette.c("floor_line", 0.35), false, 2.0)

	for z in w.zones:
		draw_circle(Vector2(z.x, z.y), z.r, ArtPalette.c(ZONE_ROLE[z.type], minf(1.0, z.t / z.max + 0.3) * 0.3))
	for h in w.haz:
		match h.type:
			"tooth":
				draw_colored_polygon(PackedVector2Array([Vector2(h.x, h.y - 5), Vector2(h.x + 3.5, h.y), Vector2(h.x, h.y + 5), Vector2(h.x - 3.5, h.y)]), ArtPalette.c("fx_ivory"))
			"foot":
				draw_circle(Vector2(h.x, h.y), h.r * 0.25, ArtPalette.c("fx_light", 0.5 + 0.4 * sin(t * 30.0)))
				draw_arc(Vector2(h.x, h.y), h.r, 0, TAU, 32, ArtPalette.c("threat", 0.5), 2.0)
			"whirl":
				var r := 20.0
				while r < h.r:
					draw_arc(Vector2(h.x, h.y), r, t * 3.0 + r, t * 3.0 + r + 4.0, 16, ArtPalette.c("fx_water"), 2.5)
					r += 20.0
			"crack":
				var pts := PackedVector2Array()
				for j in h.pts.size():
					var q: Vector2 = h.pts[j]
					pts.append(q if j == 0 else q + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)))
				if pts.size() > 1:
					draw_polyline(pts, ArtPalette.c("fx_ice", clampf(h.t / 2.0, 0.0, 1.0)), 2.0)
	if w.refl != null:
		_dashed_circle(w.refl, 14.0, 4.0, ArtPalette.c("fx_door"))
	for l in w.lines:
		draw_line(Vector2(l.x1, l.y1), Vector2(l.x2, l.y2), _a(l.col, l.t / 0.4), 3.0)
	for p in w.pianos:
		_dashed_circle(Vector2(p.x, p.y), p.r, 5.0, ArtPalette.c("threat", 0.8))
	# telegraphs live on the ground, where they'll hit
	for e: SimEnemy in w.enemies:
		if e.ban > 0.0:
			continue
		if e.type == "charger" and e.st == "wind":
			draw_line(Vector2(e.x, e.y), Vector2(e.x, e.y) + Vector2(e.lx, e.ly) * 150.0, ArtPalette.c("threat", 0.35), e.r * 1.6)
	# contact shadows = the collision circle on the ground
	var sh := ArtPalette.c("shadow", 0.5)
	for e: SimEnemy in w.enemies:
		if e.ban <= 0.0:
			draw_circle(Vector2(e.x, e.y), e.r, ArtPalette.c("shadow", 0.3) if e.air > 0.0 else sh)
	for a in w.allies:
		draw_circle(Vector2(a.x, a.y), 6.0 if a.type == "fairy" else (24.0 if a.type == "giant" else 11.0), ArtPalette.c("shadow", 0.35))
	draw_circle(Vector2(P.x, P.y), P.r, ArtPalette.c("shadow", 0.5 * (0.4 if P.hidden > 0.0 else 1.0)))
	for q in w.eproj:
		draw_circle(Vector2(q.x, q.y), 4.0, ArtPalette.c("shadow", 0.3))
	for q in w.proj:
		draw_circle(Vector2(q.x, q.y), maxf(2.5, q.r * 0.8), ArtPalette.c("shadow", 0.25))
	if P.shield > 0:
		draw_arc(Vector2(P.x, P.y), P.r + 6.0, 0, TAU, 40, ArtPalette.c("lucid"), 2.0)
	for r in w.rings:
		var k: float = 1.0 - r.t / 0.35
		draw_arc(Vector2(r.x, r.y), r.r * (0.4 + 0.6 * k), 0, TAU, 48, _a(r.col, 1.0 - k), 4.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)

	# ---------------- upright pass, sorted by feet ----------------
	var items: Array = []
	for e: SimEnemy in w.enemies:
		if e.ban <= 0.0:
			items.append([v.ground(Vector2(e.x, e.y)).y, _draw_enemy.bind(e, P, t)])
	for a in w.allies:
		items.append([v.ground(Vector2(a.x, a.y)).y, _draw_ally.bind(a, t)])
	for o in w.orbs:
		items.append([v.ground(Vector2(o.x, o.y)).y, _draw_orb.bind(o, t)])
	for d in w.doors:
		items.append([v.ground(Vector2(d.x, d.y)).y, _draw_door.bind(d)])
	for p in w.pianos:
		items.append([v.ground(Vector2(p.x, p.y)).y, _draw_piano.bind(p)])
	for q in w.eproj:
		items.append([v.ground(Vector2(q.x, q.y)).y, _draw_eproj.bind(q)])
	for q in w.proj:
		items.append([v.ground(Vector2(q.x, q.y)).y, _draw_proj.bind(q, t)])
	items.append([v.ground(Vector2(P.x, P.y)).y, _draw_sleeper.bind(P, t)])
	items.sort_custom(func(i, j): return i[0] < j[0])
	for it in items:
		it[1].call()

	for p in w.parts:
		draw_rect(Rect2(v.point(Vector2(p.x, p.y), 6.0) - Vector2(2, 2), Vector2(4, 4)), _a(p.col, p.t * 2.0))
	var font := Palette.font(700)
	for p in w.pops:
		var size := 22 if p.big else 13
		var tw := font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := v.point(Vector2(p.x, p.y), p.get("rise", 0.0) / v.hs) if not p.big else Vector2(W / 2.0, FL * 0.3 - p.get("rise", 0.0))
		draw_string(font, Vector2(at.x - tw / 2.0, at.y + size * 0.15), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _a(p.col, p.t * 2.0))
	_draw_offscreen(W, FL, t)


## The arena's near edges get a little thickness in the three-quarter views, for depth.
func _draw_slab(W: float, FL: float) -> void:
	if view.mode == "top":
		return
	var c := [Vector2(0, 0), Vector2(W, 0), Vector2(W, FL), Vector2(0, FL)]
	var depth := 12.0 * view.hs
	for i in 4:
		var a := view.ground(c[i])
		var b := view.ground(c[(i + 1) % 4])
		var mid := view.ground(Vector2(W / 2.0, FL / 2.0))
		var n := (b - a).orthogonal()
		if n.dot((a + b) / 2.0 - mid) < 0.0:
			n = -n
		if n.y > 0.01:
			draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(0, depth), a + Vector2(0, depth)]), ArtPalette.c("backdrop_deep"))


func _pose(kind: String, at: Vector2, h: float, dir: Vector2, anim: String, t: float) -> Dictionary:
	return {"kind": kind, "feet": view.ground(at), "lift": h * view.hs, "dir": view.dir_to_screen(dir), "anim": anim,
		"t": t, "s": 1.0, "hs": view.hs}


func _draw_sleeper(P: SimPlayer, t: float) -> void:
	if P.inv > 0.0 and sin(t * 40.0) > 0.0:
		return
	var anim := "dash" if P.dt > 0.0 else ("hit" if P.inv > 0.4 else ("run" if world.slow == false and Vector2(P.fx, P.fy) != Vector2.ZERO else "idle"))
	var pose := _pose("sleeper", Vector2(P.x, P.y), 0.0, Vector2(P.fx, P.fy), anim, t)
	pose.alpha = 0.35 if P.hidden > 0.0 else 1.0
	pose.hit = anim == "hit" and sin(t * 30.0) > 0.0
	art.draw(self, pose)


func _draw_enemy(e: SimEnemy, P: SimPlayer, t: float) -> void:
	var lift := 14.0 if e.air > 0.0 else 0.0
	var to_p := Vector2(P.x - e.x, P.y - e.y).normalized()
	var anim := "hit" if e.flash > 0.0 else ("windup" if e.st == "wind" else ("dash" if e.st == "dash" else "run"))
	if e.type == "starer" and e.cd < 0.5:
		anim = "cast"
	var pose := _pose(e.type, Vector2(e.x, e.y), lift, to_p, anim, t)
	var blink := (e.type == "snorer" and e.life < 2.0 and sin(t * 20.0) > 0.0)
	pose.hit = e.flash > 0.0 or blink
	pose.frozen = e.fr > 0.0
	art.draw(self, pose)
	var head := (pose.feet as Vector2) - Vector2(0, Art.top(e.type, pose))
	if e.type == "shusher" and e.sh > 0.0:
		draw_arc(head + Vector2(0, -4), 7.0, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, e.sh), 20, ArtPalette.c("fx_shush"), 3.0)
	var st := Glyphs.of_enemy(e)
	for i in st.size():
		var c := head + Vector2((i - (st.size() - 1) / 2.0) * (MARKER + 3.0), -MARKER / 2.0 - 4.0)
		Glyphs.draw(self, st[i], c, MARKER, ArtPalette.c("fx_text"), ArtPalette.c("shadow"))
	if e.hp < e.max_hp:
		var by: float = (pose.feet as Vector2).y + e.r * view.gy + 3.0
		var bx: float = (pose.feet as Vector2).x - 12.0
		draw_rect(Rect2(bx, by, 24, 3), ArtPalette.c("shadow", 0.7))
		draw_rect(Rect2(bx, by, 24 * maxf(0.0, e.hp) / e.max_hp, 3), ArtPalette.c("fx_text"))


func _draw_ally(a: Dictionary, t: float) -> void:
	var at := Vector2(a.x, a.y)
	match a.type:
		"decoy":
			var pose := _pose("sleeper", at, 0.0, Vector2.RIGHT, "run", t)
			pose.alpha = 0.45
			art.draw(self, pose)
		"fairy":
			var c := view.point(at, 22.0 + sin(t * 6.0) * 3.0)
			draw_circle(c, 4.0, ArtPalette.c("fx_light"))
			draw_circle(c, 10.0 + sin(t * 12.0) * 2.0, ArtPalette.c("fx_light", 0.3))
		_:
			# Pursuit's shadow and the giant: a dragged, stretched shadow figure
			var k := 2.2 if a.type == "giant" else 1.0
			var f := view.ground(at)
			var hh := 28.0 * k * view.hs
			var body := PackedVector2Array([f + Vector2(-8 * k, 0), f + Vector2(8 * k, 0), f + Vector2(5 * k, -hh), f + Vector2(-5 * k, -hh)])
			draw_colored_polygon(body, ArtPalette.c("fx_shadow", 0.9))
			draw_circle(f + Vector2(0, -hh - 4 * k), 5.0 * k, ArtPalette.c("fx_shadow", 0.9))
			draw_circle(f + Vector2(-2 * k, -hh - 4 * k), 1.2 * k, ArtPalette.c("enemy_glint"))
			draw_circle(f + Vector2(2 * k, -hh - 4 * k), 1.2 * k, ArtPalette.c("enemy_glint"))


func _draw_orb(o: Dictionary, t: float) -> void:
	var c := view.point(Vector2(o.x, o.y), 12.0)
	if o.kind == "moth":
		var f := 1.0 + sin(t * 30.0) * 0.35
		var col := ArtPalette.c("fx_light") if o.lit else ArtPalette.c("fx_ivory")
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(-6 * f, -4), c + Vector2(-4 * f, 3)]), col)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(6 * f, -4), c + Vector2(4 * f, 3)]), col)
	else:
		draw_rect(Rect2(c.x - 3, c.y - 4, 6, 8), ArtPalette.c("fx_ivory"))


func _draw_door(d: Dictionary) -> void:
	var f := view.ground(Vector2(d.x, d.y))
	var hh := 30.0 * view.hs
	draw_rect(Rect2(f.x - 10, f.y - hh, 20, hh), ArtPalette.c("fx_door", clampf(d.t / 0.6, 0.0, 1.0)), false, 3.0)


func _draw_piano(p: Dictionary) -> void:
	var k: float = p.t / p.max
	var f := view.point(Vector2(p.x, p.y), 14.0 + k * 140.0)
	var hh := 24.0 * view.hs
	var r := Rect2(f.x - 18, f.y - hh, 36, hh)
	draw_rect(r, ArtPalette.c("enemy_body"))
	draw_rect(r, ArtPalette.c("fx_stone"), false, 2.0)


func _draw_eproj(q: Dictionary) -> void:
	var c := view.point(Vector2(q.x, q.y), 10.0)
	draw_circle(c, 6.0, ArtPalette.c("threat"))
	draw_circle(c, 2.5, ArtPalette.c("enemy_glint"))


func _draw_proj(p: Dictionary, t: float) -> void:
	var c := view.point(Vector2(p.x, p.y), 8.0)
	if p.get("kind", "") == "moth":
		var f := 1.0 + sin(t * 30.0) * 0.35
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(-5 * f, -3), c + Vector2(-3 * f, 2)]), p.col)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(5 * f, -3), c + Vector2(3 * f, 2)]), p.col)
	else:
		draw_circle(c, p.r, p.col)


## Enemies outside the visible part of the arena get a marker at the screen edge.
func _draw_offscreen(W: float, FL: float, t: float) -> void:
	if view.mode == "top":
		return
	var vr := Rect2(0, 0, W, FL)
	for e: SimEnemy in world.enemies:
		if e.ban > 0.0 or e.dead:
			continue
		var p := view.ground(Vector2(e.x, e.y)) + position
		if vr.grow(-4).has_point(p):
			continue
		var c := Vector2(clampf(p.x, 14.0, W - 14.0), clampf(p.y, 14.0, FL - 10.0)) - position
		var d := (p - position - c).normalized()
		if d == Vector2.ZERO:
			d = Vector2.UP
		var n := d.orthogonal()
		var tip := c + d * 7.0
		draw_colored_polygon(PackedVector2Array([tip, c - d * 4.0 + n * 6.0, c - d * 4.0 - n * 6.0]), ArtPalette.c("threat", 0.75 + 0.25 * sin(t * 6.0)))
