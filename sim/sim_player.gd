## The Sleeper. Plain data; the World moves it.
class_name SimPlayer
extends RefCounted

var x := 0.0
var y := 0.0
## Ground velocity after collision, used by enemies that anticipate movement.
var velocity := Vector2.ZERO
var heading_sample := Vector2.ZERO
var steady_time := 0.0


func observe_walk(measured: Vector2, dt_step: float) -> void:
	velocity = measured
	var heading := measured.normalized()
	if measured.length() < 10.0 or self.dt > 0.0 or lurch > 0.0:
		steady_time = 0.0
		heading_sample = Vector2.ZERO
		return
	if heading.dot(heading_sample) < 0.97:
		steady_time = 0.0
		heading_sample = heading
	steady_time += dt_step
var r := 12.0
var hp := 5
## Invulnerability seconds
var inv := 0.0
## Dash time left
var dt := 0.0
## Dash cooldown
var dcd := 0.0
## Facing
var fx := 1.0
var fy := 0.0
var hidden := 0.0
## 1 while shielded (blocks one hit)
var shield := 0
## Seconds before a temporary shield fades; 0 = lasts until hit
var shield_t := 0.0
var lurch := 0.0
var lx := 0.0
var ly := 0.0


func pos() -> Vector2:
	return Vector2(x, y)
