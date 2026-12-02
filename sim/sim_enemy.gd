## One enemy in the arena. Plain data; the World moves it.
class_name SimEnemy
extends RefCounted

var type := "wisp"
var x := 0.0
var y := 0.0
var r := 12.0
var sp := 72.0
var col: Color = ArtPalette.c("enemy_body")
var hp := 18.0
var max_hp := 18.0
var flash := 0.0
## Charger state machine: chase, wind, dash, rest
var st := "chase"
var wt := 0.0
var lx := 0.0
var ly := 0.0
## Shusher silence charge
var sh := 0.0
## Snorer fuse
var life := 7.0
## Wander angle
var wa := 0.0
## Starer shot cooldown
var cd := 2.0
# statuses (seconds left)
var wet := 0.0
## Exposed (lit up): the next hit deals x1.5
var expo := 0.0
var air := 0.0
var pin := 0.0
var fr := 0.0
var chill := 0.0
## Heavyfoot: 1 while slowed. Cleared when the Loop ends (Dec 2).
var heavy := 0
var stun := 0.0
var slide := 0.0
var svx := 0.0
var svy := 0.0
var ban := 0.0
var ban_to := Vector2.ZERO
## Contact-damage cooldown (world time)
var oc := 0.0
## Whirlpool tick accumulator
var wh := 0.0
var dead := false


func pos() -> Vector2:
	return Vector2(x, y)
