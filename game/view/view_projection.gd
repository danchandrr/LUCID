## The camera test: how the flat arena (ground plane, sim units) maps to the screen.
## Three fixed orthographic views share the same arena, collision and speeds:
##   top    the current top-down view (ground = screen, nothing moves)
##   iso    the visual bible's view: ~40° pitch, 45° yaw. The camera follows the Sleeper.
##   three_quarter  40° pitch, no yaw (straight-on three-quarter), for comparison.
## Ground points go through `ground()`; upright things stand on their projected feet and
## rise by `hs` screen pixels per unit of height. Contact shadows are the collision circle
## projected onto the ground, so perspective never moves where something can be hit.
class_name ViewProjection
extends RefCounted

const MODES := ["top", "iso", "three_quarter"]
const LABELS := {"top": "Top-down", "iso": "¾ iso", "three_quarter": "¾ straight"}
const PITCH_DEG := 40.0
const YAW_DEG := 45.0
## Headroom above the arena's far edge in the ¾ views, so heads there stay on screen.
const TOP_PAD := 30.0
## Camera follow speed (1/s).
const FOLLOW := 7.0

var mode := "top"
## Ground y scale on screen (sin pitch): 1 top-down, 0.64 at 40°.
var gy := 1.0
## Screen pixels per unit of height (cos pitch). Top-down keeps upright art at 1 (billboards).
var hs := 1.0
## Pixels per ground unit (1 in play; the visual-bible page draws the arena smaller).
var zoom := 1.0
## The screen area the arena is framed in (width, height above the Loop strip). Zero = the
## same as the arena's own size (the old full-screen arena; tests).
var screen_size := Vector2.ZERO
var yaw := 0.0
## Linear ground -> screen map (no translation).
var lin := Transform2D.IDENTITY
## Screen offset after the linear map (the camera).
var cam := Vector2.ZERO


func _init(m := "top") -> void:
	set_mode(m)


func set_mode(m: String) -> void:
	assert(m in MODES, "Unknown view '%s'" % m)
	mode = m
	if m == "top":
		gy = 1.0
		hs = 1.0
		yaw = 0.0
	else:
		gy = sin(deg_to_rad(PITCH_DEG))
		hs = cos(deg_to_rad(PITCH_DEG))
		yaw = deg_to_rad(YAW_DEG) if m == "iso" else 0.0
	var c := cos(yaw)
	var s := sin(yaw)
	# rotate by yaw on the ground, then squash ground y by gy (and scale by zoom)
	lin = Transform2D(Vector2(c, s * gy) * zoom, Vector2(-s, c * gy) * zoom, Vector2.ZERO)
	hs *= zoom


func set_zoom(z: float) -> void:
	zoom = z
	set_mode(mode)


func next_mode() -> String:
	return MODES[(MODES.find(mode) + 1) % MODES.size()]


func label() -> String:
	return LABELS[mode]


## Ground point -> screen point.
func ground(p: Vector2) -> Vector2:
	return lin.basis_xform(p) + cam


## A point `h` units above the ground point p.
func point(p: Vector2, h := 0.0) -> Vector2:
	return ground(p) - Vector2(0.0, h * hs)


## Screen point -> ground point (on the ground plane).
func to_ground(screen: Vector2) -> Vector2:
	return lin.affine_inverse().basis_xform(screen - cam)


## The transform to draw ground-plane shapes with (circles become the right ellipses).
func ground_xform() -> Transform2D:
	return Transform2D(lin.x, lin.y, cam)


## A ground direction as a screen direction (not normalized).
func dir_to_screen(d: Vector2) -> Vector2:
	return lin.basis_xform(d)


## Turn a screen-space stick / key direction into the ground direction that moves the
## Sleeper that way on screen. Keeps the input's magnitude, so speed is the same in every view.
func screen_dir_to_ground(v: Vector2) -> Vector2:
	if v.length_squared() < 1e-9:
		return Vector2.ZERO
	return lin.affine_inverse().basis_xform(v).normalized() * v.length()


## Screen-space bounds of the arena (0..w, 0..d on the ground), without the camera offset.
func arena_bounds(w: float, d: float) -> Rect2:
	var pts := [Vector2.ZERO, Vector2(w, 0), Vector2(w, d), Vector2(0, d)]
	var r := Rect2(lin.basis_xform(pts[0]), Vector2.ZERO)
	for q in pts:
		r = r.expand(lin.basis_xform(q))
	return r


## The screen area the arena is framed in. Top-down uses exactly the old play area.
func view_rect(w: float, fl: float) -> Rect2:
	if screen_size != Vector2.ZERO:
		w = screen_size.x
		fl = screen_size.y
	if mode == "top":
		return Rect2(0, 0, w, fl)
	return Rect2(0, TOP_PAD, w, fl - TOP_PAD)


## Place the camera. An axis that fits is centered; an axis that doesn't follows `focus`
## (the Sleeper) but never shows past the arena's edge. snap = jump instead of easing.
func update_camera(w: float, fl: float, focus: Vector2, dt: float, snap := false) -> void:
	var view := view_rect(w, fl)
	var b := arena_bounds(w, fl)
	var target := Vector2.ZERO
	var f := lin.basis_xform(focus)
	for ax in 2:
		if b.size[ax] <= view.size[ax]:
			target[ax] = view.position[ax] + (view.size[ax] - b.size[ax]) / 2.0 - b.position[ax]
		else:
			var want := view.position[ax] + view.size[ax] / 2.0 - f[ax]
			var lo := view.end[ax] - b.end[ax]
			var hi := view.position[ax] - b.position[ax]
			target[ax] = clampf(want, lo, hi)
	cam = target if snap else cam.lerp(target, 1.0 - exp(-FOLLOW * dt))


## Fraction of the arena's on-screen area that's visible at once (1 = all of it).
func visible_fraction(w: float, fl: float) -> Vector2:
	var view := view_rect(w, fl)
	var b := arena_bounds(w, fl)
	return Vector2(minf(1.0, view.size.x / b.size.x), minf(1.0, view.size.y / b.size.y))
