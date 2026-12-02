## Phobetor, the Pursuer: the Pursuit realm's boss (room 6). One body, three attack modes.
## Every attack is: tell (anticipation, its ground marker shown first) -> act -> rest (recovery).
##   lunge   a long narrow wedge, then a fast straight rush along it. Light cover stops it.
##   pounce  a circle at the landing spot, then a leap (he can't be hit in the air) and a slam.
##   sweep   a wide arc in front, then one claw sweep through it. Punishes standing still.
## At half health he gets faster and chains two attacks, always with a clear gap between them.
## Crowd control on him is reduced (shorter, weaker, then a few seconds of "steadfast").
## Recovery takes extra damage: it's the window to land Casts.
## Guardrails (bestiary): every attack is marked before it hits, nothing is unavoidable,
## no zone slows the player, and he never touches the Loop. test_phobetor.gd checks all of it.
class_name Phobetor
extends RefCounted

const STATS := {"hp": 1400.0, "sp": 158.0, "r": 26.0, "role": "enemy_body"}
const ATTACKS := ["lunge", "pounce", "sweep"]
## tell / rest in seconds; distances in ground units.
const ATK := {
	"lunge": {"tell": 0.68, "speed": 620.0, "len": 300.0, "widen": 0.5, "rest": 1.2},
	"pounce": {"tell": 0.75, "air": 0.6, "r": 70.0, "range": 340.0, "rest": 1.4},
	"sweep": {"tell": 0.65, "act": 0.25, "reach": 118.0, "half": 1.2, "rest": 1.0},
}
## Stalking time between attacks, and before the first one.
const CD := Vector2(0.20, 0.48)
const START_CD := 0.65
const LEAD_SECONDS := 0.32
## A lunge that runs into a wall or a prop staggers him a little longer.
const STAGGER := 0.45
const RECOVER_DMG := 1.5
## Phase 2 (at half health): faster, shorter tells and recoveries, two attacks per chain.
const PHASE2 := {"at": 0.5, "speed": 1.3, "tell": 0.85, "rest": 0.8, "cd": 0.65, "gap": 0.6, "roar": 0.9, "chain": 2}
## Reduced crowd control: statuses last `scale` as long, Heavyfoot / chill slow less,
## and after any control wears off he shrugs off more for `guard` seconds.
const CC := {"scale": 0.4, "heavy": 0.6, "chill": 0.75, "guard": 3.0, "knocked": 0.6}
## Statuses that hold him in place (they decay faster on him).
const HOLDS := ["air", "pin", "fr", "stun"]


static func make(e: SimEnemy) -> void:
	e.boss = true
	e.r = STATS.r
	e.sp = STATS.sp
	e.hp = STATS.hp
	e.max_hp = STATS.hp
	e.cd = START_CD
	e.st = "move"


# ---------------- timings ----------------
static func tell_time(e: SimEnemy, atk: String) -> float:
	return ATK[atk].tell * (PHASE2.tell if e.phase2 else 1.0)


static func rest_time(e: SimEnemy, atk: String) -> float:
	return ATK[atk].rest * (PHASE2.rest if e.phase2 else 1.0)


## Walking speed this frame: Heavyfoot and chill still slow him, but less than other enemies.
static func speed(e: SimEnemy) -> float:
	var s := e.sp * (PHASE2.speed if e.phase2 else 1.0)
	if e.chill > 0.0:
		s *= CC.chill
	if e.heavy:
		s *= CC.heavy
	return s


## Only stalking or winding up bites on contact; a lunge hits through its own check.
static func biting(e: SimEnemy) -> bool:
	return e.st == "move" or e.st == "tell"


# ---------------- crowd control ----------------
## Call before statuses decay. Returns the status decay multiplier (statuses last CC.scale as long).
static func control(w: World, e: SimEnemy, dt: float) -> float:
	if e.guard > 0.0:
		e.guard -= dt
		var shrugged := false
		for k in HOLDS:
			if e.get(k) > 0.0:
				e.set(k, 0.0)
				shrugged = true
		if shrugged and e.resist_t <= w.time:
			e.resist_t = w.time + 1.0
			w.pop(e.x, e.y - 90.0, "Phobetor shrugs it off", ArtPalette.c("fx_text"))
	elif w.immob(e):
		e.held = true
	elif e.held:
		e.held = false
		e.guard = CC.guard
	return 1.0 / CC.scale


## Lifted, pinned, frozen or stunned mid-attack: the attack is broken and he drops into a short
## recovery (a reward for the counter). Mid-leap he can't be controlled at all.
static func knocked(e: SimEnemy) -> void:
	if e.st == "tell" or e.st == "act" or e.st == "gap":
		e.st = "rest"
		e.wt = CC.knocked
		e.chain = 0
		e.leap = false


# ---------------- phase 2 ----------------
static func check_phase(w: World, e: SimEnemy) -> void:
	if e.phase2 or e.hp <= 0.0 or e.hp > e.max_hp * PHASE2.at:
		return
	e.phase2 = true
	w.pop(w.W / 2.0, w.FL * 0.3, "Phobetor quickens", ArtPalette.c("fx_text"), true)
	w.shake = maxf(w.shake, 0.2)
	# He roars only between attacks; an attack in progress finishes first.
	if e.st == "move" or e.st == "rest":
		e.st = "roar"
		e.wt = PHASE2.roar


# ---------------- the state machine ----------------
## Pick the next attack for this distance. Never the same one three times running, and never the
## same one twice inside a chain.
static func choose(w: World, e: SimEnemy, d: float) -> String:
	var opts: Array
	if d < ATK.sweep.reach * 0.9:
		opts = ["sweep", "sweep", "lunge", "pounce"]
	elif d < ATK.lunge.len:
		opts = ["lunge", "pounce"]
	else:
		opts = ["pounce", "pounce", "lunge"]
	var recent: Array = e.recent
	if recent.size() >= 2 and recent[-1] == recent[-2]:
		opts = opts.filter(func(a): return a != recent[-1])
	if e.st == "gap" and not recent.is_empty():
		opts = opts.filter(func(a): return a != recent[-1])
	if opts.is_empty():
		opts = ATTACKS.filter(func(a): return recent.is_empty() or a != recent[-1])
	return opts[w.rng.int_n(opts.size())]


## Work back along the approach until the full footprint fits inside the walls and clears cover.
static func landing(w: World, e: SimEnemy, aim: Vector2) -> Vector2:
	var offset := (aim - e.pos()).limit_length(ATK.pounce.range)
	var steps := maxi(1, ceili(offset.length() / 4.0))
	for i in range(steps, -1, -1):
		var p := e.pos() + offset * (float(i) / steps)
		p = p.clamp(Vector2(e.r, e.r), Vector2(w.W - e.r, w.FL - e.r))
		if p.distance_to(e.pos()) <= ATK.pounce.range + 0.001:
			if w.arena == null or not w.arena.blocks(p, e.r):
				return p
	return Vector2.INF


static func begin(w: World, e: SimEnemy, atk: String, tx: float, ty: float) -> void:
	if atk == "pounce":
		var land := landing(w, e, Vector2(tx, ty))
		if not land.is_finite():
			e.st = "move"
			e.cd = CD.x
			return
		e.ax = land.x
		e.ay = land.y
	e.atk = atk
	e.recent.append(atk)
	if e.recent.size() > 4:
		e.recent.pop_front()
	e.st = "tell"
	e.wt = tell_time(e, atk)
	e.hit_done = false
	e.ox = e.x
	e.oy = e.y
	var v := Vector2(tx - e.x, ty - e.y)
	var dir := v.normalized() if v.length() > 0.5 else Vector2(e.lx, e.ly)
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	e.lx = dir.x
	e.ly = dir.y


static func hunt(w: World, e: SimEnemy, tg, d: float) -> void:
	var atk := choose(w, e, d)
	var aim := Vector2(tg.x, tg.y)
	if tg is SimPlayer and e.st == "gap":
		var travel := aim - e.target_at_tell
		var outward := (e.target_at_tell - Vector2(e.ox, e.oy)).normalized()
		var radial := travel.dot(outward)
		if radial < -12.0 and d < ATK.sweep.reach and e.atk != "sweep":
			atk = "sweep"
		elif radial > 12.0 and d <= ATK.lunge.len and e.atk != "lunge":
			var clear := true
			if w.arena != null:
				for i in range(1, ceili(d / 8.0) + 1):
					if w.arena.blocks(e.pos().move_toward(aim, i * 8.0), e.r):
						clear = false
						break
			if clear:
				atk = "lunge"
	e.target_at_tell = aim
	if tg is SimPlayer and atk != "sweep":
		# Sometimes cut off the escape route. A dodge or reversal after the tell still works.
		var lead := w.rnd(0.0, LEAD_SECONDS)
		if atk == "pounce" and w.P.steady_time >= 0.30:
			lead = tell_time(e, atk) + float(ATK.pounce.air)
		aim += w.P.velocity.limit_length(World.TUNING.move_speed) * lead
	begin(w, e, atk, aim.x, aim.y)


static func update(w: World, e: SimEnemy, s: float, ux: float, uy: float, d: float, tg, dt: float) -> void:
	var P := w.P
	match e.st:
		"move":
			if d > e.r + P.r + 6.0:
				e.x += ux * s * dt; e.y += uy * s * dt
			e.cd -= dt
			if tg != null and e.cd <= 0.0:
				hunt(w, e, tg, d)
				e.chain = PHASE2.chain - 1 if e.phase2 else 0
		"tell":
			e.wt -= dt
			if e.wt <= 0.0:
				_act(w, e)
		"act":
			_acting(w, e, dt)
		"gap":
			# A clear beat between chained attacks: no marker, no damage, then a fresh tell.
			e.wt -= dt
			if e.wt <= 0.0:
				if tg == null:
					_finish(e, 0.0)
				else:
					hunt(w, e, tg, d)
		"roar":
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "move"
				e.cd = 0.3
		_: # rest: the recovery window
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "move"
				e.cd = w.rnd(CD.x, CD.y) * (PHASE2.cd if e.phase2 else 1.0)


static func _act(w: World, e: SimEnemy) -> void:
	e.st = "act"
	match e.atk:
		"lunge":
			e.wt = ATK.lunge.len / ATK.lunge.speed
		"pounce":
			e.wt = ATK.pounce.air
			e.leap = true
		"sweep":
			e.wt = ATK.sweep.act
			w.shake = maxf(w.shake, 0.1)
			if sweep_hits(e, w.P.pos(), w.P.r):
				w.hit_player()
			e.hit_done = true


static func _acting(w: World, e: SimEnemy, dt: float) -> void:
	e.wt -= dt
	match e.atk:
		"lunge":
			var dir := Vector2(e.lx, e.ly)
			var to := e.pos() + dir * ATK.lunge.speed * dt
			var fenced := Vector2(w.clamp_x(to.x), w.clamp_y(to.y))
			if w.arena != null:
				fenced = w.arena.push_out(fenced, e.r)
			var blocked := fenced.distance_to(to) > 0.5
			e.x = fenced.x
			e.y = fenced.y
			if not e.hit_done and lunge_body_hits(e, w.P.pos(), w.P.r):
				w.hit_player()
				e.hit_done = true
			if blocked:
				# light cover (or a wall) stops the rush: a longer stagger to punish
				w.shake = maxf(w.shake, 0.15)
				w.part(e.x + dir.x * e.r, e.y + dir.y * e.r, ArtPalette.c("fx_stone"), 90.0, 8)
				_finish(e, STAGGER)
				return
		"pounce":
			var k := clampf(1.0 - e.wt / ATK.pounce.air, 0.0, 1.0)
			e.x = lerpf(e.ox, e.ax, k)
			e.y = lerpf(e.oy, e.ay, k)
			if e.wt <= 0.0:
				e.leap = false
				e.x = e.ax
				e.y = e.ay
				w.shake = maxf(w.shake, 0.25)
				w.rings.append({"x": e.ax, "y": e.ay, "r": ATK.pounce.r, "t": 0.35, "col": ArtPalette.c("fx_stone")})
				w.part(e.ax, e.ay, ArtPalette.c("fx_stone"), 140.0, 14)
				if pounce_hits(e, w.P.pos(), w.P.r):
					w.hit_player()
	if e.wt <= 0.0 and e.st == "act":
		_finish(e, 0.0)


static func _finish(e: SimEnemy, extra: float) -> void:
	e.leap = false
	if e.chain > 0 and extra == 0.0:
		e.chain -= 1
		e.st = "gap"
		e.wt = PHASE2.gap
	else:
		e.chain = 0
		e.st = "rest"
		e.wt = rest_time(e, e.atk) + extra


# ---------------- attack geometry (shared with the markers) ----------------
## The lunge wedge on the ground: from where he stood, along the locked direction. It starts as
## wide as his body and widens toward the end (his claws spread as he rushes).
static func lunge_wedge(e: SimEnemy) -> PackedVector2Array:
	var o := Vector2(e.ox, e.oy)
	var dir := Vector2(e.lx, e.ly)
	var n := dir.orthogonal()
	var w0 := e.r
	var w1 := e.r * (1.0 + ATK.lunge.widen)
	var end := o + dir * ATK.lunge.len
	return PackedVector2Array([o + n * w0, end + n * w1, end - n * w1, o - n * w0])


## Is pt (radius pad) inside the marked wedge?
static func lunge_hits(e: SimEnemy, pt: Vector2, pad := 0.0) -> bool:
	var o := Vector2(e.ox, e.oy)
	var dir := Vector2(e.lx, e.ly)
	var v := pt - o
	var along := v.dot(dir)
	if along < -pad or along > ATK.lunge.len + pad:
		return false
	var k := clampf(along / ATK.lunge.len, 0.0, 1.0)
	return absf(v.cross(dir)) <= e.r * (1.0 + ATK.lunge.widen * k) + pad


## The rushing body: its reach grows exactly as the wedge widens, so it never hits outside it.
static func lunge_body_hits(e: SimEnemy, pt: Vector2, pad: float) -> bool:
	var traveled := Vector2(e.x - e.ox, e.y - e.oy).length()
	var k := clampf(traveled / ATK.lunge.len, 0.0, 1.0)
	return e.pos().distance_to(pt) < e.r * (1.0 + ATK.lunge.widen * k) + pad and lunge_hits(e, pt, pad)


static func pounce_hits(e: SimEnemy, pt: Vector2, pad: float) -> bool:
	return Vector2(e.ax, e.ay).distance_to(pt) < ATK.pounce.r + pad


static func sweep_hits(e: SimEnemy, pt: Vector2, pad: float) -> bool:
	var v := pt - e.pos()
	if v.length() > ATK.sweep.reach + pad:
		return false
	if v.length() < e.r + pad:
		return true # right under him
	return absf(Vector2(e.lx, e.ly).angle_to(v)) <= ATK.sweep.half + asin(clampf(pad / v.length(), 0.0, 1.0))


## The marker the world view draws for his current attack, or {} when none is shown.
## { shape: wedge | circle | arc, k: 0..1 progress toward impact, ... }
static func marker(e: SimEnemy) -> Dictionary:
	if not e.boss or e.st != "tell" and not (e.st == "act" and e.atk == "pounce"):
		return {}
	var k := 1.0
	if e.st == "tell":
		k = clampf(1.0 - e.wt / tell_time(e, e.atk), 0.0, 1.0)
	match e.atk:
		"lunge":
			return {"shape": "wedge", "k": k, "pts": lunge_wedge(e), "o": Vector2(e.ox, e.oy), "dir": Vector2(e.lx, e.ly), "len": ATK.lunge.len}
		"pounce":
			return {"shape": "circle", "k": k, "c": Vector2(e.ax, e.ay), "r": ATK.pounce.r}
		"sweep":
			return {"shape": "arc", "k": k, "c": e.pos(), "dir": Vector2(e.lx, e.ly), "r0": e.r, "r1": ATK.sweep.reach, "half": ATK.sweep.half}
	return {}
