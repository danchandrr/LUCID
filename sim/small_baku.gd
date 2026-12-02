## Small Baku, the companion (decisions log, "Ally: Baku, in two forms"): 0.65x the Sleeper's
## shoulder height, travels at the Sleeper's heel and, once per room (encounter), eats either
## one dream hazard that would have hit the Sleeper or one flip mark a Makura-gaeshi pillow left
## on a Loop slot, whichever comes first. It's never targeted, never blocks and never fights.
## Pure data plus movement; the World decides when it bites (World.peril_strikes, _pillow_hits).
class_name SmallBaku
extends RefCounted

## Ground units and seconds.
const FOLLOW := {"behind": 26.0, "side": 12.0, "speed": 240.0, "near": 3.0}
const EAT_TIME := 0.7

var x := 0.0
var y := 0.0
var fx := 1.0
var fy := 0.0
## True until it has eaten this room.
var hungry := true
## Seconds left in the eat animation.
var eat_t := 0.0
## Ground speed this frame (for the walk animation).
var moving := false


func pos() -> Vector2:
	return Vector2(x, y)


func place_near(p: SimPlayer) -> void:
	var at := heel(p)
	x = at.x
	y = at.y


## Where it wants to stand: just behind the Sleeper, a little to the side.
func heel(p: SimPlayer) -> Vector2:
	var f := Vector2(p.fx, p.fy)
	if f.length_squared() < 1e-6:
		f = Vector2.RIGHT
	f = f.normalized()
	return p.pos() - f * FOLLOW.behind + f.orthogonal() * FOLLOW.side


func update(w: World, dt: float) -> void:
	eat_t = maxf(0.0, eat_t - dt)
	moving = false
	if eat_t > 0.0:
		return # chewing
	var to := heel(w.P) - pos()
	if to.length() <= FOLLOW.near:
		return
	var step := minf(to.length(), FOLLOW.speed * dt)
	var d := to.normalized()
	x = w.clamp_x(x + d.x * step)
	y = w.clamp_y(y + d.y * step)
	if w.arena != null:
		var pushed := w.arena.push_out(pos(), 8.0)
		x = pushed.x
		y = pushed.y
	fx = d.x
	fy = d.y
	moving = true


## Spend this room's bite at a point (it hops there and chews).
func eat(at: Vector2) -> void:
	hungry = false
	eat_t = EAT_TIME
	x = at.x
	y = at.y
