## The Pursuit realm's hazards (Daniel, Dec 2): Falling Memory, Unstable Floor, Chasing Shadow.
## Every hazard is telegraphed on the ground first (bright edge plus a shape; crimson only while it
## threatens) and is avoidable: step out, dash through it (the dash's invulnerability counts) or,
## for the band, slip through its gap. Each room lists the hazards it uses in design/realms.json
## ("hazards"). Phobetor's room uses them too, slower and one at a time (Daniel, Dec 2).
## Falling Memory and Unstable Floor also hurt enemies caught in them: luring is allowed.
##   falling_memory  a marked circle where the Sleeper stood; an old object lands in it
##   unstable_floor  a tile patch under the Sleeper cracks, then erupts for a moment
##   chasing_shadow  a band that sweeps the whole courtyard, with one gap of light in it
## A hazard is a dictionary in World.perils: { kind, st: tell | act, t, max, hit, ... }.
## Small Baku eats one hazard per room that would have hit the Sleeper (World.peril_strikes).
class_name DreamHazards
extends RefCounted

const KINDS := ["falling_memory", "unstable_floor", "chasing_shadow"]
const LABELS := {"falling_memory": "Falling Memory", "unstable_floor": "Unstable Floor", "chasing_shadow": "Chasing Shadow"}
## Seconds: tells, eruptions; ground units: sizes; dmg is to enemies (the Sleeper loses one heart).
## every / max_active are defaults: a room can set its own ("hazard_every", "hazard_max").
## ramp: the longer a room goes uncleared, the sooner hazards come. After `after` seconds of
## fighting the gap between hazards shrinks, reaching `min` times as long at `full` seconds.
const HAZ := {
	"first": 4.0,
	"every": Vector2(5.5, 8.5),
	"max_active": 2,
	"ramp": {"after": 15.0, "full": 60.0, "min": 0.4},
	"falling_memory": {"tell": 1.2, "r": 42.0, "dmg": 14.0, "fade": 0.35},
	"unstable_floor": {"tell": 1.4, "act": 0.45, "tiles": 2, "dmg": 10.0},
	"chasing_shadow": {"tell": 1.3, "speed": 125.0, "width": 26.0, "gap": 76.0, "inset": 30.0},
}


## Count down to the next hazard and run the live ones. Only while the room is being fought.
static func update(w: World, dt: float) -> void:
	var fighting := not (w.enemies.is_empty() and w.spawn_q.is_empty())
	if fighting and not w.peril_kinds.is_empty():
		w.peril_time += dt
		w.peril_cd -= dt
		if w.peril_cd <= 0.0:
			w.peril_cd = w.rnd(w.peril_every.x, w.peril_every.y) * pace(w.peril_time)
			if w.perils.size() < w.peril_max:
				var pool: Array = w.peril_kinds.filter(func(k): return k != "chasing_shadow" or not w.perils.any(func(h): return h.kind == k))
				if not pool.is_empty():
					spawn(w, pool[w.rng.int_n(pool.size())])
	var keep: Array = []
	for h in w.perils:
		_tick(w, h, dt)
		if w.phase != "play":
			return
		if h.t > 0.0 and not h.get("eaten", false):
			keep.append(h)
	w.perils = keep


## How much of the usual gap between hazards is left after `t` seconds of fighting a room.
static func pace(t: float) -> float:
	var r: Dictionary = HAZ.ramp
	return lerpf(1.0, r.min, clampf((t - r.after) / (r.full - r.after), 0.0, 1.0))


## Start a hazard aimed at where the Sleeper is now.
static func spawn(w: World, kind: String) -> Dictionary:
	var P := w.P
	var h := {"kind": kind, "st": "tell", "hit": false}
	match kind:
		"falling_memory":
			var c: Dictionary = HAZ.falling_memory
			h.merge({"t": c.tell, "max": c.tell, "r": c.r,
				"x": clampf(P.x, c.r * 0.5, w.W - c.r * 0.5), "y": clampf(P.y, c.r * 0.5, w.FL - c.r * 0.5)})
		"unstable_floor":
			var c: Dictionary = HAZ.unstable_floor
			var tile: float = w.arena.tile if w.arena != null else 40.0
			var size: float = tile * c.tiles
			var x0 := clampf(roundf((P.x - size / 2.0) / tile) * tile, 0.0, w.W - size)
			var y0 := clampf(roundf((P.y - size / 2.0) / tile) * tile, 0.0, w.FL - size)
			h.merge({"t": c.tell, "max": c.tell, "rect": Rect2(x0, y0, size, size)})
		"chasing_shadow":
			var c: Dictionary = HAZ.chasing_shadow
			# a vertical band sweeps along x, or a horizontal one along y; it starts at the far edge
			var along_x := w.rng.next() < 0.5
			var span: float = w.W if along_x else w.FL
			var cross: float = w.FL if along_x else w.W
			var me: float = P.x if along_x else P.y
			var dir := -1.0 if me < span / 2.0 else 1.0
			# inset from the wall so its tell is on the floor, not hidden by the wall art
			var start: float = span - c.width / 2.0 - c.inset if dir < 0.0 else c.width / 2.0 + c.inset
			h.merge({"t": c.tell, "max": c.tell, "axis": "x" if along_x else "y", "dir": dir, "pos": start,
				"span": span, "gap_c": w.rnd(c.gap / 2.0 + 20.0, cross - c.gap / 2.0 - 20.0)})
	w.perils.append(h)
	return h


static func _tick(w: World, h: Dictionary, dt: float) -> void:
	h.t -= dt
	match h.kind:
		"falling_memory":
			if h.st == "tell" and h.t <= 0.0:
				# impact: the memory lands, then its dust fades (drawing only)
				h.st = "act"
				h.t = HAZ.falling_memory.fade
				w.rings.append({"x": h.x, "y": h.y, "r": h.r, "t": 0.35, "col": ArtPalette.c("fx_stone")})
				w.part(h.x, h.y, ArtPalette.c("fx_stone"), 150.0, 12)
				w.shake = maxf(w.shake, 0.18)
				for e in w.within(Vector2(h.x, h.y), h.r):
					w.hurt(e, HAZ.falling_memory.dmg, true)
				if touches(w, h, w.P.pos()):
					w.peril_strikes(h)
		"unstable_floor":
			if h.st == "tell" and h.t <= 0.0:
				h.st = "act"
				h.t = HAZ.unstable_floor.act
				var r: Rect2 = h.rect
				w.part(r.get_center().x, r.get_center().y, ArtPalette.c("fx_stone"), 130.0, 14)
				w.shake = maxf(w.shake, 0.15)
				for e in w.enemies:
					if w.live(e) and e.air <= 0.0 and r.has_point(e.pos()):
						w.hurt(e, HAZ.unstable_floor.dmg, true)
			if h.st == "act" and h.t > 0.0 and not h.hit and touches(w, h, w.P.pos()):
				w.peril_strikes(h)
		"chasing_shadow":
			if h.st == "tell":
				if h.t <= 0.0:
					h.st = "act"
					h.t = 1e9 # sweeps until it leaves the courtyard
				return
			h.pos += h.dir * HAZ.chasing_shadow.speed * dt
			var w2: float = HAZ.chasing_shadow.width / 2.0
			if h.pos < -w2 or h.pos > h.span + w2:
				h.t = 0.0
				return
			if not h.hit and touches(w, h, w.P.pos()):
				w.peril_strikes(h)


## Would this hazard hit the Sleeper standing at pt right now?
static func touches(w: World, h: Dictionary, pt: Vector2) -> bool:
	var pad := w.P.r * 0.5
	match h.kind:
		"falling_memory":
			return h.st == "act" and pt.distance_to(Vector2(h.x, h.y)) < h.r + pad
		"unstable_floor":
			return h.st == "act" and (h.rect as Rect2).grow(pad * 0.5).has_point(pt)
		"chasing_shadow":
			if h.st != "act":
				return false
			var a: float = pt.x if h.axis == "x" else pt.y
			var cross: float = pt.y if h.axis == "x" else pt.x
			var in_band: bool = absf(a - h.pos) < HAZ.chasing_shadow.width / 2.0 + pad
			var in_gap: bool = absf(cross - h.gap_c) < HAZ.chasing_shadow.gap / 2.0 - pad
			return in_band and not in_gap
	return false


## Where the hazard meets the Sleeper (where small Baku bites it).
static func bite_point(w: World, h: Dictionary) -> Vector2:
	match h.kind:
		"falling_memory":
			return Vector2(h.x, h.y)
		"unstable_floor":
			return w.P.pos()
	return w.P.pos()


## 0..1 through the tell (for drawing).
static func tell_k(h: Dictionary) -> float:
	if h.st != "tell":
		return 1.0
	return clampf(1.0 - h.t / h.max, 0.0, 1.0)
