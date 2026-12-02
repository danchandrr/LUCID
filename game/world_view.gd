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
var env := EnvArt.new()
var backdrop := Node2D.new()
var courtyard := Node2D.new()
var ground_view := ViewProjection.new()
var cached_arena: Arena
var backdrop_camera := Vector2.INF
var backdrop_size := Vector2.ZERO
var wall_segments: Array = []
## Render-only randomness (shake, crack jitter). Never touches the sim's seeded RNG.
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	backdrop.z_index = -2
	courtyard.z_index = -1
	backdrop.draw.connect(_paint_backdrop)
	courtyard.draw.connect(_paint_courtyard)
	add_child(backdrop)
	add_child(courtyard)
	_sync_environment()


func _sync_environment() -> void:
	if world == null:
		return
	var changed := world.arena != cached_arena
	if changed or ground_view.mode != view.mode or ground_view.zoom != view.zoom:
		cached_arena = world.arena
		wall_segments = EnvArt.wall_segments(cached_arena) if cached_arena != null else []
		ground_view.set_mode(view.mode)
		ground_view.set_zoom(view.zoom)
		courtyard.queue_redraw()
	courtyard.position = view.cam
	var size := screen_rect().size
	if changed or view.cam != backdrop_camera or size != backdrop_size:
		backdrop_camera = view.cam
		backdrop_size = size
		backdrop.queue_redraw()


func _paint_backdrop() -> void:
	var scr := screen_rect()
	backdrop.draw_rect(scr.grow(40.0), ArtPalette.c("backdrop"))
	if cached_arena != null:
		env.draw(backdrop, "backdrop", {"view": view, "rect": scr.grow(20.0), "alpha": 1.0})


func _paint_courtyard() -> void:
	if cached_arena == null:
		return
	var ctx := {"view": ground_view, "arena": cached_arena, "alpha": 1.0}
	env.draw(courtyard, "island", ctx)
	for seg in wall_segments:
		var kind := EnvArt.wall_kind(ground_view, seg)
		if kind != "rail":
			env.draw(courtyard, kind, _with(ctx, "seg", seg))
	courtyard.draw_set_transform_matrix(ground_view.ground_xform())
	env.draw(courtyard, "floor", ctx)
	for prop in cached_arena.props:
		if prop.kind == "lamppost":
			env.draw(courtyard, "lamp_pool", _with(ctx, "prop", prop))


## Called once per frame by the main scene.
func refresh() -> void:
	_sync_environment()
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
	var ar := w.arena
	var ctx := {"view": v, "arena": ar, "t": t, "alpha": 1.0}

	if ar == null:
		_draw_slab(W, FL)

	# ---------------- ground pass ----------------
	draw_set_transform_matrix(v.ground_xform())
	if ar == null:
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
		if z.type == "hag_circle":
			_draw_hag_circle(z, t)
		else:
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
	for h in w.perils:
		_draw_peril(h, t)
	for ex in w.exits:
		# the threshold you walk onto: a lit patch with a dashed edge (readable in grayscale)
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		var th := Rect2(ex.x - World.EXIT_REACH.x, ex.y, World.EXIT_REACH.x * 2.0, World.EXIT_REACH.y)
		draw_rect(th, ArtPalette.c("lucid", 0.10 + 0.08 * pulse))
		draw_rect(th, ArtPalette.c("lucid", 0.55 + 0.35 * pulse), false, 2.0)
	if w.refl != null:
		_dashed_circle(w.refl, 14.0, 4.0, ArtPalette.c("fx_door"))
	for l in w.lines:
		draw_line(Vector2(l.x1, l.y1), Vector2(l.x2, l.y2), _a(l.col, l.t / 0.4), 3.0)
	for p in w.pianos:
		draw_circle(Vector2(p.x, p.y), p.r, ArtPalette.c(TELL_FILL, 0.12))
		_dashed_circle(Vector2(p.x, p.y), p.r, 5.0, ArtPalette.c(TELL_EDGE, 0.8)) # not red alone
	# telegraphs live on the ground, where they'll hit
	for e: SimEnemy in w.enemies:
		if e.ban <= 0.0:
			_draw_telegraph(e, t)
	# contact shadows = the collision circle on the ground
	var sh := ArtPalette.c("shadow", 0.5)
	for e: SimEnemy in w.enemies:
		if e.ban > 0.0:
			continue
		if e.type == "mare":
			_draw_mare_shadow(e, P)
		if e.leap:
			draw_circle(Vector2(e.x, e.y), e.r * (1.0 - 0.45 * sin(PI * _leap_k(e))), ArtPalette.c("shadow", 0.35))
		elif e.type != "oneiroi":
			draw_circle(Vector2(e.x, e.y), e.r, ArtPalette.c("shadow", 0.3) if e.air > 0.0 else sh)
		else:
			draw_circle(Vector2(e.x, e.y), e.r * 0.7, ArtPalette.c("shadow", 0.25)) # they hover
	for a in w.allies:
		draw_circle(Vector2(a.x, a.y), 6.0 if a.type == "fairy" else (24.0 if a.type == "giant" else 11.0), ArtPalette.c("shadow", 0.35))
	var bk := w.baku
	draw_circle(bk.pos(), 9.0, ArtPalette.c("shadow", 0.4))
	if bk.eat_t > 0.0:
		var ek: float = 1.0 - bk.eat_t / SmallBaku.EAT_TIME
		draw_arc(bk.pos(), 10.0 + 30.0 * ek, 0, TAU, 32, ArtPalette.c("baku_glow", 1.0 - ek), 3.0)
	draw_circle(Vector2(P.x, P.y), P.r, ArtPalette.c("shadow", 0.5 * (0.4 if P.hidden > 0.0 else 1.0)))
	for q in w.eproj:
		draw_circle(Vector2(q.x, q.y), q.get("r", 4.0), ArtPalette.c("shadow", 0.3))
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
	for ex in w.exits:
		items.append([v.ground(Vector2(ex.x, ex.y)).y, _draw_exit.bind(ex, t)])
	for p in w.pianos:
		items.append([v.ground(Vector2(p.x, p.y)).y, _draw_piano.bind(p)])
	for q in w.eproj:
		items.append([v.ground(Vector2(q.x, q.y)).y, _draw_eproj.bind(q)])
	for q in w.proj:
		items.append([v.ground(Vector2(q.x, q.y)).y, _draw_proj.bind(q, t)])
	for h in w.perils:
		if h.kind == "falling_memory" and h.st == "tell":
			items.append([v.ground(Vector2(h.x, h.y)).y, _draw_falling_memory.bind(h)])
		elif h.kind == "unstable_floor" and h.st == "act":
			items.append([v.ground((h.rect as Rect2).get_center()).y, _draw_eruption.bind(h)])
	items.append([v.ground(bk.pos()).y, _draw_baku.bind(bk, t)])
	var feet := v.ground(Vector2(P.x, P.y))
	items.append([feet.y, _draw_sleeper.bind(P, t)])
	if ar != null:
		# props are light cover: depth-sorted with everyone, and faded when they hide the Sleeper
		var srect := sleeper_rect(feet)
		for p in ar.props:
			var depth := EnvArt.prop_depth(v, p)
			var hides := depth > feet.y and EnvArt.prop_bounds(v, p).intersects(srect)
			items.append([depth, _draw_prop.bind(p, EnvArt.FADE if hides else 1.0)])
	items.sort_custom(func(i, j): return i[0] < j[0])
	for it in items:
		it[1].call()
	if ar != null:
		# near edges last: low rails, nearer than everything in the arena
		for seg in wall_segments:
			if EnvArt.wall_kind(v, seg) == "rail":
				env.draw(self, "rail", _with(ctx, "seg", seg))

	for p in w.parts:
		draw_rect(Rect2(v.point(Vector2(p.x, p.y), 6.0) - Vector2(2, 2), Vector2(4, 4)), _a(p.col, p.t * 2.0))
	var font := Palette.font(700)
	var play := play_rect()
	for p in w.pops:
		var size := 22 if p.big else 13
		var tw := font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := v.point(Vector2(p.x, p.y), p.get("rise", 0.0) / v.hs) if not p.big else Vector2(play.size.x / 2.0, play.size.y * 0.3 - p.get("rise", 0.0))
		draw_string(font, Vector2(at.x - tw / 2.0, at.y + size * 0.15), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, _a(p.col, p.t * 2.0))
	_draw_offscreen(play, t)


static func _with(ctx: Dictionary, k: String, val) -> Dictionary:
	var c := ctx.duplicate()
	c[k] = val
	return c


## The whole screen (the backdrop fills it).
func screen_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_viewport_rect().size)


## The screen area above the Loop strip, where the arena is framed.
func play_rect() -> Rect2:
	if view.screen_size != Vector2.ZERO:
		return Rect2(Vector2.ZERO, view.screen_size)
	return Rect2(0, 0, world.W, world.FL)


## Where the Sleeper's figure is on screen (feet to head), for fading props in front of it.
func sleeper_rect(feet: Vector2) -> Rect2:
	var h := Art.HEIGHT.sleeper * view.hs
	return Rect2(feet.x - 9.0 * view.zoom, feet.y - h, 18.0 * view.zoom, h + 3.0)


func _draw_prop(p: Dictionary, alpha: float) -> void:
	env.draw(self, "prop_" + p.kind, {"view": view, "prop": p, "alpha": alpha, "zoom": view.zoom})


## 0..1 through Phobetor's leap.
static func _leap_k(e: SimEnemy) -> float:
	return clampf(1.0 - e.wt / Phobetor.ATK.pounce.air, 0.0, 1.0)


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


## Small Baku at the Sleeper's heel. Its amber throat glow is bright while it can still eat
## this room, dim once it has.
func _draw_baku(bk: SmallBaku, t: float) -> void:
	var anim := "eat" if bk.eat_t > 0.0 else ("walk" if bk.moving else "idle")
	var pose := _pose("baku", bk.pos(), 0.0, Vector2(bk.fx, bk.fy), anim, t)
	pose.hungry = bk.hungry
	art.draw(self, pose)


## Which animation an enemy's state plays (Art.ANIMS lists each kind's set).
static func anim_of(e: SimEnemy) -> String:
	if e.boss or e.type == "phobetor":
		match e.st:
			"tell":
				return e.atk + "_tell"
			"act":
				return {"lunge": "lunge", "pounce": "leap", "sweep": "sweep"}[e.atk]
			"rest":
				return "recover" if e.flash <= 0.0 else "hit"
			"roar":
				return "roar"
			"gap":
				return "idle"
		return "hit" if e.flash > 0.0 else "stalk"
	if e.flash > 0.0:
		return "hit"
	match e.st:
		"tell":
			return "tell"
		"act":
			return {"mare": "charge", "alp": "press"}.get(e.type, "idle")
		"rest":
			return {"alp": "recover", "old_hag": "hold", "makura_gaeshi": "throw"}.get(e.type, "idle")
	if e.type == "mare":
		return "run"
	return "idle"


func _draw_enemy(e: SimEnemy, P: SimPlayer, t: float) -> void:
	var lift := 14.0 if e.air > 0.0 else 0.0
	if e.leap:
		lift = sin(PI * _leap_k(e)) * 70.0
	var to_p := Vector2(P.x - e.x, P.y - e.y).normalized()
	if e.st != "move" and Vector2(e.lx, e.ly) != Vector2.ZERO and (e.type == "mare" or e.type == "alp" or e.boss):
		to_p = Vector2(e.lx, e.ly) # face the committed lane / cone / attack
	var pose := _pose(e.type, Vector2(e.x, e.y), lift, to_p, anim_of(e), t)
	pose.hit = e.flash > 0.0
	pose.frozen = e.fr > 0.0
	if e.type == "oneiroi":
		pose.card = e.copy
		pose.k = 1.0 - e.wt / World.FOE.oneiroi_tell if e.st == "tell" else 0.0
	if world.practice_enemy == e.type and e.st == "tell":
		pose.aim_reins = e.type == "mare"
		var durations := {"mare": World.FOE.mare_tell, "alp": World.FOE.alp_tell, "oneiroi": World.FOE.oneiroi_tell,
			"old_hag": World.FOE.hag_tell, "makura_gaeshi": World.FOE.makura_tell}
		# A brief pulse around the attacker, with a pale rim visible in grayscale.
		var progress: float = clampf(1.0 - e.wt / float(durations[e.type]), 0.0, 1.0)
		pose.windup = progress
		var pulse := sin(PI * minf(progress / 0.55, 1.0))
		var rim := pose.duplicate()
		for role in [TELL_EDGE, TELL_FILL]:
			var radius := (2.0 if role == TELL_EDGE else 1.0) + 0.4 * pulse
			rim.mono = ArtPalette.c(role, 0.6 + 0.4 * pulse)
			for side in 8:
				rim.feet = pose.feet + Vector2.RIGHT.rotated(side * TAU / 8.0) * radius
				art.draw(self, rim)
	art.draw(self, pose)
	var head := (pose.feet as Vector2) - Vector2(0, Art.top(e.type, pose))
	var st := Glyphs.of_enemy(e)
	for i in st.size():
		var c := head + Vector2((i - (st.size() - 1) / 2.0) * (MARKER + 3.0), -MARKER / 2.0 - 4.0)
		Glyphs.draw(self, st[i], c, MARKER, ArtPalette.c("fx_text"), ArtPalette.c("shadow"))
	if e.hp < e.max_hp and not e.boss: # the boss's health is on the HUD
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


## A room door on the north wall: a brass frame around a dark opening, and above it the
## interactable marker every interactable gets: a diamond with the reward's glyph, plus a label.
func _draw_exit(ex: Dictionary, t: float) -> void:
	var z := view.zoom
	var hw := 18.0
	var h := 50.0
	# built from ground points, so the frame lies along the wall in every camera (¾ iso turns it)
	var bl := view.point(Vector2(ex.x - hw, ex.y), 0.0)
	var br := view.point(Vector2(ex.x + hw, ex.y), 0.0)
	var tl := view.point(Vector2(ex.x - hw, ex.y), h)
	var tr := view.point(Vector2(ex.x + hw, ex.y), h)
	var base := (bl + br) / 2.0
	var top := (tl + tr) / 2.0
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	draw_colored_polygon(PackedVector2Array([bl, tl, tr, br]), ArtPalette.c("shadow", 0.85))
	var k := 0.85 # the lit inner glow, slightly inset
	draw_colored_polygon(PackedVector2Array([base.lerp(bl, k), top.lerp(tl, k), top.lerp(tr, k), base.lerp(br, k)]), ArtPalette.c("lucid", 0.12 + 0.12 * pulse))
	draw_polyline(PackedVector2Array([bl, tl, tr, br]), ArtPalette.c("fx_door"), 3.0 * z)
	# diamond inside the doorway, label on the floor below the threshold: both stay clear of the HUD
	var below := view.point(Vector2(ex.x, ex.y + World.EXIT_REACH.y), 0.0) + Vector2(0.0, 16.0 * z)
	draw_exit_marker(self, (base + top) / 2.0, ex.kind, ex.label, z, pulse, below)


## The diamond-plus-label marker for an interactable (static, so other screens can reuse it).
## The label sits above the diamond unless label_at gives its baseline center.
static func draw_exit_marker(ci: CanvasItem, c: Vector2, kind: String, label: String, z := 1.0, pulse := 1.0, label_at := Vector2.INF) -> void:
	var r := 11.0 * z
	var dia := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	ci.draw_colored_polygon(dia, ArtPalette.c("ui_panel"))
	dia.append(dia[0])
	ci.draw_polyline(dia, ArtPalette.c("lucid", 0.7 + 0.3 * pulse), 2.0 * z)
	var ink := ArtPalette.c("fx_text")
	var g := 4.5 * z
	match kind:
		"card":
			ci.draw_rect(Rect2(c.x - g * 0.7, c.y - g, g * 1.4, g * 2.0), ink, false, 1.5 * z)
		"slot":
			ci.draw_line(c - Vector2(g, 0), c + Vector2(g, 0), ink, 2.0 * z)
			ci.draw_line(c - Vector2(0, g), c + Vector2(0, g), ink, 2.0 * z)
		"rest":
			ci.draw_arc(c, g, PI * 0.35, PI * 1.65, 12, ink, 2.0 * z) # a crescent moon
	var font := Palette.font(700)
	var size := int(round(13.0 * maxf(z, 0.8)))
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := label_at if label_at != Vector2.INF else Vector2(c.x, c.y - r - 5.0 * z)
	ci.draw_string(font, Vector2(at.x - tw / 2.0, at.y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


func _draw_piano(p: Dictionary) -> void:
	var k: float = p.t / p.max
	var f := view.point(Vector2(p.x, p.y), 14.0 + k * 140.0)
	var hh := 24.0 * view.hs
	var r := Rect2(f.x - 18, f.y - hh, 36, hh)
	draw_rect(r, ArtPalette.c("enemy_body"))
	draw_rect(r, ArtPalette.c("fx_stone"), false, 2.0)


func _draw_eproj(q: Dictionary) -> void:
	var c := view.point(Vector2(q.x, q.y), 10.0)
	match q.get("kind", ""):
		"pillow":
			# a spinning square pillow carrying the flip mark
			var a := Time.get_ticks_msec() / 1000.0 * 9.0
			var pts := PackedVector2Array()
			for k in 4:
				pts.append(c + Vector2(8.0, 0).rotated(a + k * TAU / 4.0))
			draw_colored_polygon(pts, ArtPalette.c("enemy_glint"))
			pts.append(pts[0])
			draw_polyline(pts, ArtPalette.c("loop_flip"), 2.0, true)
			Glyphs.draw(self, "slot_flipped", c + Vector2(0, -15), 10.0, ArtPalette.c("loop_flip"), ArtPalette.c("shadow"))
		"mimic":
			# a small copy of the player's last Cast, in threat color
			draw_circle(c, 7.0, ArtPalette.c("threat", 0.85))
			draw_arc(c, 7.5, 0, TAU, 16, ArtPalette.c(TELL_EDGE, 0.9), 1.5) # bright edge, not red alone
			if q.card != "":
				CardIcons.draw(self, q.card, false, c, 9.0, ArtPalette.c("shadow"), 1.2)
			else:
				draw_circle(c, 2.5, ArtPalette.c("enemy_glint"))
		_:
			draw_circle(c, 6.0, ArtPalette.c("threat"))
			draw_circle(c, 2.5, ArtPalette.c("enemy_glint"))


# ---------------- enemy telegraphs (ground pass) ----------------
## Attack markers never rely on red alone (Dec 2 value check): every marker has a bright edge
## (TELL_EDGE) plus a shape cue (chevrons, a fill that grows toward impact, a stitching ring),
## so it survives grayscale and red-blindness. Red (threat) is the fill.
const TELL_EDGE := "fx_text"
const TELL_FILL := "threat"


## Every attack marks where it will land before it lands.
func _draw_telegraph(e: SimEnemy, t: float) -> void:
	var o := Vector2(e.x, e.y)
	var dir := Vector2(e.lx, e.ly)
	var blink := 0.65 + 0.35 * sin(t * 18.0)
	match e.type:
		"mare":
			if e.st == "tell" and world.practice_enemy.is_empty():
				# the lane of the straight charge: chevrons march along it as the reins pull taut
				var k: float = 1.0 - e.wt / World.FOE.mare_tell
				var length: float = World.FOE.mare_speed * World.FOE.mare_charge
				var n := dir.orthogonal() * e.r
				var lane := PackedVector2Array([o + n, o + n + dir * length, o - n + dir * length, o - n])
				draw_colored_polygon(lane, ArtPalette.c(TELL_FILL, 0.15 + 0.3 * k))
				lane.append(lane[0])
				draw_polyline(lane, ArtPalette.c(TELL_EDGE, 0.75 * blink), 2.0, true)
				var steps := 5
				for i in steps:
					if float(i) / steps > k:
						break
					var c := o + dir * (length * (i + 0.6) / steps)
					var h := dir.orthogonal() * e.r * 0.7
					draw_polyline(PackedVector2Array([c - dir * 7.0 + h, c, c - dir * 7.0 - h]), ArtPalette.c(TELL_EDGE, 0.9), 2.5, true)
		"alp":
			if e.st == "act" or (e.st == "tell" and world.practice_enemy.is_empty()):
				# the narrow cone, filling from the Alp toward its tip as the hand rises
				var k: float = 1.0 if e.st == "act" else 1.0 - e.wt / World.FOE.alp_tell
				var pts := _cone(o, dir, World.FOE.alp_cone_len, World.FOE.alp_cone_half)
				draw_colored_polygon(pts, ArtPalette.c(TELL_FILL, 0.55 if e.st == "act" else 0.12))
				var fill := _cone(o, dir, World.FOE.alp_cone_len * k, World.FOE.alp_cone_half)
				draw_colored_polygon(fill, ArtPalette.c(TELL_FILL, 0.3))
				pts.append(pts[0])
				draw_polyline(pts, ArtPalette.c(TELL_EDGE, 0.8 * blink), 2.0, true)
				# the fill's leading edge: a bright arc that reaches the tip at impact
				var r: float = World.FOE.alp_cone_len * k
				var a0 := dir.angle()
				draw_arc(o, maxf(1.0, r), a0 - World.FOE.alp_cone_half, a0 + World.FOE.alp_cone_half, 8, ArtPalette.c(TELL_EDGE, 0.9), 3.0)
		"old_hag":
			if e.st == "tell":
				# the circle stitches itself around where you stood: a bright, pulsing ring
				var k: float = 1.0 - e.wt / World.FOE.hag_tell
				var c := Vector2(e.ax, e.ay)
				draw_circle(c, World.FOE.hag_r, ArtPalette.c(TELL_FILL, 0.1 + 0.15 * k))
				draw_arc(c, World.FOE.hag_r, -PI / 2.0, -PI / 2.0 + TAU * k, 48, ArtPalette.c(TELL_EDGE, 0.9 * blink), 3.0)
				draw_line(o, c, ArtPalette.c("enemy_smoke", 0.6), 1.5)
		"phobetor":
			# the wedge, the landing circle or the claw arc: each with the bright TELL_EDGE
			draw_boss_marker(self, Phobetor.marker(e), t, TELL_EDGE)


## Phobetor's three ground markers (drawn in ground space). None relies on red: each has a
## bright edge (`edge`) and a shape cue, and a fill that grows toward the moment of impact.
##   wedge   chevrons march down the lane as the fill advances to its far end
##   circle  a pulsing bright ring, a fill that grows from the center, four aim ticks
##   arc     a fill that sweeps outward to a bright leading edge, three claw slashes
## Static, so the visual-bible page draws exactly the same markers.
static func draw_boss_marker(ci: CanvasItem, m: Dictionary, t: float, edge: String, fill := TELL_FILL) -> void:
	if m.is_empty():
		return
	var k: float = m.k
	var blink := 0.65 + 0.35 * sin(t * 18.0)
	match m.shape:
		"wedge":
			var pts: PackedVector2Array = m.pts
			ci.draw_colored_polygon(pts, ArtPalette.c(fill, 0.14))
			if k > 0.001:
				var grow := PackedVector2Array([pts[0], pts[0].lerp(pts[1], k), pts[3].lerp(pts[2], k), pts[3]])
				ci.draw_colored_polygon(grow, ArtPalette.c(fill, 0.3))
			var ring := pts.duplicate()
			ring.append(ring[0])
			ci.draw_polyline(ring, ArtPalette.c(edge, 0.8 * blink), 2.5, true)
			var dir: Vector2 = m.dir
			var o: Vector2 = m.o
			var steps := 7
			for i in steps:
				if float(i) / steps > k:
					break
				var c: Vector2 = o + dir * (m.len * (i + 0.6) / steps)
				var h := dir.orthogonal() * 16.0
				ci.draw_polyline(PackedVector2Array([c - dir * 9.0 + h, c, c - dir * 9.0 - h]), ArtPalette.c(edge, 0.9), 3.0, true)
		"circle":
			var c: Vector2 = m.c
			var r: float = m.r
			ci.draw_circle(c, r, ArtPalette.c(fill, 0.12))
			ci.draw_circle(c, maxf(1.0, r * k), ArtPalette.c(fill, 0.3))
			ci.draw_arc(c, r, 0, TAU, 56, ArtPalette.c(edge, 0.95 * blink), 3.0 + 1.5 * k)
			ci.draw_arc(c, maxf(1.0, r * k), 0, TAU, 40, ArtPalette.c(edge, 0.55), 1.5)
			for q in 4:
				var d := Vector2.from_angle(q * PI / 2.0)
				ci.draw_line(c + d * r * 0.18, c + d * r * 0.42, ArtPalette.c(edge, 0.85), 2.5)
		"arc":
			var c: Vector2 = m.c
			var dir: Vector2 = m.dir
			var half: float = m.half
			var r0: float = m.r0
			var r1: float = m.r1
			ci.draw_colored_polygon(_sector(c, dir, r0, r1, half), ArtPalette.c(fill, 0.14))
			var rk := lerpf(r0, r1, k)
			ci.draw_colored_polygon(_sector(c, dir, r0, maxf(r0 + 1.0, rk), half), ArtPalette.c(fill, 0.3))
			var a0 := dir.angle()
			ci.draw_arc(c, r1, a0 - half, a0 + half, 32, ArtPalette.c(edge, 0.9 * blink), 3.0)
			ci.draw_arc(c, maxf(r0 + 1.0, rk), a0 - half, a0 + half, 24, ArtPalette.c(edge, 0.9), 2.5)
			for side in [-1.0, 1.0]:
				var d := dir.rotated(side * half)
				ci.draw_line(c + d * r0, c + d * r1, ArtPalette.c(edge, 0.6), 1.5)
			for q in 3:
				var th := a0 + (q - 1) * half * 0.45
				var mid := c + Vector2.from_angle(th) * lerpf(r0, r1, 0.62)
				var tang := Vector2.from_angle(th).orthogonal()
				ci.draw_polyline(PackedVector2Array([mid - tang * 12.0 - Vector2.from_angle(th) * 4.0, mid, mid + tang * 12.0 - Vector2.from_angle(th) * 4.0]), ArtPalette.c(edge, 0.85), 2.5, true)


static func _sector(c: Vector2, dir: Vector2, r0: float, r1: float, half: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 13:
		pts.append(c + dir.rotated(lerpf(-half, half, k / 12.0)) * r1)
	for k in 13:
		pts.append(c + dir.rotated(lerpf(half, -half, k / 12.0)) * r0)
	return pts


func _cone(o: Vector2, dir: Vector2, length: float, half: float) -> PackedVector2Array:
	var pts := PackedVector2Array([o])
	for k in 9:
		pts.append(o + dir.rotated(lerpf(-half, half, k / 8.0)) * maxf(1.0, length))
	return pts


## The Old Hag's shadow circle: slows walking until its center knot is struck.
func _draw_hag_circle(z: Dictionary, t: float) -> void:
	var c := Vector2(z.x, z.y)
	var fade := minf(1.0, z.t / 1.0)
	draw_circle(c, z.r, ArtPalette.c("fx_shadow", 0.42 * fade))
	_dashed_circle(c, z.r, 6.0, ArtPalette.c(TELL_EDGE, 0.55 * fade)) # not red alone
	# spun threads running into the knot
	for k in 6:
		var a := t * 0.8 + k * TAU / 6.0
		draw_line(c + Vector2(z.r, 0).rotated(a), c + Vector2(z.r * 0.25, 0).rotated(a + 0.9), ArtPalette.c("enemy_smoke", 0.55 * fade), 1.5)


## The Pursuit's hazards on the ground (sim/dream_hazards.gd). Like enemy tells, none relies on
## red: each has a bright edge (TELL_EDGE) plus a shape, and a fill that grows toward impact.
##   falling_memory  a ring with a picture-frame square inside that grows to the ring
##   unstable_floor  the tile patch's edge plus cracks that spread across it, then the eruption
##   chasing_shadow  a dark band with chevrons pointing where it goes and bright bars at its gap
func _draw_peril(h: Dictionary, t: float) -> void:
	var k := DreamHazards.tell_k(h)
	var blink := 0.65 + 0.35 * sin(t * 18.0)
	match h.kind:
		"falling_memory":
			var c := Vector2(h.x, h.y)
			if h.st == "tell":
				draw_circle(c, h.r, ArtPalette.c(TELL_FILL, 0.12))
				draw_circle(c, maxf(1.0, h.r * k), ArtPalette.c(TELL_FILL, 0.3))
				draw_arc(c, h.r, 0, TAU, 40, ArtPalette.c(TELL_EDGE, 0.95 * blink), 3.0)
				# the frame of the falling memory: a square that grows to fill the ring
				var s: float = h.r * (0.3 + 0.4 * k)
				var sq := PackedVector2Array([c + Vector2(-s, -s), c + Vector2(s, -s), c + Vector2(s, s), c + Vector2(-s, s), c + Vector2(-s, -s)])
				draw_polyline(sq, ArtPalette.c(TELL_EDGE, 0.85), 2.0)
			else:
				var f: float = h.t / DreamHazards.HAZ.falling_memory.fade
				var s: float = h.r * 0.7
				draw_rect(Rect2(c - Vector2(s, s), Vector2(s, s) * 2.0), ArtPalette.c("fx_stone", 0.5 * f), false, 3.0)
		"unstable_floor":
			var r: Rect2 = h.rect
			if h.st == "tell":
				draw_rect(r, ArtPalette.c(TELL_FILL, 0.1 + 0.25 * k))
				draw_rect(r, ArtPalette.c(TELL_EDGE, 0.9 * blink), false, 2.5)
				_draw_cracks(r, k)
			else:
				draw_rect(r, ArtPalette.c(TELL_FILL, 0.5))
				draw_rect(r, ArtPalette.c(TELL_EDGE), false, 3.0)
				_draw_cracks(r, 1.0)
		"chasing_shadow":
			var bw: float = DreamHazards.HAZ.chasing_shadow.width
			var gap: float = DreamHazards.HAZ.chasing_shadow.gap
			var along_x: bool = h.axis == "x"
			var cross: float = world.FL if along_x else world.W
			var g0: float = h.gap_c - gap / 2.0
			var g1: float = h.gap_c + gap / 2.0
			var fill := ArtPalette.c(TELL_FILL, 0.15 + 0.3 * k) if h.st == "tell" else ArtPalette.c("fx_shadow", 0.85)
			for seg in [Vector2(0.0, g0), Vector2(g1, cross)]:
				var rr := _band_rect(h.pos, bw, seg.x, seg.y, along_x)
				draw_rect(rr, fill)
				if h.st == "act":
					draw_rect(rr, ArtPalette.c(TELL_FILL, 0.35)) # a shadow, but still a threat
				draw_rect(rr, ArtPalette.c(TELL_EDGE, (0.9 * blink) if h.st == "tell" else 0.9), false, 2.5)
			# the gap: bright bars across the band at both ends of the safe opening
			for gc in [g0, g1]:
				var a := _band_pt(h.pos - bw * 0.8, gc, along_x)
				var b := _band_pt(h.pos + bw * 0.8, gc, along_x)
				draw_line(a, b, ArtPalette.c("lucid", 0.95), 3.0)
			# chevrons on the band's leading side, pointing the way it sweeps
			var dir := Vector2(h.dir, 0.0) if along_x else Vector2(0.0, h.dir)
			var n := 6
			for i in n:
				var cc: float = cross * (i + 0.5) / n
				if cc > g0 - 10.0 and cc < g1 + 10.0:
					continue
				var tip := _band_pt(h.pos + h.dir * (bw / 2.0 + 10.0), cc, along_x)
				var side := dir.orthogonal() * 9.0
				draw_polyline(PackedVector2Array([tip - dir * 8.0 + side, tip, tip - dir * 8.0 - side]), ArtPalette.c(TELL_EDGE, 0.9), 2.5, true)


## A band segment: centered at `pos` along the sweep axis, from c0 to c1 across it.
static func _band_rect(pos: float, width: float, c0: float, c1: float, along_x: bool) -> Rect2:
	if along_x:
		return Rect2(pos - width / 2.0, c0, width, c1 - c0)
	return Rect2(c0, pos - width / 2.0, c1 - c0, width)


static func _band_pt(a: float, c: float, along_x: bool) -> Vector2:
	return Vector2(a, c) if along_x else Vector2(c, a)


## Cracks spreading from the patch's middle; k = 0..1 how far they've run. Fixed per patch.
func _draw_cracks(r: Rect2, k: float) -> void:
	var c := r.get_center()
	var seed_a := fposmod(r.position.x * 0.37 + r.position.y * 0.61, TAU)
	for i in 5:
		var a := seed_a + i * TAU / 5.0
		var pts := PackedVector2Array([c])
		var p := c
		for j in 3:
			var step := r.size.x * 0.17 * minf(1.0, k * 1.4)
			p += Vector2.from_angle(a + (0.5 if j % 2 == 0 else -0.45)) * step
			pts.append(p)
		draw_polyline(pts, ArtPalette.c(TELL_EDGE, 0.85), 2.0)


## The memory itself, falling toward its ring: a framed picture, lower as the tell runs out.
func _draw_falling_memory(h: Dictionary) -> void:
	var k := DreamHazards.tell_k(h)
	var f := view.point(Vector2(h.x, h.y), lerpf(170.0, 6.0, k * k))
	var z := view.zoom
	var r := Rect2(f.x - 14.0 * z, f.y - 20.0 * z, 28.0 * z, 20.0 * z)
	draw_rect(r, ArtPalette.c("env_paper"))
	draw_rect(r.grow(-4.0 * z), ArtPalette.c("env_trim"))
	draw_rect(r, ArtPalette.c("env_wood"), false, 3.0 * z)


## The floor erupting: stone shards jutting up across the patch.
func _draw_eruption(h: Dictionary) -> void:
	var r: Rect2 = h.rect
	var up: float = 22.0 * clampf(h.t / DreamHazards.HAZ.unstable_floor.act * 2.0, 0.0, 1.0)
	for i in 3:
		for j in 3:
			var g := r.position + r.size * Vector2((i + 0.5) / 3.0, (j + 0.5) / 3.0)
			var b := view.point(g, 0.0)
			var tip := view.point(g, up)
			var wd := 6.0 * view.zoom
			draw_colored_polygon(PackedVector2Array([b - Vector2(wd, 0), tip, b + Vector2(wd, 0)]), ArtPalette.c("fx_stone"))
			draw_polyline(PackedVector2Array([b - Vector2(wd, 0), tip, b + Vector2(wd, 0)]), ArtPalette.c("shadow", 0.8), 1.2)


## The Mare straddles its own stretched shadow: part of its silhouette, drawn on the ground.
func _draw_mare_shadow(e: SimEnemy, P: SimPlayer) -> void:
	var d := Vector2(e.lx, e.ly) if e.st != "move" else Vector2(P.x - e.x, P.y - e.y).normalized()
	if d == Vector2.ZERO:
		d = Vector2.RIGHT
	var c := Vector2(e.x, e.y) - d * 14.0
	var n := d.orthogonal()
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		var along := cos(a) * (30.0 if cos(a) < 0.0 else 22.0)
		pts.append(c + d * along + n * sin(a) * 8.0)
	draw_colored_polygon(pts, ArtPalette.c("shadow", 0.55))


func _draw_proj(p: Dictionary, t: float) -> void:
	var c := view.point(Vector2(p.x, p.y), 8.0)
	if p.get("kind", "") == "moth":
		var f := 1.0 + sin(t * 30.0) * 0.35
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(-5 * f, -3), c + Vector2(-3 * f, 2)]), p.col)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(5 * f, -3), c + Vector2(3 * f, 2)]), p.col)
	else:
		draw_circle(c, p.r, p.col)


## Enemies outside the visible part of the arena get a marker at the screen edge.
func _draw_offscreen(vr: Rect2, t: float) -> void:
	if view.mode == "top" and world.arena == null:
		return
	for e: SimEnemy in world.enemies:
		if e.ban > 0.0 or e.dead:
			continue
		var p := view.ground(Vector2(e.x, e.y)) + position
		if vr.grow(-4).has_point(p):
			continue
		var c := Vector2(clampf(p.x, 14.0, vr.size.x - 14.0), clampf(p.y, 14.0, vr.size.y - 10.0)) - position
		var d := (p - position - c).normalized()
		if d == Vector2.ZERO:
			d = Vector2.UP
		var n := d.orthogonal()
		var tip := c + d * 7.0
		draw_colored_polygon(PackedVector2Array([tip, c - d * 4.0 + n * 6.0, c - d * 4.0 - n * 6.0]), ArtPalette.c("threat", 0.75 + 0.25 * sin(t * 6.0)))
	# a shadow band out of frame: a bright-edged marker where it would cross the Sleeper's line
	for h in world.perils:
		if h.kind != "chasing_shadow":
			continue
		var gp := _band_pt(h.pos, world.P.y if h.axis == "x" else world.P.x, h.axis == "x")
		var p := view.ground(gp) + position
		if vr.grow(-4).has_point(p):
			continue
		var c := Vector2(clampf(p.x, 18.0, vr.size.x - 18.0), clampf(p.y, 120.0, vr.size.y - 14.0)) - position
		var d := (p - position - c).normalized()
		if d == Vector2.ZERO:
			d = Vector2.UP
		var n := d.orthogonal()
		var tri := PackedVector2Array([c + d * 10.0, c - d * 6.0 + n * 9.0, c - d * 6.0 - n * 9.0])
		draw_colored_polygon(tri, ArtPalette.c("threat", 0.85))
		tri.append(tri[0])
		draw_polyline(tri, ArtPalette.c(TELL_EDGE, 0.9), 2.0)
	# open doors out of frame: their diamond marker waits at the screen edge
	# the HUD's top row counts as out of frame: a door under it gets an edge marker too
	var clear := Rect2(vr.position + Vector2(4.0, 100.0), vr.size - Vector2(8.0, 104.0))
	for ex in world.exits:
		var p := view.ground(Vector2(ex.x, ex.y)) + position
		if clear.has_point(p):
			continue
		# below the HUD's top row (hearts, room bar) so the marker never sits on it
		var c := Vector2(clampf(p.x, 60.0, vr.size.x - 60.0), clampf(p.y, 120.0, vr.size.y - 20.0)) - position
		draw_exit_marker(self, c, ex.kind, ex.label, 1.0, 0.5 + 0.5 * sin(t * 4.0))
