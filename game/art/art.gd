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
##   card, k  Oneiroi: the copied Cast and its wind-up progress (0..1)
##   shadow   Mare: also draw its stretched ground shadow (the world view draws it in play)
##   mono   optional Color: draw the whole figure in it (the silhouette check)
## Heights are in units: the Sleeper is HEIGHT.sleeper tall, everything else is relative to it.
class_name Art
extends RefCounted

## Planned animation set per character (CLAUDE.md: idle, run, dash, hit, death, cast where needed).
const ANIMS := {
	"sleeper": ["idle", "run", "dash", "hit", "death", "cast"],
	"baku": ["idle", "walk", "eat", "rest"],
	"weaver": ["idle"],
	# the Phase 2 roster (approved looks, CLAUDE.md)
	"mare": ["idle", "run", "tell", "charge", "hit", "death"],
	"oneiroi": ["idle", "tell", "hit", "death"],
	"alp": ["idle", "tell", "press", "recover", "hit", "death"],
	"old_hag": ["idle", "tell", "hold", "hit", "death"],
	"makura_gaeshi": ["idle", "tell", "throw", "hit", "death"],
	"knot": ["idle", "hit", "death"],
	# the Pursuit realm's boss: three attacks, each anticipation (tell) -> attack -> recovery
	"phobetor": ["idle", "stalk", "lunge_tell", "lunge", "pounce_tell", "leap", "sweep_tell", "sweep", "recover", "roar", "hit", "death"],
}

## Standing height in units. Sleeper = 1.0x (character sheet: ~6.5 heads);
## Baku = 0.65x at the shoulder (character sheet). Roster scales are from CLAUDE.md.
const SLEEPER_H := 40.0
const HEIGHT := {
	"sleeper": SLEEPER_H, "weaver": SLEEPER_H * 0.98, "baku": SLEEPER_H * 0.65,
	"mare": SLEEPER_H * 1.1, "oneiroi": SLEEPER_H * 0.4, "alp": SLEEPER_H * 0.8,
	"old_hag": SLEEPER_H * 1.0, "makura_gaeshi": SLEEPER_H * 0.5, "knot": 10.0,
	"phobetor": SLEEPER_H * 2.0,
}

## kind -> Callable(ci: CanvasItem, pose: Dictionary)
var painters := {}


func _init() -> void:
	register("sleeper", _paint_sleeper)
	register("baku", _paint_baku)
	register("weaver", _paint_weaver)
	register("mare", _paint_mare)
	register("oneiroi", _paint_oneiroi)
	register("alp", _paint_alp)
	register("old_hag", _paint_old_hag)
	register("makura_gaeshi", _paint_makura)
	register("knot", _paint_knot)
	register("phobetor", _paint_phobetor)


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
	if a.get("anim") == "rest":
		_paint_resting_baku(ci,a)
		return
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
	# amber throat glow and the crescent charm: bright while it can still eat this room
	# (pose.hungry, default true), dim once it has, flaring while it eats
	var glow := 0.55 if a.get("hungry", true) else 0.18
	var gr := 2.6 + sin(t * 2.0) * 0.4
	if a.get("anim", "idle") == "eat":
		glow = 0.9
		gr = 4.0 + sin(t * 14.0) * 0.8
	_circ(ci, a, 14, 13.5, gr, "baku_glow", false, glow)
	_line(ci, a, _ell(9, 12, 2.2, 2.2, 8, PI * 0.35, PI * 1.65), "baku_cream", 1.3)


## The Weaver at a backstrap loom. The shuttle carries the warm weft across the pale warp.
func _paint_weaver(ci: CanvasItem, a: Dictionary) -> void:
	var phase := sin(float(a.t)*2.2)
	var shuttle := Vector2(13+phase*4,18+phase*0.8)
	# Woven wrap, sash and a high knot distinguish this silhouette from the Sleeper's coat.
	_poly(ci,a,[Vector2(-6,23),Vector2(4,23),Vector2(8,2),Vector2(-9,2)],"baku_coat")
	for y in [5,8,11]:
		_line(ci,a,[Vector2(-7,y),Vector2(0,y-1),Vector2(6,y+1)],"baku_mane",0.8)
	_poly(ci,a,[Vector2(-4,33),Vector2(3,32),Vector2(5,24),Vector2(2,18),Vector2(-6,22)],"env_wall")
	_line(ci,a,[Vector2(-5,24),Vector2(4,21)],"baku_glow",1.7)
	_poly(ci,a,_ell(0,34,3.2,4,14),"fx_stone")
	_poly(ci,a,[Vector2(-4,32),Vector2(-3,38),Vector2(1,39),Vector2(4,36),Vector2(0,36)],"env_cliff")
	_circ(ci,a,-3,39,2.5,"env_cliff")
	_line(ci,a,[Vector2(-6,38),Vector2(0,40)],"baku_glow",0.8)
	# The angled frame stands forward of the hands; only the shuttle hand travels.
	_poly(ci,a,[Vector2(6,14),Vector2(19,15),Vector2(22,24),Vector2(9,23)],"env_wood")
	for i in 6:
		var x := 8+i*2.0
		_line(ci,a,[Vector2(x,15),Vector2(x+2,23)],"env_paper",0.45)
	_line(ci,a,[Vector2(0,29),Vector2(4,21),Vector2(9,21)],"fx_stone",2)
	_line(ci,a,[Vector2(3,29),Vector2(7,23),shuttle],"fx_stone",1.8)
	_line(ci,a,[shuttle-Vector2(2,0),shuttle+Vector2(2,1)],"baku_glow",1.4)


## Sanctuary pose: folded paws, lowered trunk and a blue-grey saddle that rises with each breath.
func _paint_resting_baku(ci: CanvasItem, a: Dictionary) -> void:
	var breath := sin(float(a.t)*1.6)*0.5
	_poly(ci,a,_ell(-3,10+breath,19,10,24),"baku_cream")
	_poly(ci,a,_ell(-7,12+breath,13,9,20),"baku_coat")
	for k in 3:
		var x := -16+k*7
		_line(ci,a,[Vector2(x,15+breath),Vector2(x+3,11),Vector2(x,7)],"baku_glow",0.75)
	_poly(ci,a,_ell(5,13+breath,6,7,14),"baku_mane")
	_poly(ci,a,_ell(12,9,8.5,7,18),"baku_cream")
	_poly(ci,a,_ell(7,15,3.5,4,12),"baku_coat")
	_line(ci,a,[Vector2(13,10),Vector2(15,9),Vector2(17,10)],"shadow",0.9)
	_line(ci,a,[Vector2(18,8),Vector2(22,5),Vector2(23,2),Vector2(19,1),Vector2(17,3)],"baku_cream",3)
	_poly(ci,a,_ell(-9,2,6,2,12),"baku_cream")
	_poly(ci,a,_ell(5,2,5,2,12),"baku_cream")


# ---------------- the Phase 2 roster (approved looks) ----------------
# Readability shapes to keep at game scale: wide trailing rider (Mare), cluster (Oneiroi),
# dome with a hand (Alp), triangle with a diagonal spindle (Old Hag), square (Makura-gaeshi).

## Mare, the Shadow Rider (~1.1x): a gaunt hunched rider with no horse, straddling its own
## stretched shadow, steering with long braided hair-reins. Bird-skull mask (Phobetor's brood).
## In play the world view draws the long ground shadow; pose.shadow draws it here (bible page).
## Tell: the reins snap taut. Charge: leans into a straight line.
func _paint_mare(ci: CanvasItem, a0: Dictionary) -> void:
	var a := a0.duplicate()
	var t: float = a.get("t", 0.0)
	var anim: String = a.get("anim", "idle")
	var tell := anim == "tell"
	var charge := anim == "charge"
	a.lean = 0.35 if charge else (0.05 if tell else 0.15)
	var bob := sin(t * 10.0) * 1.2 if anim == "run" or charge else sin(t * 2.0) * 0.5
	if a.get("shadow", false):
		var g := a.duplicate()
		g.lean = 0.0
		_poly(ci, g, _ell(-10, 0.8, 30, 1.6, 18), "shadow", false)
	var sw := sin(t * 3.0) * 2.0
	# braids trailing far back from the skull: half of the wide, trailing shape
	_line(ci, a, [Vector2(13, 39 + bob), Vector2(1, 42 + sw), Vector2(-13, 37 - sw), Vector2(-27, 39 + sw), Vector2(-36, 34)], "enemy_body", 1.8)
	# ragged cloak tail streaming behind
	_poly(ci, a, [Vector2(-5, 25 + bob), Vector2(-22, 19 + sw), Vector2(-31, 11 - sw * 0.5), Vector2(-17, 13), Vector2(-6, 14 + bob)], "enemy_cloth")
	# straddling legs: a riding crouch, knees wide, astride something that isn't there
	_line(ci, a, [Vector2(-4, 15 + bob), Vector2(-14, 9), Vector2(-10, 0)], "enemy_body", 2.8)
	_line(ci, a, [Vector2(3, 15 + bob), Vector2(12, 9), Vector2(10, 0)], "enemy_body", 2.8)
	# gaunt torso hunched far forward
	_poly(ci, a, [Vector2(-8, 14 + bob), Vector2(4, 14 + bob), Vector2(15, 28 + bob), Vector2(13, 34 + bob),
		Vector2(3, 33 + bob), Vector2(-7, 24 + bob)], "enemy_cloth")
	# arm and the hair-reins: slack, or snapped taut on the tell
	var hand := Vector2(22, 21 + bob)
	_line(ci, a, [Vector2(11, 31 + bob), Vector2(17, 26 + bob), hand], "enemy_body", 2.0)
	if tell or charge:
		var rein_tip := Vector2(38, 3)
		if a.get("aim_reins", false):
			var facing: Vector2 = a.dir.normalized()
			rein_tip = Vector2(absf(facing.x) * 38.0, 3.0 - facing.y * 16.0 / a.hs)
		_line(ci, a, [Vector2(15, 36 + bob), hand, rein_tip], "threat" if tell else "enemy_body", 1.5)
	else:
		_line(ci, a, [Vector2(15, 36 + bob), hand, Vector2(28, 11 + sw * 0.5), Vector2(36, 4)], "enemy_body", 1.2)
	# the bird-skull mask: a pale skull with a long beak, dark socket
	_poly(ci, a, _ell(15, 36 + bob, 4.2, 3.6, 12), "enemy_glint")
	_poly(ci, a, [Vector2(17.5, 37.5 + bob), Vector2(29, 32.5 + bob), Vector2(17.5, 33.5 + bob)], "enemy_glint")
	_circ(ci, a, 16, 36.5 + bob, 1.3, "shadow", false)


## Oneiroi (~0.4x each): a small pale winged mask. They come in swarms (the bible draws three).
## Tell: the wings fold up and a small copy of your last Cast forms in front (pose.card, pose.k).
func _paint_oneiroi(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var tell: bool = a.get("anim", "") == "tell"
	var b := a.duplicate()
	b.lift = a.get("lift", 0.0) + sin(t * 3.0 + float(a.get("seed", 0))) * 1.5 * a.get("s", 1.0) * a.get("hs", 1.0)
	var spread := 0.35 if tell else 1.0 + sin(t * 14.0) * 0.18
	if a.has("windup"):
		spread = lerpf(1.35, 0.25, smoothstep(0.0, 0.7, a.windup))
		b.lift += 5.0 * a.windup
	# moth wings
	_poly(ci, b, [Vector2(-2, 10), Vector2(-11 * spread, 16), Vector2(-9 * spread, 6)], "enemy_cloth")
	_poly(ci, b, [Vector2(2, 10), Vector2(11 * spread, 16), Vector2(9 * spread, 6)], "enemy_cloth")
	# the mask: pale oval, slit eyes
	_poly(ci, b, _ell(0, 9.5, 4.2, 5.5, 12), "enemy_glint")
	_line(ci, b, [Vector2(-2.6, 11), Vector2(-0.8, 10.4)], "shadow", 0.9)
	_line(ci, b, [Vector2(0.8, 10.4), Vector2(2.6, 11)], "shadow", 0.9)
	if tell:
		var k: float = clampf(a.get("k", 0.6), 0.0, 1.0)
		var c := _p(b, 0, 21)
		var sz: float = (4.0 + 6.0 * k) * a.get("s", 1.0)
		var card: String = a.get("card", "")
		if card != "":
			CardIcons.draw(ci, card, false, c, sz, _col(b, "threat"), 1.0)
		else:
			_poly(ci, b, [Vector2(0, 21 + 3 * k), Vector2(2 * k, 21), Vector2(0, 21 - 3 * k), Vector2(-2 * k, 21)], "threat", false)


## Alp, the Crouching Weight (~0.8x): low and wide, one enormous flat hand.
## Tell: the hand rises overhead and faces the press. Press: slammed flat in front.
## Recover: slumped, hand still flat on the ground: the window to punish it.
func _paint_alp(ci: CanvasItem, a: Dictionary) -> void:
	var anim: String = a.get("anim", "idle")
	var slump := 0.85 if anim == "recover" else 1.0
	# the dome
	_poly(ci, a, _ell(0, 0, 15, 20 * slump, 18, PI, TAU).map(func(v): return Vector2(v.x, -v.y)), "enemy_cloth")
	# small head bump at the front, glinting eyes
	_poly(ci, a, _ell(6, 19 * slump, 4.5, 3.5, 10), "enemy_cloth")
	_eyes(ci, a, 7, 19.5 * slump, 1.6, 0.8)
	# the enormous flat hand
	var hand: Array
	var shoulder := Vector2(9, 13 * slump)
	match anim:
		"tell":
			hand = [Vector2(-2, 28), Vector2(24, 33), Vector2(26, 29), Vector2(0, 24)]
			if a.has("windup"):
				var lift := smoothstep(0.0, 0.65, a.windup)
				var aim: Vector2 = a.dir.normalized()
				for i in hand.size():
					hand[i] += Vector2(4.0 * absf(aim.x), -16.0 * (1.0 - lift) - aim.y * (6.0 if i in [1, 2] else 0.0))
		"press", "recover":
			hand = [Vector2(14, 0), Vector2(38, 0), Vector2(38, 3.5), Vector2(14, 4)]
		_:
			hand = [Vector2(13, 0), Vector2(30, 0), Vector2(29, 5), Vector2(14, 6)]
	var wrist: Vector2 = (hand[0] + hand[3]) / 2.0
	_line(ci, a, [shoulder, wrist], "enemy_body", 3.2)
	_poly(ci, a, hand, "enemy_smoke")
	# fingers
	var tip_a: Vector2 = hand[1]
	var tip_b: Vector2 = hand[2]
	for k in 3:
		var f: Vector2 = tip_a.lerp(tip_b, (k + 0.5) / 3.0)
		_line(ci, a, [f.lerp(wrist, 0.35), f], "enemy_body", 0.8)


## Old Hag, the Spinner (~1.0x): faceless and draped, an oversized spindle held diagonally.
## Folklore figure, no age signifiers or caricature. Tell: the spindle plants and spins.
## Hold: it stays planted, a thread running from it to the ground.
func _paint_old_hag(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var anim: String = a.get("anim", "idle")
	var planted := anim == "tell" or anim == "hold"
	# the drape: a tall triangle with a ragged hem
	_poly(ci, a, [Vector2(-12, 0), Vector2(-7, 1.5), Vector2(-3, 0), Vector2(2, 1.5), Vector2(7, 0), Vector2(12, 0),
		Vector2(4, 33), Vector2(0, 40), Vector2(-4, 33)], "enemy_smoke")
	# the hood opening: dark, no face
	_poly(ci, a, _ell(1.0, 33, 2.4, 3.2, 10), "shadow", false)
	# the spindle: a long diagonal shaft with a whorl
	var top := Vector2(18, 38) if not planted else Vector2(16, 30)
	var bottom := Vector2(-9, 3) if not planted else Vector2(14, -1)
	if a.has("windup"):
		var plant := smoothstep(0.0, 0.55, a.windup)
		top = Vector2(18, 42).lerp(top, plant)
		bottom = Vector2(-9, 7).lerp(bottom, plant)
	_line(ci, a, [bottom, top], "enemy_glint", 2.2)
	var whorl: Vector2 = bottom.lerp(top, 0.25)
	var spin := absf(sin(t * 12.0)) if planted else 0.8
	_poly(ci, a, _ell(whorl.x, whorl.y, 5.0 * spin + 1.0, 1.8, 12), "enemy_glint")
	_line(ci, a, [Vector2(5, 22), whorl.lerp(top, 0.5)], "enemy_smoke", 2.0)
	if planted:
		_line(ci, a, [top, Vector2(top.x + 8, top.y - 10), Vector2(top.x + 12, 0)], "enemy_glint", 0.8)


## Makura-gaeshi (~0.5x): a living pillow, square and plump with corner tufts and a sleepy face.
## Tell: it hoists a small spinning pillow showing flip arrows (the target slot is marked on the
## Loop strip at the same time). Throw: arms forward. It never reverses movement controls.
func _paint_makura(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var anim: String = a.get("anim", "idle")
	var tell := anim == "tell"
	var squash := 1.0 + sin(t * 3.0) * 0.03
	# stubby feet
	_poly(ci, a, _ell(-5, 1, 2.6, 1.4, 8), "enemy_cloth")
	_poly(ci, a, _ell(5, 1, 2.6, 1.4, 8), "enemy_cloth")
	# the pillow body: a plump square
	var h := 18.0 * squash
	_poly(ci, a, [Vector2(-9, 1.5), Vector2(0, 1), Vector2(9, 1.5), Vector2(10.5, h / 2.0), Vector2(9, h),
		Vector2(0, h + 1), Vector2(-9, h), Vector2(-10.5, h / 2.0)], "enemy_glint")
	for c in [Vector2(-9, 1.5), Vector2(9, 1.5), Vector2(9, h), Vector2(-9, h)]:
		_poly(ci, a, [c, c + Vector2(signf(c.x) * 2.5, 2.0 * signf(c.y - h / 2.0)), c + Vector2(signf(c.x) * 0.5, 3.0 * signf(c.y - h / 2.0))], "enemy_cloth", false)
	# sleepy face
	_line(ci, a, [Vector2(0.5, h * 0.6), Vector2(2, h * 0.55), Vector2(3.5, h * 0.6)], "shadow", 0.9)
	_line(ci, a, [Vector2(5, h * 0.6), Vector2(6.5, h * 0.55), Vector2(8, h * 0.6)], "shadow", 0.9)
	# arms and the pillow it throws
	if tell:
		var rot := t * 6.0
		var c := Vector2(0, h + 8)
		if a.has("windup"):
			c.y += 8.0 * smoothstep(0.0, 0.8, a.windup)
			rot = TAU * float(a.windup)
		_line(ci, a, [Vector2(-8, h * 0.6), c + Vector2(-5, -3)], "enemy_glint", 1.6)
		_line(ci, a, [Vector2(8, h * 0.6), c + Vector2(5, -3)], "enemy_glint", 1.6)
		var pil := []
		for k in 4:
			pil.append(c + Vector2(6.5, 0).rotated(rot + k * TAU / 4.0) * Vector2(1.0, 0.75))
		_poly(ci, a, pil, "enemy_glint")
		_line(ci, a, [c + Vector2(-4, 3), c + Vector2(4, 3), c + Vector2(2, 4.5)], "threat", 1.2)
		_line(ci, a, [c + Vector2(4, -3), c + Vector2(-4, -3), c + Vector2(-2, -4.5)], "threat", 1.2)
	elif anim == "throw":
		_line(ci, a, [Vector2(8, h * 0.6), Vector2(15, h * 0.75)], "enemy_glint", 1.6)
	else:
		_line(ci, a, [Vector2(-9, h * 0.55), Vector2(-12, h * 0.3)], "enemy_glint", 1.6)
		_line(ci, a, [Vector2(9, h * 0.55), Vector2(12, h * 0.3)], "enemy_glint", 1.6)


## Phobetor, the Pursuer (2.0x): a giant. Long thin bandaged limbs, a hunched back under a ragged
## cloak, a violet mane streaming behind, and the bird-skull mask his brood (the Mare) shares.
## Poses follow the approved sheet: anticipation (tell) -> attack -> recovery for each mode.
##   lunge_tell  crouched low, coiled to spring     lunge  stretched flat along the rush
##   pounce_tell deepest crouch                     leap   tucked in the air (the view lifts him)
##   sweep_tell  one claw raised high behind        sweep  that claw flung across the front
##   recover     slumped, head down: the window to land Casts
## Red appears only on a tell (the claws). The eye glint is pale, never crimson.
func _paint_phobetor(ci: CanvasItem, a0: Dictionary) -> void:
	var a := a0.duplicate()
	var t: float = a.get("t", 0.0)
	var anim: String = a.get("anim", "idle")
	var tell := anim.ends_with("_tell")
	var ph := sin(t * 7.0) if anim == "stalk" else 0.0
	var wv := sin(t * 3.0)
	# the skeleton for this pose: hip, shoulder, hump, head; near / far hands and feet
	var hip := Vector2(-16, 44)
	var sho := Vector2(14, 56)
	var hump := Vector2(-2, 70)
	var head := Vector2(30, 62)
	var hand_n := Vector2(30 + ph * 7.0, 0)
	var hand_f := Vector2(20 - ph * 7.0, 0)
	var foot_n := Vector2(-12 - ph * 7.0, 0)
	var foot_f := Vector2(-24 + ph * 7.0, 0)
	var beak := 0.0
	match anim:
		"lunge_tell", "pounce_tell":
			var k := 0.74 if anim == "pounce_tell" else 0.84
			hip *= Vector2(1.1, k); sho *= Vector2(1, k); hump *= Vector2(1, k); head *= Vector2(1, k)
			hand_n = Vector2(28, 0); hand_f = Vector2(18, 0); foot_n = Vector2(-10, 0); foot_f = Vector2(-20, 0)
		"lunge":
			hip = Vector2(-24, 36); sho = Vector2(18, 42); hump = Vector2(-4, 50); head = Vector2(42, 44)
			hand_n = Vector2(64, 6); hand_f = Vector2(56, 10); foot_n = Vector2(-46, 2); foot_f = Vector2(-54, 6)
		"leap":
			hip = Vector2(-16, 40); sho = Vector2(16, 52); hump = Vector2(0, 62); head = Vector2(34, 58)
			hand_n = Vector2(42, 30); hand_f = Vector2(34, 26); foot_n = Vector2(-30, 18); foot_f = Vector2(-36, 22)
		"sweep_tell":
			hip.x -= 4; sho += Vector2(-2, 4); head += Vector2(-4, 4)
			hand_n = Vector2(-8, 86)
		"sweep":
			sho += Vector2(4, -4); head += Vector2(6, -6)
			hand_n = Vector2(68, 20); hand_f = Vector2(10, 0)
		"recover", "death":
			var k := 0.62 if anim == "recover" else 0.32
			hip *= Vector2(1, k); sho *= Vector2(1, k); hump *= Vector2(1, k)
			head = Vector2(34, 20 if anim == "recover" else 8)
			hand_n = Vector2(40, 0); hand_f = Vector2(-4, 0); foot_n = Vector2(-26, 0); foot_f = Vector2(-34, 0)
		"roar":
			head = Vector2(28, 76); hump += Vector2(0, 4); beak = 1.0
	var mid := (sho + hip) / 2.0
	# far limbs first, in the body's shadow color
	_limb(ci, a, sho + Vector2(-3, -2), hand_f, Vector2(9, 6), "enemy_body", 3.0)
	_limb(ci, a, hip + Vector2(-3, -2), foot_f, Vector2(-11, 3), "enemy_body", 3.2)
	# the mane streaming back over the hump: the dominant shape of the silhouette
	_poly_fold(ci, a, [head + Vector2(-3, 6), hump + Vector2(6, 10), hump + Vector2(-12, 13 + wv * 2.0), Vector2(hip.x - 30, hump.y + 8 + wv * 3.0),
		Vector2(hip.x - 22, hump.y - 1), Vector2(hip.x - 36, hump.y - 6 + wv * 2.0), Vector2(hip.x - 14, hump.y - 9), hip + Vector2(-6, 8), sho + Vector2(2, 8)], "enemy_cloth")
	# the hunched torso and the ragged cloak hanging from it
	_poly_fold(ci, a, [hip + Vector2(-5, -6), hip + Vector2(-3, 7), hump + Vector2(0, 5), sho + Vector2(5, 7), sho + Vector2(7, -6), mid + Vector2(0, -10)], "enemy_body")
	_poly_fold(ci, a, [hump + Vector2(-6, 0), sho + Vector2(0, 2), sho + Vector2(-1, -17), mid + Vector2(-3, -21 - wv), mid + Vector2(-9, -15),
		hip + Vector2(-11, -13 + wv), hip + Vector2(-8, 4)], "enemy_cloth")
	# near limbs: long, thin, bandaged
	_limb(ci, a, hip, foot_n, Vector2(-12, 3), "enemy_body", 3.6)
	_limb(ci, a, sho, hand_n, Vector2(9, 7), "enemy_body", 3.4)
	var elbow := sho.lerp(hand_n, 0.5) + Vector2(9, 7)
	for k in 3:
		var q := elbow.lerp(hand_n, 0.2 + 0.2 * k)
		_line(ci, a, [q + Vector2(-2, 1.5), q + Vector2(2, -1.5)], "enemy_smoke", 1.2)
	# claws: pale, and red only while the attack is being telegraphed
	var fwd := (hand_n - elbow).normalized()
	var side := fwd.orthogonal()
	for k in 3:
		var tip := hand_n + fwd * 9.0 + side * (k - 1) * 4.0
		_line(ci, a, [hand_n, hand_n + fwd * 4.0 + side * (k - 1) * 2.0, tip], "enemy_glint", 1.3)
	if tell:
		for k in 3:
			_line(ci, a, [hand_n + fwd * 4.0 + side * (k - 1) * 2.0, hand_n + fwd * 9.0 + side * (k - 1) * 4.0], "threat", 1.6)
	# neck, the bird-skull mask with its long beak, a dark socket and a pale glint
	_line(ci, a, [sho + Vector2(2, 4), head + Vector2(-4, -1)], "enemy_body", 4.0)
	_poly(ci, a, _ell(head.x, head.y, 8.0, 6.5, 12), "enemy_glint")
	_poly(ci, a, [head + Vector2(5, 3), head + Vector2(21, -8 + beak * 4.0), head + Vector2(6, -3)], "enemy_glint")
	if beak > 0.0:
		_poly(ci, a, [head + Vector2(5, -3), head + Vector2(16, -13), head + Vector2(3, -6)], "enemy_glint")
	_circ(ci, a, head.x + 2.0, head.y + 1.0, 2.3, "shadow", false)
	_circ(ci, a, head.x + 2.5, head.y + 1.3, 0.9, "enemy_glint", false)
	# a hanging charm under the mask
	_line(ci, a, [head + Vector2(-2, -5), head + Vector2(-3, -11)], "enemy_smoke", 0.8)
	_poly(ci, a, [head + Vector2(-5, -11), head + Vector2(-1, -11), head + Vector2(-1, -16), head + Vector2(-5, -16)], "enemy_smoke")


## _poly for shapes that a pose can fold over themselves (Phobetor's mane and cloak in a crouch):
## a shape that no longer triangulates is drawn as its convex hull instead.
static func _poly_fold(ci: CanvasItem, a: Dictionary, pts: Array, role: String) -> void:
	var packed := PackedVector2Array(pts)
	if Geometry2D.triangulate_polygon(packed).is_empty():
		var hull := Geometry2D.convex_hull(packed)
		hull.resize(hull.size() - 1) # convex_hull repeats the first point
		pts = Array(hull)
	_poly(ci, a, pts, role)


## A two-segment limb from `from` to `to`, its joint pushed out by `bend`.
static func _limb(ci: CanvasItem, a: Dictionary, from: Vector2, to: Vector2, bend: Vector2, role: String, w: float) -> void:
	var joint := from.lerp(to, 0.5) + bend
	_line(ci, a, [from, joint, to], role, w)


## The knot at the center of the Old Hag's circle: a tangled ball of thread. Strike it once.
func _paint_knot(ci: CanvasItem, a: Dictionary) -> void:
	var t: float = a.get("t", 0.0)
	var r := 4.5 + sin(t * 4.0) * 0.4
	_circ(ci, a, 0, 5, r, "enemy_glint")
	for k in 3:
		var th := t * 0.6 + k * PI / 3.0
		var d := Vector2(cos(th), sin(th)) * r
		_line(ci, a, [Vector2(-d.x, 5 - d.y), Vector2(d.x * 0.3, 5 + d.y * 0.4), Vector2(d.x, 5 + d.y)], "enemy_smoke", 0.9)
