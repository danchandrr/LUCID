## Draws the World each frame: a port of WorldRenderer.ts (itself the reference build's draw()).
## Characters go through the Art layer; effects and status markers are drawn here.
class_name WorldView
extends Node2D

const ZONE_COL := {"rain": Color("#5f8fff"), "ice": Color("#dff6ff"), "light": Color("#fff3b0")}

var world: World
var art := Art.new()
var stars: Array = []
## Render-only randomness (shake, crack jitter). Never touches the sim's seeded RNG.
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	for k in 70:
		stars.append({"x": rng.randf(), "y": rng.randf(), "r": rng.randf_range(0.6, 2.2), "s": rng.randf_range(0.2, 1.0)})


## Called once per frame by the main scene.
func refresh() -> void:
	var sh := 10.0 * world.shake if world.shake > 0.0 else 0.0
	position = Vector2(rng.randf_range(-4, 4) * sh, rng.randf_range(-4, 4) * sh) if sh > 0.0 else Vector2.ZERO
	queue_redraw()


static func _a(c: Color, k: float) -> Color:
	return Color(c, c.a * clampf(k, 0.0, 1.0))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		var ang := TAU * k / 16.0
		pts.append(c + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, col)


func _dashed_circle(c: Vector2, r: float, dash: float, col: Color, width := 2.0) -> void:
	var n := maxi(6, floori(TAU * r / (dash * 2.0)))
	var step := TAU / n
	for k in n:
		draw_arc(c, r, k * step, k * step + step / 2.0, 4, col, width)


func _draw() -> void:
	var w := world
	if w == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var W := w.W
	var H := w.H
	var FL := w.FL
	var P := w.P

	# sky
	draw_polygon(PackedVector2Array([Vector2(-20, -20), Vector2(W + 20, -20), Vector2(W + 20, H + 20), Vector2(-20, H + 20)]),
		PackedColorArray([Color("#1b1540"), Color("#1b1540"), Color("#0f0b22"), Color("#0f0b22")]))
	for s in stars:
		draw_circle(Vector2(s.x * W, fmod(s.y * FL + t * 6.0 * s.s, FL)), s.r, Color("#cfc4ff", 0.25 + 0.25 * sin(t * s.s + s.x * 9.0)))
	draw_rect(Rect2(-20, FL, W + 40, H), Color("#0c0920"))
	draw_line(Vector2(0, FL), Vector2(W, FL), Color("#352d63"), 2.0)

	for z in w.zones:
		draw_circle(Vector2(z.x, z.y), z.r, _a(ZONE_COL[z.type], minf(1.0, z.t / z.max + 0.3) * 0.33))

	for h in w.haz:
		match h.type:
			"tooth":
				draw_rect(Rect2(h.x - 3, h.y - 4, 6, 8), Color("#f5f1e6"))
			"foot":
				_ellipse(Vector2(h.x, h.y), 5, 8, Color("#ffb36b", 0.6 + 0.4 * sin(t * 30.0)))
			"whirl":
				var r := 20.0
				while r < h.r:
					draw_arc(Vector2(h.x, h.y), r, t * 3.0 + r, t * 3.0 + r + 4.0, 16, Color("#5f8fff"), 2.0)
					r += 20.0
			"crack":
				var pts := PackedVector2Array()
				for j in h.pts.size():
					var q: Vector2 = h.pts[j]
					pts.append(q if j == 0 else q + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)))
				if pts.size() > 1:
					draw_polyline(pts, Color("#dff6ff", clampf(h.t / 2.0, 0.0, 1.0)), 2.0)

	if w.refl != null:
		_dashed_circle(w.refl, 14.0, 4.0, Color("#cfd8ff"))
	for d in w.doors:
		draw_rect(Rect2(d.x - 10, d.y - 16, 20, 30), Color("#cfd8ff", clampf(d.t / 0.6, 0.0, 1.0)), false, 3.0)
	for l in w.lines:
		draw_line(Vector2(l.x1, l.y1), Vector2(l.x2, l.y2), _a(l.col, l.t / 0.4), 3.0)
	for p in w.pianos:
		_dashed_circle(Vector2(p.x, p.y), p.r, 5.0, Color("#e8e0ff"))
		var k: float = p.t / p.max
		var pr := Rect2(p.x - 18, p.y - 14 - k * 140.0, 36, 24)
		draw_rect(pr, Color("#2a2147"))
		draw_rect(pr, Color("#e8e0ff"), false, 2.0)

	for e: SimEnemy in w.enemies:
		_draw_enemy(e, P, t)

	for q in w.eproj:
		draw_circle(Vector2(q.x, q.y), 6.0, Color("#ffb36b"))
		draw_circle(Vector2(q.x, q.y), 2.5, Color.WHITE)
	for p in w.proj:
		if p.get("kind", "") == "moth":
			_ellipse(Vector2(p.x, p.y), 4.0 + sin(t * 30.0) * 2.0, 3.0, p.col)
		else:
			draw_circle(Vector2(p.x, p.y), p.r, p.col)
	for o in w.orbs:
		if o.kind == "moth":
			_ellipse(Vector2(o.x, o.y), 5.0 + sin(t * 30.0) * 2.0, 3.0, Color("#fff6c2") if o.lit else Color("#fff3b0"))
		else:
			draw_rect(Rect2(o.x - 3, o.y - 4, 6, 8), Color("#f5f1e6"))
	for a in w.allies:
		var ap := Vector2(a.x, a.y)
		match a.type:
			"shadow":
				draw_circle(ap, 11.0, Color(0, 0, 0, 0.67))
				draw_circle(ap + Vector2(-3, -2), 1.5, Color("#ff86b0"))
				draw_circle(ap + Vector2(3, -2), 1.5, Color("#ff86b0"))
			"giant":
				draw_circle(ap, 28.0, Color(0, 0, 0, 0.67))
				draw_circle(ap + Vector2(-8, -6), 3.0, Color("#ff86b0"))
				draw_circle(ap + Vector2(8, -6), 3.0, Color("#ff86b0"))
			"decoy":
				draw_circle(ap, 12.0, Color("#f5f1ff", 0.6))
			"fairy":
				draw_circle(ap, 5.0, Color("#fff6c2"))
				draw_circle(ap, 12.0 + sin(t * 12.0) * 3.0, Color("#fff6c2", 0.4))

	# the Sleeper
	if not (P.inv > 0.0 and sin(t * 40.0) > 0.0):
		var anim := "dash" if P.dt > 0.0 else ("hit" if P.inv > 0.4 else ("run" if w.slow == false and Vector2(P.fx, P.fy) != Vector2.ZERO else "idle"))
		art.draw(self, {"kind": "sleeper", "pos": Vector2(P.x, P.y), "dir": Vector2(P.fx, P.fy), "anim": anim,
			"t": t, "alpha": 0.35 if P.hidden > 0.0 else 1.0, "r": P.r})
	if P.shield > 0:
		draw_arc(Vector2(P.x, P.y), P.r + 6.0, 0, TAU, 40, Color("#bfe9ff"), 2.0)
	for r in w.rings:
		var k: float = 1.0 - r.t / 0.35
		draw_arc(Vector2(r.x, r.y), r.r * (0.4 + 0.6 * k), 0, TAU, 48, _a(r.col, 1.0 - k), 4.0)
	for p in w.parts:
		draw_rect(Rect2(p.x - 2, p.y - 2, 4, 4), _a(p.col, p.t * 2.0))

	# floating text
	var font := Palette.font(700)
	for p in w.pops:
		var size := 22 if p.big else 13
		var tw := font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, Vector2(p.x - tw / 2.0, p.y + size * 0.15), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _a(p.col, p.t * 2.0))


func _draw_enemy(e: SimEnemy, P: SimPlayer, t: float) -> void:
	if e.ban > 0.0:
		return
	var lift := 14.0 if e.air > 0.0 else 0.0
	if lift > 0.0:
		_ellipse(Vector2(e.x, e.y + e.r), e.r, 4.0, Color(0, 0, 0, 0.4))
	var ep := Vector2(e.x, e.y - lift)
	if e.type == "charger" and e.st == "wind":
		draw_line(ep, ep + Vector2(e.lx, e.ly) * 150.0, Color("#ff8a8a88"), e.r * 1.6)
	if e.type == "shusher" and e.sh > 0.0:
		draw_arc(ep, e.r + 6.0, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, e.sh), 24, Palette.SHUSH, 3.0)
	if e.expo > 0.0:
		draw_circle(ep, e.r + 7.0, Color("#fff3b055"))
	var blink := (e.type == "snorer" and e.life < 2.0 and sin(t * 20.0) > 0.0) or (e.type == "starer" and e.cd < 0.5 and sin(t * 25.0) > 0.0)
	var tint: Color = Color.WHITE if e.flash > 0.0 or blink else (Color("#dff6ff") if e.fr > 0.0 else e.col)
	var to_p := Vector2(P.x - e.x, P.y - e.y).normalized()
	var anim := "hit" if e.flash > 0.0 else ("windup" if e.st == "wind" else ("dash" if e.st == "dash" else "run"))
	art.draw(self, {"kind": e.type, "pos": ep, "dir": to_p, "anim": anim, "t": t, "tint": tint, "r": e.r})
	if e.wet > 0.0:
		draw_circle(ep + Vector2(-e.r, -e.r), 3.0, Color("#5f8fff"))
	if e.chill > 0.0 or e.heavy:
		draw_arc(ep, e.r + 3.0, 0, TAU, 32, Color("#8a80b8") if e.heavy else Color("#bfe9ff"), 2.0)
	if e.pin > 0.0 or e.stun > 0.0:
		draw_line(ep + Vector2(-6, -e.r - 8), ep + Vector2(6, -e.r - 2), Color.WHITE, 2.0)
		draw_line(ep + Vector2(6, -e.r - 8), ep + Vector2(-6, -e.r - 2), Color.WHITE, 2.0)
	if e.hp < e.max_hp:
		draw_rect(Rect2(e.x - 12, ep.y + e.r + 4, 24, 3), Color(0, 0, 0, 0.53))
		draw_rect(Rect2(e.x - 12, ep.y + e.r + 4, 24 * maxf(0.0, e.hp) / e.max_hp, 3), e.col)
