## The sprite/animation layer. The world view never draws a character itself: it builds a pose
## and asks Art to draw it. Today every kind is a code-drawn placeholder; when the artist's
## pre-rendered 8-direction sprite sheets arrive, register a sheet painter for that kind
## (register()): the sim and the world view don't change.
##
## Pose: { kind, feet, lift, dir, anim, t, alpha, hit, frozen, s, hs }
##   feet   screen point where the character touches the ground (its collision center)
##   lift   screen pixels above the ground (airborne)
##   dir    facing on screen; painters mirror on dir.x
##   s      pixels per unit (1 in play; the visual-bible page draws at 1x and 2x)
##   hs     screen pixels per unit of height (the camera's pitch; 1 in top-down)
##   mono   optional Color: draw the whole figure in it (the silhouette check)
## Heights are in units: the Sleeper is HEIGHT.sleeper tall, everything else is relative to it.
class_name Art
extends RefCounted

## Planned animation set per character (CLAUDE.md: idle, run, dash, hit, death, cast where needed).
const ANIMS := {
	"sleeper": ["idle", "run", "dash", "hit", "death", "cast"],
	"baku": ["idle", "walk", "eat"],
	"wisp": ["idle", "run", "hit", "death"],
	"charger": ["idle", "run", "windup", "dash", "hit", "death"],
	"shusher": ["idle", "run", "shush", "hit", "death"],
	"snorer": ["idle", "run", "hit", "death"],
	"starer": ["idle", "run", "cast", "hit", "death"],
	# proposals for the Phase 2 roster (not in combat until Daniel approves)
	"mare": ["idle", "run", "tell", "charge", "hit", "death"],
	"oneiroi": ["idle", "tell", "shoot", "hit", "death"],
	"alp": ["idle", "tell", "press", "recover", "hit", "death"],
	"old_hag": ["idle", "tell", "hold", "hit", "death"],
	"makura_gaeshi": ["idle", "tell", "throw", "hit", "death"],
}

## Standing height in units. Sleeper = 1.0x (character sheet: ~6.5 heads);
## Baku = 0.65x at the shoulder (character sheet).
const SLEEPER_H := 40.0
const HEIGHT := {
	"sleeper": SLEEPER_H, "baku": SLEEPER_H * 0.65,
	"wisp": 30.0, "charger": 30.0, "shusher": 38.0, "snorer": 24.0, "starer": 34.0,
	"mare": 30.0, "oneiroi": 14.0, "alp": 22.0, "old_hag": 36.0, "makura_gaeshi": 20.0,
}

## kind -> Callable(ci: CanvasItem, pose: Dictionary)
var painters := {}


func _init() -> void:
	register("sleeper", _paint_sleeper)
	register("baku", _paint_baku)
	register("wisp", _paint_wisp)
	register("charger", _paint_charger)
	register("shusher", _paint_shusher)
	register("snorer", _paint_snorer)
	register("starer", _paint_starer)
	register("mare", _paint_mare)
	register("oneiroi", _paint_oneiroi)
	register("alp", _paint_alp)
	register("old_hag", _paint_old_hag)
	register("makura_gaeshi", _paint_makura)


func register(kind: String, painter: Callable) -> void:
	painters[kind] = painter


func draw(ci: CanvasItem, pose: Dictionary) -> void:
	painters[pose.kind].call(ci, pose)


## Height of a kind on screen, in pixels, for a pose (status markers sit above it).
static func top(kind: String, a: Dictionary) -> float:
	return HEIGHT.get(kind, 30.0) * a.get("s", 1.0) * a.get("hs", 1.0) + a.get("lift", 0.0)


## 8-way facing index for sprite sheets: 0 = east, counting clockwise (screen y points down).
static func dir8(v: Vector2) -> int:
	if v.length_squared() < 1e-6:
		return 0
	return posmod(roundi(v.angle() / (TAU / 8.0)), 8)


# ---------------- drawing helpers (units -> screen) ----------------
static func _m(a: Dictionary) -> float:
	var d: Vector2 = a.get("dir", Vector2.RIGHT)
	return -1.0 if d.x < -0.05 else 1.0


## Unit point (x forward, y up) -> screen point.
static func _p(a: Dictionary, x: float, y: float) -> Vector2:
	var s: float = a.get("s", 1.0)
	var lean: float = a.get("lean", 0.0)
	var feet: Vector2 = a.feet
	return feet + Vector2((x + y * lean) * s * _m(a), -y * s * a.get("hs", 1.0) - a.get("lift", 0.0))


static func _pts(a: Dictionary, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(_p(a, q.x, q.y))
	return out


static func _col(a: Dictionary, role: String, alpha := 1.0) -> Color:
	if a.has("mono"):
		return Color(a.mono, a.mono.a * alpha * a.get("alpha", 1.0))
	if a.get("hit", false):
		role = "fx_text"
	elif a.get("frozen", false) and role.begins_with("enemy"):
		role = "fx_ice"
	return ArtPalette.c(role, alpha * a.get("alpha", 1.0))


static func _outline(a: Dictionary) -> Color:
	if a.has("mono"):
		return a.mono
	return ArtPalette.c("shadow", 0.85 * a.get("alpha", 1.0))


static func _poly(ci: CanvasItem, a: Dictionary, pts: Array, role: String, outline := true) -> void:
	var sp := _pts(a, pts)
	ci.draw_colored_polygon(sp, _col(a, role))
	if outline:
		sp.append(sp[0])
		ci.draw_polyline(sp, _outline(a), 1.2 * a.get("s", 1.0), true)


static func _line(ci: CanvasItem, a: Dictionary, pts: Array, role: String, w: float) -> void:
	ci.draw_polyline(_pts(a, pts), _col(a, role), w * a.get("s", 1.0), true)


## A circle in units (stays round: radius scales with s only).
static func _circ(ci: CanvasItem, a: Dictionary, x: float, y: float, r: float, role: String, outline := true, alpha := 1.0) -> void:
	var c := _p(a, x, y)
	var rr: float = r * a.get("s", 1.0)
	ci.draw_circle(c, rr, _col(a, role, alpha))
	if outline:
		ci.draw_arc(c, rr, 0, TAU, 20, _outline(a), 1.2 * a.get("s", 1.0), true)


static func _ell(cx: float, cy: float, rx: float, ry: float, n := 16, a0 := 0.0, a1 := TAU) -> Array:
	var out := []
	for k in n:
		var t := lerpf(a0, a1, float(k) / (n - (0 if is_equal_approx(a1 - a0, TAU) else 1)))
		out.append(Vector2(cx + cos(t) * rx, cy + sin(t) * ry))
	return out


static func _eyes(ci: CanvasItem, a: Dictionary, x: float, y: float, gap: float, r: float, role := "enemy_glint") -> void:
	_circ(ci, a, x - gap, y, r, role, false)
	_circ(ci, a, x + gap, y, r, role, false)


# ---------------- the Sleeper (1.0x) ----------------
## Narrow human frame, asymmetric coat with a trailing hem, one luminous thread at the left wrist.
func _paint_sleeper(ci: CanvasItem, a0: Dictionary) -> void:
	var a := a0.duplicate()
	var t: float = a.get("t", 0.0)
	var anim: String = a.get("anim", "idle")
	var run := anim == "run" or anim == "dash"
	var ph := sin(t * 12.0) if run else 0.0
	var sway := sin(t * 3.0) * 1.2 + (3.0 if run else 0.0) + (4.0 if anim == "dash" else 0.0)
	if anim == "dash":
		a.lean = 0.25
		# afterimages: delayed silhouettes
		for k in [2, 1]:
			var g := a.duplicate()
			g.feet = (a.feet as Vector2) - Vector2(_m(a) * 9.0 * k * a.get("s", 1.0), 0)
			g.alpha = a.get("alpha", 1.0) * 0.22
			_poly(ci, g, [Vector2(-5, 33), Vector2(5, 33), Vector2(6, 14), Vector2(-14, 4)], "sleeper_coat", false)
	# legs
	_poly(ci, a, [Vector2(-3.5, 17), Vector2(-0.5, 17), Vector2(-0.5 + ph * 4.0, 0), Vector2(-3.8 + ph * 4.0, 0)], "sleeper_trousers")
	_poly(ci, a, [Vector2(0.5, 17), Vector2(3.5, 17), Vector2(3.8 - ph * 4.0, 0), Vector2(0.5 - ph * 4.0, 0)], "sleeper_trousers")
	# back arm and the luminous thread at the left wrist
	_line(ci, a, [Vector2(-3, 31), Vector2(-5.5 - ph * 2.0, 20)], "sleeper_coat", 2.6)
	var w := Vector2(-5.5 - ph * 2.0, 20)
	_line(ci, a, [w, w + Vector2(-3, 1.5 + sin(t * 5.0)), w + Vector2(-6.5, -0.5 + sin(t * 5.0 + 1.0) * 1.5), w + Vector2(-10, 1 + sin(t * 5.0 + 2.0) * 2.0)], "sleeper_thread", 1.4)
	_circ(ci, a, w.x, w.y, 1.1, "sleeper_thread", false)
	# coat: short in front, long trailing hem behind
	_poly(ci, a, [Vector2(-4.5, 33), Vector2(4.5, 33), Vector2(6, 22), Vector2(6.5, 14.5), Vector2(2, 15.5),
		Vector2(-3, 12), Vector2(-8, 7), Vector2(-13.0 - sway, 3.5 + sway * 0.3), Vector2(-7.5, 15), Vector2(-6, 25)], "sleeper_coat")
	# ivory shirt at the collar
	_poly(ci, a, [Vector2(-2.2, 33), Vector2(2.4, 33), Vector2(0.4, 26.5)], "sleeper_shirt", false)
	# front arm
	_line(ci, a, [Vector2(3, 31), Vector2(5.5 + ph * 2.0, 20.5)], "sleeper_coat", 2.8)
	# head and hair
	_circ(ci, a, 0.5, 36.6, 3.4, "sleeper_shirt")
	_poly(ci, a, _ell(0.5, 36.6, 3.6, 3.6, 9, PI * 0.45, PI * 1.25), "sleeper_trousers", false)


# ---------------- Baku (0.65x at the shoulder) ----------------
## Round compact quadruped: curled trunk, rounded ears, broad paws, cream and blue-grey quilt,
## lavender mane, crescent charm, amber throat glow.
func _paint_baku(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var walk: bool = a.get("anim", "idle") == "walk"
	var ph := sin(t * 8.0) if walk else 0.0
	# legs with broad paws
	for i in 4:
		var x: float = [-12.0, -5.0, 5.0, 11.0][i]
		var o := ph * (1.5 if i % 2 == 0 else -1.5)
		_poly(ci, a, [Vector2(x - 2.5 + o, 10), Vector2(x + 2.5 + o, 10), Vector2(x + 2.6 + o, 2), Vector2(x - 2.6 + o, 2)], "baku_coat")
		_poly(ci, a, _ell(x + o, 1.4, 3.6, 1.6, 10), "baku_cream")
	# body: blue-grey quilt, cream belly
	_poly(ci, a, _ell(-1, 15.5, 16, 10.5, 20), "baku_coat")
	_poly(ci, a, _ell(0, 11.5, 12, 4.5, 14, 0, PI), "baku_cream", false)
	for k in 3:
		var x := -10.0 + k * 7.0
		_line(ci, a, [Vector2(x, 23), Vector2(x + 3, 18), Vector2(x, 13)], "baku_cream", 0.8)
	# lavender mane along the neck and back
	_poly(ci, a, [Vector2(-9, 25), Vector2(-4, 27.5), Vector2(1, 26.5), Vector2(6, 28.5), Vector2(10, 26.5), Vector2(8, 22), Vector2(-6, 23.5)], "baku_mane")
	# head, rounded ears, curled trunk
	_poly(ci, a, _ell(8.0, 25.0, 3.6, 4.2, 12), "baku_coat")
	_circ(ci, a, 13, 20, 7.0, "baku_cream")
	_line(ci, a, [Vector2(19, 19), Vector2(21.5, 14), Vector2(20.5, 10), Vector2(18, 9.5), Vector2(17, 11.5), Vector2(18.5, 12.5)], "baku_cream", 2.6)
	_circ(ci, a, 15, 21.5, 0.9, "shadow", false)
	# amber throat glow and the crescent charm
	_circ(ci, a, 14, 13.5, 2.6 + sin(t * 2.0) * 0.4, "baku_glow", false, 0.55)
	_line(ci, a, _ell(9, 12, 2.2, 2.2, 8, PI * 0.35, PI * 1.65), "baku_cream", 1.3)


# ---------------- placeholder enemies (to be replaced by the Phase 2 roster) ----------------
func _paint_wisp(ci: CanvasItem, a: Dictionary) -> void:
	var b := a.duplicate()
	b.lift = a.get("lift", 0.0) + (6.0 + sin(a.get("t", 0.0) * 3.0) * 2.0) * a.get("s", 1.0) * a.get("hs", 1.0)
	_poly(ci, b, [Vector2(0, 24), Vector2(7, 14), Vector2(6, 6), Vector2(0, 2), Vector2(-6, 6), Vector2(-7, 14)], "enemy_smoke")
	_eyes(ci, b, 1, 12, 2.4, 1.3)


func _paint_charger(ci: CanvasItem, a0: Dictionary) -> void:
	var a := a0.duplicate()
	var wind: bool = a.get("anim", "") == "windup"
	a.lean = 0.35 if a.get("anim", "") == "dash" else (-0.1 if wind else 0.15)
	var crouch := 0.8 if wind else 1.0
	_poly(ci, a, [Vector2(-3, 0), Vector2(-1, 0), Vector2(-1, 9), Vector2(-3, 9)], "enemy_body")
	_poly(ci, a, [Vector2(2, 0), Vector2(4, 0), Vector2(4, 9), Vector2(2, 9)], "enemy_body")
	_poly(ci, a, [Vector2(-8, 9), Vector2(9, 9), Vector2(13, 26 * crouch), Vector2(-4, 22 * crouch)], "enemy_body")
	_poly(ci, a, [Vector2(9, 24 * crouch), Vector2(17, 30 * crouch), Vector2(12, 21 * crouch)], "threat" if wind else "enemy_accent")
	_eyes(ci, a, 8, 20 * crouch, 1.8, 1.2)


func _paint_shusher(ci: CanvasItem, a: Dictionary) -> void:
	_poly(ci, a, [Vector2(-7, 0), Vector2(7, 0), Vector2(4, 30), Vector2(0, 38), Vector2(-4, 30)], "enemy_cloth")
	_poly(ci, a, _ell(0.5, 28, 3.2, 3.6, 10), "enemy_body", false)
	_eyes(ci, a, 0.5, 28.5, 1.4, 0.8)
	_line(ci, a, [Vector2(5, 22), Vector2(3, 27)], "enemy_glint", 1.6)


func _paint_snorer(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var breath := 1.0 + sin(t * 2.5) * 0.06
	_poly(ci, a, _ell(0, 10 * breath, 11, 10 * breath, 18), "enemy_smoke")
	_line(ci, a, [Vector2(-5, 13), Vector2(-2, 12)], "enemy_body", 1.4)
	_line(ci, a, [Vector2(2, 12), Vector2(5, 13)], "enemy_body", 1.4)
	var z := 22.0 + fmod(t * 8.0, 6.0)
	_line(ci, a, [Vector2(7, z), Vector2(11, z), Vector2(7, z - 4), Vector2(11, z - 4)], "enemy_glint", 1.4)


func _paint_starer(ci: CanvasItem, a: Dictionary) -> void:
	_poly(ci, a, [Vector2(-6, 0), Vector2(6, 0), Vector2(5, 26), Vector2(0, 34), Vector2(-5, 26)], "enemy_body")
	_circ(ci, a, 0, 23, 5.0, "enemy_glint")
	var d: Vector2 = a.get("dir", Vector2.RIGHT)
	_circ(ci, a, absf(d.x) * 2.0, 23 - d.y * 1.5, 2.2, "threat" if a.get("anim", "") == "cast" else "enemy_body", false)


# ---------------- Phase 2 proposals (sheet only until approved) ----------------
## Mare: a lean, forward-hunched rider whose one exaggerated feature is a huge streaming
## mane, so the silhouette reads as a comet. Tell: countdown ticks over the head.
func _paint_mare(ci: CanvasItem, a0: Dictionary) -> void:
	var a := a0.duplicate()
	var t: float = a.get("t", 0.0)
	var tell: bool = a.get("anim", "") == "tell"
	a.lean = 0.3
	var flow := sin(t * 4.0) * 1.5
	_poly(ci, a, [Vector2(-2, 14), Vector2(-26, 24 + flow), Vector2(-34, 14 - flow), Vector2(-24, 10), Vector2(-30, 3 + flow), Vector2(-6, 8)], "enemy_cloth")
	_poly(ci, a, [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 10), Vector2(-1, 10)], "enemy_body")
	_poly(ci, a, [Vector2(-6, 10), Vector2(6, 10), Vector2(9, 20), Vector2(0, 23)], "enemy_body")
	_poly(ci, a, _ell(9, 22, 3.4, 3.0, 10), "enemy_body")
	_eyes(ci, a, 10, 22.5, 1.3, 0.8)
	if tell:
		var k := fmod(t, 1.5) / 1.5
		for i in 3:
			_line(ci, a, [Vector2(-4 + i * 5, 30), Vector2(-4 + i * 5, 34)], "threat" if float(i) / 3.0 < k else "enemy_smoke", 1.6)


## Oneiroi: tiny teardrop bodies; the exaggerated feature is oversized moth wings.
## Tell: wings fold shut and the copied Cast shows on the chest.
func _paint_oneiroi(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var tell: bool = a.get("anim", "") == "tell"
	var spread := 0.25 if tell else 1.0 + sin(t * 14.0) * 0.15
	for k in 3:
		var b := a.duplicate()
		var off := [Vector2(0, 0), Vector2(-16, -6), Vector2(14, -10)][k] as Vector2
		b.feet = (a.feet as Vector2) + Vector2(off.x, 0) * a.get("s", 1.0)
		b.lift = a.get("lift", 0.0) + (10.0 + sin(t * 3.0 + k) * 2.0 - off.y) * a.get("s", 1.0) * a.get("hs", 1.0)
		_poly(ci, b, [Vector2(0, 0), Vector2(-11 * spread, 9), Vector2(-9 * spread, -3)], "enemy_cloth")
		_poly(ci, b, [Vector2(0, 0), Vector2(11 * spread, 9), Vector2(9 * spread, -3)], "enemy_cloth")
		_poly(ci, b, [Vector2(0, 6), Vector2(2.2, 1), Vector2(0, -2.5), Vector2(-2.2, 1)], "enemy_body")
		_circ(ci, b, 0, 4, 0.8, "enemy_glint", false)
		if tell and k == 0:
			CardIcons.draw(ci, "rain", false, _p(b, 0, -7), 8.0 * a.get("s", 1.0), _col(b, "threat"), 1.0)


## Alp: low, wide crouch; the exaggerated feature is a huge flat disc hat.
## Tell: the hat tips up and the pressure cone's outline fills. Recovery: the hat falls askew.
func _paint_alp(ci: CanvasItem, a: Dictionary) -> void:
	var anim: String = a.get("anim", "idle")
	var tip := 10.0 if anim == "tell" else (-6.0 if anim == "recover" else 0.0)
	_poly(ci, a, [Vector2(-10, 0), Vector2(-6, 0), Vector2(-4, 7), Vector2(4, 7), Vector2(6, 0), Vector2(10, 0), Vector2(8, 12), Vector2(-8, 12)], "enemy_body")
	_eyes(ci, a, 3, 10, 1.6, 0.8)
	var hat := []
	for k in 16:
		var th := TAU * k / 16.0
		hat.append(Vector2(cos(th) * 17.0, 15.5 + sin(th) * 3.0 + cos(th) * tip * 0.6))
	_poly(ci, a, hat, "enemy_cloth")
	_poly(ci, a, _ell(0, 17.5 + tip * 0.1, 5, 4, 10, PI, TAU), "enemy_cloth")


## Old Hag: a shrouded, faceless, hunched shape; the exaggerated feature is very long arms
## that drag along the ground. Tell: the arms plant and a ring stitches outward from her.
func _paint_old_hag(ci: CanvasItem, a0: Dictionary) -> void:
	var a := a0.duplicate()
	var tell: bool = a.get("anim", "") == "tell"
	a.lean = 0.12
	var reach := 22.0 if tell else 16.0
	_poly(ci, a, [Vector2(-8, 0), Vector2(8, 0), Vector2(7, 22), Vector2(2, 34), Vector2(-5, 33), Vector2(-9, 20)], "enemy_body")
	_poly(ci, a, _ell(1, 30, 6, 6, 12), "enemy_cloth")
	_line(ci, a, [Vector2(5, 26), Vector2(reach * 0.6, 14), Vector2(reach, 1)], "enemy_body", 3.0)
	_line(ci, a, [Vector2(-5, 26), Vector2(-reach * 0.6, 14), Vector2(-reach, 1)], "enemy_body", 3.0)
	_line(ci, a, [Vector2(reach - 2, 0), Vector2(reach + 3, 0)], "enemy_glint", 1.4)
	_line(ci, a, [Vector2(-reach + 2, 0), Vector2(-reach - 3, 0)], "enemy_glint", 1.4)


## Makura-gaeshi: a small figure; the exaggerated feature is an oversized pillow carried
## overhead. Tell: the pillow lifts and turns, showing a flip arrow (the target slot is marked).
func _paint_makura(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var tell: bool = a.get("anim", "") == "tell"
	var lift := 5.0 if tell else 0.0
	var rot := sin(t * 6.0) * 0.35 if tell else 0.0
	_poly(ci, a, [Vector2(-4, 0), Vector2(4, 0), Vector2(3, 10), Vector2(-3, 10)], "enemy_body")
	_poly(ci, a, _ell(0, 12, 3.6, 3.6, 10), "enemy_body")
	_eyes(ci, a, 1, 12.5, 1.3, 0.7)
	_line(ci, a, [Vector2(-3, 9), Vector2(-6, 15 + lift)], "enemy_body", 1.6)
	_line(ci, a, [Vector2(3, 9), Vector2(6, 15 + lift)], "enemy_body", 1.6)
	var pil := []
	for k in 12:
		var th := TAU * k / 12.0
		var v := Vector2(cos(th) * 13.0, sin(th) * 4.5).rotated(rot)
		pil.append(Vector2(v.x, 19.5 + lift + v.y))
	_poly(ci, a, pil, "enemy_glint")
	if tell:
		var c := 19.5 + lift
		_line(ci, a, [Vector2(-6, c - 1.5), Vector2(6, c - 1.5), Vector2(3.5, c + 0.5)], "threat", 1.4)
		_line(ci, a, [Vector2(6, c + 1.8), Vector2(-6, c + 1.8), Vector2(-3.5, c - 0.2)], "threat", 1.4)
