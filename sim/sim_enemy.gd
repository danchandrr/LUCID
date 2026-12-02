## One enemy in the arena. Plain data; the World moves it.
class_name SimEnemy
extends RefCounted

var type := "mare"
var x := 0.0
var y := 0.0
var r := 12.0
var sp := 72.0
var col: Color = ArtPalette.c("enemy_body")
var hp := 18.0
var max_hp := 18.0
var flash := 0.0
## Every attack is: move -> tell (anticipation, marked) -> act -> rest (recovery).
var st := "move"
## Seconds left in the current tell / act / rest.
var wt := 0.0
## Attack direction, fixed when the tell starts (Mare's charge, Alp's cone).
var lx := 0.0
var ly := 0.0
## Attack point, fixed when the tell starts (Old Hag's circle).
var ax := 0.0
var ay := 0.0
## Oneiroi: the Cast it copied when its wind-up began ("" = none yet: a plain shard).
var copy := ""
## Makura-gaeshi: the Loop slot its pillow will flip (-1 = none). Shown on the strip.
var slot := -1
## Wander angle
var wa := 0.0
# ---- Phobetor (sim/phobetor.gd) ----
var boss := false
## Current attack: lunge | pounce | sweep. Its tell, act and rest use the fields above.
var atk := "lunge"
## Where the attack started (the lunge wedge's base, the pounce take-off).
var ox := 0.0
var oy := 0.0
var target_at_tell := Vector2.ZERO
## Attacks left to chain after this one (phase 2).
var chain := 0
var phase2 := false
## Mid-leap: can't be hit or controlled.
var leap := false
## Seconds of "steadfast" left: crowd control slides off.
var guard := 0.0
## Was held in place last frame (to start the guard when it wears off).
var held := false
var resist_t := 0.0
var hit_done := false
## The last few attacks, so he doesn't repeat one three times.
var recent: Array = []
## Attack cooldown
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
