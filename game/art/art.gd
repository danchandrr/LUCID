## The sprite/animation layer. The world view never draws a character itself: it builds a pose
## { kind, pos, dir, anim, t, alpha, tint, r, look } and asks Art to draw it.
## Today every kind is a placeholder painter made of shapes. When the artist's pre-rendered
## 8-direction sprite sheets arrive, register a sheet painter for that kind (register()):
## the sim and the world view don't change.
class_name Art
extends RefCounted

## Planned animation set per character (CLAUDE.md: idle, run, dash, hit, death, cast where needed).
const ANIMS := {
	"sleeper": ["idle", "run", "dash", "hit", "death", "cast"],
	"wisp": ["idle", "run", "hit", "death"],
	"charger": ["idle", "run", "windup", "dash", "hit", "death"],
	"shusher": ["idle", "run", "shush", "hit", "death"],
	"snorer": ["idle", "run", "hit", "death"],
	"starer": ["idle", "run", "cast", "hit", "death"],
}

const INK_DARK := Color("#14102a")

## kind -> Callable(ci: CanvasItem, pose: Dictionary)
var painters := {}


func _init() -> void:
	register("sleeper", _paint_sleeper)
	for kind in ["wisp", "charger", "shusher", "snorer", "starer"]:
		register(kind, _paint_enemy)


func register(kind: String, painter: Callable) -> void:
	painters[kind] = painter


func draw(ci: CanvasItem, pose: Dictionary) -> void:
	painters[pose.kind].call(ci, pose)


## 8-way facing index for sprite sheets: 0 = east, counting clockwise (screen y points down).
static func dir8(v: Vector2) -> int:
	if v.length_squared() < 1e-6:
		return 0
	return posmod(roundi(v.angle() / (TAU / 8.0)), 8)


# ---------------- placeholder painters ----------------
func _paint_sleeper(ci: CanvasItem, a: Dictionary) -> void:
	var p: Vector2 = a.pos
	var al: float = a.get("alpha", 1.0)
	ci.draw_circle(p, a.r, Color("#f5f1ff", al))
	# nightcap and pompom
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -6), p + Vector2(10, -8), p + Vector2(18, -20)]), Color("#8fb0ff", al))
	ci.draw_circle(p + Vector2(19, -21), 3.0, Color(1, 1, 1, al))
	# closed eyes
	ci.draw_line(p + Vector2(-6, 2), p + Vector2(-2, 2), Color(INK_DARK, al), 1.5)
	ci.draw_line(p + Vector2(2, 2), p + Vector2(6, 2), Color(INK_DARK, al), 1.5)


func _paint_enemy(ci: CanvasItem, a: Dictionary) -> void:
	var p: Vector2 = a.pos
	var r: float = a.r
	var col: Color = a.tint
	var t: float = a.t
	match a.kind:
		"charger":
			var ang: float = (a.dir as Vector2).angle()
			ci.draw_colored_polygon(PackedVector2Array([
				p + Vector2.from_angle(ang) * r * 1.3,
				p + Vector2.from_angle(ang + 2.4) * r,
				p + Vector2.from_angle(ang - 2.4) * r,
			]), col)
		"starer":
			ci.draw_circle(p, r, col)
			ci.draw_circle(p, 6.0, Color.WHITE)
			ci.draw_circle(p + (a.dir as Vector2) * 3.0, 3.0, INK_DARK)
		_:
			p.y += sin(t * 3.0 + p.x) * 2.0
			ci.draw_circle(p, r, col)
	if a.kind != "starer":
		ci.draw_circle(a.pos + Vector2(-4, -2), 2.0, INK_DARK)
		ci.draw_circle(a.pos + Vector2(4, -2), 2.0, INK_DARK)
	if a.kind == "snorer":
		# a little "z" drifting up
		var z := Vector2(a.pos.x + r, a.pos.y - r - fmod(t * 20.0, 8.0) - 8.0)
		ci.draw_polyline(PackedVector2Array([z, z + Vector2(6, 0), z + Vector2(0, 7), z + Vector2(6, 7)]), Color("#ffe08a"), 2.0)
