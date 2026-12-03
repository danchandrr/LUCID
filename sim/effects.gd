## Card behavior registries, keyed by card id (design/cards.json) and Dreamform id.
## Ported from src/sim/effects.ts. Adding a card means adding an entry here and a row in
## cards.json; the Loop engine never changes.
## `k` is strength (1, or 0.6 for an Echo repeat). `o` is the origin point (the Sleeper,
## a Mirror Step reflection, or an inverted Mirror Step's target).
## Casts and Dreamforms return { target, point, affected } (what they hit) or null.
class_name Effects
extends RefCounted

## Dec 2: cards that would do nothing alone get a small fallback, always weaker than the real one.
const FALLBACK := {
	"freefall_slam": {"dmg": 8.0, "r": 60.0},        # Freefall, nothing airborne
	"rain_steam": {"dmg": 5.0, "r": 70.0},           # inverted Rain, nothing soaked
	"frost_burst": {"dmg": 6.0, "r": 80.0, "chill": 1.0},  # inverted Frost, nothing frozen
	"updraft_pin": {"pin": 0.5},                     # inverted Updraft, nothing airborne
	"footfall_shield": {"time": 1.0},                # inverted Footfall after standing still
	"catchup_floor": {"min": 0.15},                  # Catchup at the end where it would refill 0%
}

var C_FALLBACK: Color = ArtPalette.c("fx_dud")

var casts := {}
var payoffs := {}
var forms := {}


func _init() -> void:
	casts = {
		"moth_swarm": moth_swarm, "rain": rain, "frost": frost, "lamp": lamp,
		"falling_piano": falling_piano, "mirror_step": mirror_step, "updraft": updraft,
		"freefall": freefall, "milktooth": milktooth, "spit": spit, "wrongway": wrongway,
		"heavyfoot": heavyfoot, "pursuit": pursuit, "footfall": footfall,
	}
	payoffs = {
		"avalanche": avalanche, "first_light": first_light, "hallways": hallways, "catchup": catchup,
	}
	forms = {
		"ice_rink": ice_rink, "moth_lantern": moth_lantern, "encore": encore,
		"grand_finale": grand_finale, "skyfall": skyfall, "ivory_hail": ivory_hail,
		"tooth_fairy": tooth_fairy, "neverwhere": neverwhere, "labyrinth": labyrinth,
		"sleepwalker": sleepwalker, "undertow": undertow, "thin_ice": thin_ice,
	}


static func _res(target, point: Vector2, affected: Array) -> Dictionary:
	return {"target": target, "point": point, "affected": affected}


static func _at(p) -> Vector2:
	return Vector2(p.x, p.y)


## A weak fallback burst: damage in a radius, shown with a soft ring and a label.
static func _fallback_burst(w: World, center: Vector2, dmg: float, r: float, label: String, col: Color) -> Dictionary:
	w.rings.append({"x": center.x, "y": center.y, "r": r, "t": 0.35, "col": col})
	var hit := w.within(center, r)
	for e in hit:
		w.hurt(e, dmg)
	w.pop(w.P.x, w.P.y - 26, label, col)
	return _res(hit[0] if not hit.is_empty() else null, center, hit)


# ================= CASTS =================
func moth_swarm(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		for a in 4:
			w.orbs.append({"kind": "moth", "a": a * 1.57, "t": 3.0, "dmg": 6.0 * k, "rad": 44.0, "hp": 1, "x": w.P.x, "y": w.P.y, "lit": false})
		return null
	var tg: Array = []
	for a in 3:
		var t = w.nearest(o, func(e): return e.expo > 0.0 and not tg.has(e))
		if t == null:
			t = w.nearest(o, func(e): return not tg.has(e))
		if t == null:
			t = w.nearest(o)
		if t != null:
			tg.append(t)
		var ang := w.rnd(0, 6.28)
		w.proj.append({"kind": "moth", "x": o.x, "y": o.y, "vx": cos(ang) * 120.0, "vy": sin(ang) * 120.0, "t": 3.0,
			"hit": {}, "dmg": 8.0 * k * (1.0 + w.stitch_bonus("moth_swarm")), "r": 4.0, "col": ArtPalette.c("fx_light"), "homing": true, "home": t})
	return _res(tg[0] if not tg.is_empty() else null, _at(tg[0]) if not tg.is_empty() else o, tg)


func rain(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		var wet := w.enemies.filter(func(e): return w.live(e) and e.wet > 0.0 and World.dist(e, o) < 240.0)
		if wet.is_empty():
			# Fallback: a steam puff around the origin.
			return _fallback_burst(w, o, FALLBACK.rain_steam.dmg * k, FALLBACK.rain_steam.r, "steam puff", ArtPalette.c("fx_ivory"))
		for e in wet:
			e.wet = 0.0
			w.hurt(e, 14.0 * k)
			w.part(e.x, e.y, ArtPalette.c("fx_ivory"), 60.0, 6)
		return _res(wet[0], _at(wet[0]), wet)
	var t = w.nearest(o)
	var pt: Vector2 = _at(t) if t != null else o
	var hit := w.within(pt, 110.0)
	for e in hit:
		e.wet = 4.0 + w.stitch_bonus("rain")
	w.zones.append({"type": "rain", "x": pt.x, "y": pt.y, "r": 110.0, "t": 1.2, "max": 1.2})
	return _res(t, pt, hit)


func frost(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		var f := w.enemies.filter(func(e): return w.live(e) and e.fr > 0.0 and World.dist(e, o) < 260.0)
		if f.is_empty():
			# Fallback: a cold burst with a brief chill.
			var res := _fallback_burst(w, o, FALLBACK.frost_burst.dmg * k, FALLBACK.frost_burst.r, "cold burst", ArtPalette.c("fx_ice"))
			for e in res.affected:
				e.chill = maxf(e.chill, FALLBACK.frost_burst.chill)
			return res
		for e in f:
			e.fr = 0.0
			w.hurt(e, 22.0 * k)
			w.part(e.x, e.y, ArtPalette.c("fx_ice"), 130.0, 10)
		return _res(f[0], _at(f[0]), f)
	var hit := w.within(o, 110.0)
	for e in hit:
		e.chill = 2.0 + w.stitch_bonus("frost")
		if e.wet > 0.0:
			e.wet = 0.0
			e.fr = 1.5
		w.hurt(e, 3.0 * k)
	w.rings.append({"x": o.x, "y": o.y, "r": 110.0, "t": 0.35, "col": ArtPalette.c("fx_ice")})
	return _res(hit[0] if not hit.is_empty() else null, o, hit)


func lamp(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		w.P.hidden = maxf(w.P.hidden, 1.5 * k)
		w.pop(w.P.x, w.P.y - 26, "hidden", ArtPalette.c("fx_dud"))
		return null
	var t = w.nearest(o)
	var pt: Vector2 = _at(t) if t != null else o
	var hit := w.within(pt, 130.0)
	for e in hit:
		e.expo = 3.0 + w.stitch_bonus("lamp")
	w.zones.append({"type": "light", "x": pt.x, "y": pt.y, "r": 130.0, "t": 0.8, "max": 0.8})
	return _res(t, pt, hit)


func falling_piano(w: World, inv: bool, k: float, o: Vector2):
	var t = w.nearest(o)
	if t == null:
		w.pop(w.P.x, w.P.y - 26, "no target", ArtPalette.c("fx_text"))
		return null
	var pt := _at(t)
	if inv:
		var hit := w.within(pt, 60.0)
		for e in hit:
			e.air = 1.2
			w.hurt(e, 10.0 * k)
		w.rings.append({"x": pt.x, "y": pt.y, "r": 60.0, "t": 0.35, "col": ArtPalette.c("fx_stone")})
		return _res(t, pt, hit)
	w.pianos.append({"x": pt.x, "y": pt.y, "t": 0.4, "max": 0.4, "dmg": 30.0 * k * (1.0 + w.stitch_bonus("falling_piano")), "r": 55.0})
	return _res(t, pt, w.within(pt, 55.0))


func mirror_step(w: World, inv: bool, _k: float, _o: Vector2):
	var P := w.P
	if inv:
		w.origin_t = true
		w.pop(P.x, P.y - 26, "next Cast fires from its target", ArtPalette.c("fx_door"))
		return null
	var m := Vector2(P.fx, P.fy).length()
	if m == 0.0:
		m = 1.0
	var reach := 130.0 + w.stitch_bonus("mirror_step")
	w.origin = Vector2(w.clamp_x(P.x + P.fx / m * reach), w.clamp_y(P.y + P.fy / m * reach))
	w.refl = w.origin
	w.part(w.origin.x, w.origin.y, ArtPalette.c("fx_door"), 60.0, 8)
	return null


func updraft(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		var a := w.enemies.filter(func(e): return w.live(e) and e.air > 0.0)
		if a.is_empty():
			# Fallback: pin the nearest enemy briefly.
			var n = w.nearest(w.P)
			if n == null:
				w.pop(w.P.x, w.P.y - 26, "nothing airborne", ArtPalette.c("fx_wind"))
				return null
			n.pin = maxf(n.pin, FALLBACK.updraft_pin.pin * k)
			w.pop(w.P.x, w.P.y - 26, "pinned", C_FALLBACK)
			return _res(n, _at(n), [n])
		for e in a:
			e.air = 0.0
			e.pin = 1.5
			w.hurt(e, 8.0 * k)
		w.shake = 0.15
		return _res(a[0], _at(a[0]), a)
	var pref := w.prev_targets()
	pref.sort_custom(func(a, b): return World.dist(a, o) < World.dist(b, o))
	var t = pref[0] if not pref.is_empty() else w.nearest(o)
	if t == null:
		return null
	var hit := w.within(t, 90.0 + w.stitch_bonus("updraft"))
	for e in hit:
		e.air = 1.3
		w.hurt(e, 6.0 * k)
	w.part(t.x, t.y, ArtPalette.c("fx_wind"), 100.0, 10)
	return _res(t, _at(t), hit)


func freefall(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		var hit := w.within(o, 110.0, func(e): return not (e.air > 0.0))
		for e in hit:
			e.air = 1.0
		return _res(hit[0] if not hit.is_empty() else null, o, hit)
	var a := w.enemies.filter(func(e): return w.live(e) and e.air > 0.0)
	if a.is_empty():
		# Fallback: a slam around the Sleeper.
		var res := _fallback_burst(w, _at(w.P), FALLBACK.freefall_slam.dmg * k, FALLBACK.freefall_slam.r, "slam", ArtPalette.c("fx_stone"))
		w.shake = maxf(w.shake, 0.1)
		return res
	for e in a:
		e.air = 0.0
		w.hurt(e, 25.0 * k)
		w.ring(e.x, e.y, 60.0 + w.stitch_bonus("freefall"), 10.0 * k, ArtPalette.c("fx_stone"))
	w.shake = 0.25
	return _res(a[0], _at(a[0]), a)


func milktooth(w: World, inv: bool, k: float, o: Vector2):
	if inv:
		for a in 4:
			w.orbs.append({"kind": "tooth", "a": a * 1.57, "t": 4.0, "dmg": 5.0 * k, "rad": 34.0, "hp": 1, "x": w.P.x, "y": w.P.y, "lit": false})
		return null
	var p: Vector2
	if w.prev_cast != null:
		p = w.prev_cast.point
	else:
		var n = w.nearest(o)
		p = _at(n) if n != null else o
	for a in 5:
		var ang := w.rnd(0, 6.28)
		var r := w.rnd(10, 55)
		w.haz.append({"type": "tooth", "x": w.clamp_x(p.x + cos(ang) * r), "y": w.clamp_y(p.y + sin(ang) * r), "t": 5.0, "dmg": 9.0 * k * (1.0 + w.stitch_bonus("milktooth")), "r": 6.0})
	return _res(null, p, w.within(p, 55.0))


func spit(w: World, inv: bool, k: float, o: Vector2):
	var P := w.P
	if inv:
		for a in 10:
			var ang := a * 0.628
			w.proj.append({"kind": "shard", "x": P.x, "y": P.y, "vx": cos(ang) * 300.0, "vy": sin(ang) * 300.0, "t": 0.8,
				"hit": {}, "dmg": 6.0 * k, "r": 4.0, "col": ArtPalette.c("fx_ivory"), "block": true})
		return null
	var tg := w.prev_targets()
	if tg.is_empty():
		var t = w.nearest(o)
		if t != null:
			tg = [t]
	if tg.is_empty():
		return null
	for a in 6:
		var t = tg[a % tg.size()]
		w.shoot(o.x, o.y, t.x + w.rnd(-8, 8), t.y + w.rnd(-8, 8), {"kind": "shard", "dmg": 6.0 * k * (1.0 + w.stitch_bonus("spit")), "col": ArtPalette.c("fx_ivory"), "sp": 380.0})
	return _res(tg[0], _at(tg[0]), tg)


func wrongway(w: World, inv: bool, k: float, o: Vector2):
	var P := w.P
	if inv:
		var hit := w.within(P, 130.0 + w.stitch_bonus("wrongway"))
		for e in hit:
			w.door(e.x, e.y)
			var x := 0.0
			var y := 0.0
			var g := 0
			while true:
				x = w.rnd(20, w.W - 20)
				y = w.rnd(20, w.FL - 20)
				g += 1
				if not (Vector2(x - P.x, y - P.y).length() < 220.0 and g < 20):
					break
			e.x = x
			e.y = y
			e.stun = 0.3
			w.door(x, y)
		return _res(hit[0] if not hit.is_empty() else null, o, hit)
	var a = w.prev_target(o)
	if a == null:
		return null
	var others := w.alive().filter(func(e): return e != a)
	var b = others[w.rng.int_n(others.size())] if not others.is_empty() else null
	w.door(a.x, a.y)
	if b != null:
		w.door(b.x, b.y)
		var tx: float = a.x
		var ty: float = a.y
		a.x = b.x; a.y = b.y; b.x = tx; b.y = ty
		w.hurt(b, 8.0 * k)
		b.stun = 0.5
	else:
		a.x = w.rnd(20, w.W - 20)
		a.y = w.rnd(20, w.FL - 20)
		w.door(a.x, a.y)
	w.hurt(a, 8.0 * k)
	a.stun = 0.5
	return _res(a, _at(a), [a, b] if b != null else [a])


func heavyfoot(w: World, inv: bool, _k: float, _o: Vector2):
	var P := w.P
	if inv:
		var e = w.nearest(P)
		var dx := P.fx
		var dy := P.fy
		if e != null:
			dx = P.x - e.x
			dy = P.y - e.y
		var m := Vector2(dx, dy).length()
		if m == 0.0:
			m = 1.0
		P.lurch = 0.25
		P.lx = dx / m
		P.ly = dy / m
		P.inv = maxf(P.inv, 0.25)
		return null
	# Dec 2: the slow now lasts until the Loop ends (cleared on the "cycle" event).
	var radius := 170.0 + w.stitch_bonus("heavyfoot")
	var hit := w.within(P, radius)
	for e in hit:
		e.heavy = 1
	w.rings.append({"x": P.x, "y": P.y, "r": radius, "t": 0.35, "col": ArtPalette.c("fx_heavy")})
	return _res(hit[0] if not hit.is_empty() else null, _at(P), hit)


func pursuit(w: World, inv: bool, k: float, o: Vector2):
	var P := w.P
	if inv:
		w.allies.append({"type": "decoy", "x": P.x, "y": P.y, "t": 2.5})
		w.pop(P.x, P.y - 26, "decoy!", ArtPalette.c("fx_text"))
		return null
	var t = w.prev_target(o)
	w.allies.append({"type": "shadow", "x": o.x, "y": o.y, "t": 3.0 + w.stitch_bonus("pursuit"), "target": t, "dmg": 10.0 * k})
	return _res(t, _at(t) if t != null else o, [t] if t != null else [])


func footfall(w: World, inv: bool, k: float, _o: Vector2):
	var P := w.P
	var tr: Array = w.last_trail
	var moved: bool = tr.size() > 1 and (tr.back() - tr[0]).length() > 20.0
	if inv:
		if moved:
			w.give_shield(0.0)
			w.pop(P.x, P.y - 26, "shield", ArtPalette.c("lucid"))
		else:
			# Fallback: a brief shield even after standing still.
			w.give_shield(FALLBACK.footfall_shield.time * k)
			w.pop(P.x, P.y - 26, "brief shield", C_FALLBACK)
		return null
	var pts: Array = w.sample_pts(tr, 5) if moved else [_at(P)]
	for j in pts.size():
		var p: Vector2 = pts[j]
		w.haz.append({"type": "foot", "x": p.x, "y": p.y, "t": 0.35 + j * 0.06, "dmg": 12.0 * k, "r": 40.0 + w.stitch_bonus("footfall")})
	return _res(null, pts.back(), [])


# ================= PAYOFFS =================
func avalanche(w: World, inv: bool, k: float, ev: Dictionary) -> void:
	var P := w.P
	var c: int = 1 + (ev.casts_after if inv else ev.casts_before)
	for a in c:
		var al := w.alive()
		var t = al[w.rng.int_n(al.size())] if not al.is_empty() else null
		var ang: float = atan2(t.y - P.y, t.x - P.x) + w.rnd(-0.25, 0.25) if t != null else w.rnd(0, 6.28)
		w.proj.append({"kind": "boulder", "x": P.x, "y": P.y, "vx": cos(ang) * 300.0, "vy": sin(ang) * 300.0, "t": 1.6,
			"hit": {}, "dmg": 12.0 * k * (1.0 + (0.0 if inv else w.stitch_bonus("avalanche"))), "r": 9.0, "col": ArtPalette.c("fx_stone"), "pierce": true})
	w.pop(P.x, P.y - 30, "Avalanche ×%d" % c, ArtPalette.c("kind_payoff"))
	w.shake = 0.12


func first_light(w: World, inv: bool, k: float, ev: Dictionary) -> void:
	var P := w.P
	var n: int = ev.loop_length
	var i: int = ev.slot
	if inv:
		var d := (3.0 if i == n - 1 else 1.0) * k
		P.hidden = maxf(P.hidden, d)
		w.pop(P.x, P.y - 30, "Darkness %.1fs" % d, ArtPalette.c("fx_dud"))
		return
	var d := 5.0 + w.stitch_bonus("first_light") if i == 0 else 2.0
	for e in w.within(P, 240.0):
		e.expo = d
		w.hurt(e, 5.0 * k, true)
	w.flash = 0.25
	w.pop(P.x, P.y - 30, "First Light %ds" % int(d), ArtPalette.c("fx_light"))


func hallways(w: World, inv: bool, k: float, ev: Dictionary) -> void:
	var P := w.P
	var hops: int = 1 + (ev.casts_after if inv else ev.casts_before)
	var from := _at(P)
	var hit := {}
	w.door(P.x, P.y)
	for h in hops:
		var t = w.nearest(from, func(e): return not hit.has(e))
		if t == null:
			break
		hit[t] = true
		w.lines.append({"x1": from.x, "y1": from.y, "x2": t.x, "y2": t.y, "t": 0.4, "col": ArtPalette.c("fx_door")})
		w.door(t.x, t.y)
		w.hurt(t, 10.0 * k * (1.0 + (0.0 if inv else w.stitch_bonus("hallways"))))
		from = _at(t)
	w.pop(P.x, P.y - 30, "Hallways ×%d" % hops, ArtPalette.c("kind_payoff"))


func catchup(w: World, inv: bool, k: float, ev: Dictionary) -> void:
	var P := w.P
	var n: int = ev.loop_length
	var i: int = ev.slot
	var f := 1.0
	if n > 1:
		f = float(n - 1 - i) / (n - 1) if inv else float(i) / (n - 1)
	# Fallback: never refill 0% at the "wrong" end of the Loop.
	f = maxf(f, FALLBACK.catchup_floor.min)
	P.dcd = maxf(0.0, P.dcd - 1.5 * f * k * (1.0 + (0.0 if inv else w.stitch_bonus("catchup"))))
	w.pop(P.x, P.y - 30, "Dash %d%%" % roundi(f * 100.0), ArtPalette.c("kind_payoff"))


# ================= DREAMFORMS =================
func ice_rink(w: World, o: Vector2):
	w.zones.append({"type": "ice", "x": o.x, "y": o.y, "r": 125.0, "t": 3.0, "max": 3.0})
	var hit := w.ring(o.x, o.y, 125.0, 10.0, ArtPalette.c("fx_ice"))
	return _res(hit[0] if not hit.is_empty() else null, o, hit)


func moth_lantern(w: World, _o: Vector2):
	for a in 6:
		w.orbs.append({"kind": "moth", "a": a * 1.05, "t": 4.0, "dmg": 9.0, "rad": 46.0, "hp": 3, "lit": true, "x": w.P.x, "y": w.P.y})
	return null


func encore(w: World, o: Vector2):
	var t = w.nearest(o)
	if t == null:
		return null
	w.pianos.append({"x": t.x - 20.0, "y": t.y, "t": 0.35, "max": 0.35, "dmg": 30.0, "r": 55.0})
	w.pianos.append({"x": t.x + 20.0, "y": t.y, "t": 0.5, "max": 0.5, "dmg": 30.0, "r": 55.0})
	return _res(t, _at(t), w.within(t, 55.0))


func grand_finale(w: World, o: Vector2):
	var t = w.nearest(o)
	if t == null:
		return null
	var hit := w.within(t, 110.0)
	for e in hit:
		e.air = 1.4
	w.pianos.append({"x": t.x, "y": t.y, "t": 0.45, "max": 0.45, "dmg": 35.0, "r": 110.0})
	return _res(t, _at(t), hit)


func skyfall(w: World, o: Vector2):
	var t = w.nearest(o)
	if t == null:
		return null
	var hit := w.within(t, 140.0)
	for e in hit:
		e.air = 0.6
	w.queue.append({"t": 0.5, "f": func():
		for e in hit:
			if not w.live(e):
				continue
			e.air = 0.0
			w.hurt(e, 30.0)
			w.ring(e.x, e.y, 70.0, 15.0, ArtPalette.c("fx_stone"))
		w.shake = 0.3
	})
	return _res(t, _at(t), hit)


func ivory_hail(w: World, o: Vector2):
	var p: Vector2
	if w.prev_cast != null:
		p = w.prev_cast.point
	else:
		var n = w.nearest(o)
		p = _at(n) if n != null else o
	for a in 5:
		var x := p.x + w.rnd(-40, 40)
		var y := p.y + w.rnd(-40, 40)
		for b in 4:
			var ang := w.rnd(0, 6.28)
			w.proj.append({"kind": "shard", "x": x, "y": y, "vx": cos(ang) * 320.0, "vy": sin(ang) * 320.0, "t": 0.7,
				"hit": {}, "dmg": 9.0, "r": 4.0, "col": ArtPalette.c("fx_ice"), "pierce": true, "chill": 1.5})
	return _res(null, p, w.within(p, 80.0))


func tooth_fairy(w: World, _o: Vector2):
	w.allies.append({"type": "fairy", "x": w.P.x, "y": w.P.y - 30.0, "t": 4.0, "cd": 0.0})
	return null


func neverwhere(w: World, o: Vector2):
	var t = w.nearest(o)
	if t == null:
		return null
	var all := w.alive()
	all.sort_custom(func(a, b): return World.dist(a, t) < World.dist(b, t))
	var hit := all.slice(0, 3)
	for e in hit:
		w.door(e.x, e.y)
		e.ban = 2.5
		e.ban_to = Vector2(w.rnd(30, w.W - 30), w.rnd(30, w.FL - 30))
	return _res(t, _at(t), [])


func labyrinth(w: World, o: Vector2):
	var t = w.nearest(o)
	if t == null:
		return null
	var hit := w.within(t, 150.0).slice(0, 5)
	var ds: Array = []
	for j in 3:
		ds.append(Vector2(w.rnd(40, w.W - 40), w.rnd(40, w.FL - 40)))
	for e in hit:
		e.stun = 1.7
	for j in 3:
		var d: Vector2 = ds[j]
		w.queue.append({"t": 0.5 * (j + 1), "f": func():
			w.door(d.x, d.y)
			for e in hit:
				if not w.live(e):
					continue
				e.x = w.clamp_x(d.x + w.rnd(-25, 25))
				e.y = w.clamp_y(d.y + w.rnd(-25, 25))
				w.hurt(e, 10.0)
		})
	return _res(t, _at(t), hit)


func sleepwalker(w: World, _o: Vector2):
	w.allies.append({"type": "giant", "x": w.P.x, "y": w.P.y, "t": 3.0})
	return null


func undertow(w: World, _o: Vector2):
	var tr: Array = w.sample_pts(w.last_trail, 4) if w.last_trail.size() > 1 else [_at(w.P)]
	for p in tr:
		w.haz.append({"type": "whirl", "x": p.x, "y": p.y, "t": 3.0, "r": 80.0, "dmg": 3.0})
	return _res(null, tr[0], [])


func thin_ice(w: World, _o: Vector2):
	var tr: Array = w.last_trail if w.last_trail.size() > 1 else [_at(w.P)]
	var hit := {}
	for p in tr:
		for e in w.within(p, 26.0):
			hit[e] = true
	for e in hit.keys():
		w.hurt(e, 12.0, true)
		e.chill = 1.5
	w.haz.append({"type": "crack", "x": tr[0].x, "y": tr[0].y, "pts": tr.duplicate(), "t": 2.0, "dmg": 0.0, "r": 0.0})
	return _res(null, tr.back(), hit.keys())
