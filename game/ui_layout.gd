## Where the Loop strip, Pocket column and DASH button sit, in logical pixels.
## The HUD draws from it and the input router hit-tests against it, so they always agree.
## Same numbers as the Phaser build (src/game/GameScene.ts).
class_name UiLayout
extends RefCounted

const POCKET_SIZE := 3
const DASH_R := 38.0

var W := 844.0
var H := 390.0
var bar := Rect2()
var pocket := Rect2()
var dash_c := Vector2()
## The camera-view pill (top right, under the Dreamforms counter).
var view_btn := Rect2()
var menu_btn := Rect2(64, 29, 56, 32)
var loop_slots: Array[Rect2] = []
var pocket_slots: Array[Rect2] = []


func update(w: float, h: float, n_slots: int) -> void:
	if W == w and H == h and loop_slots.size() == maxi(1, n_slots):
		return
	W = w
	H = h
	var bw := minf(560.0, W - 250.0)
	var bh := 91.0
	bar = Rect2((W - bw) / 2.0, H - 6.0 - bh, bw, bh)
	var pw := 92.0
	var ph := 17.0 + 6.0 + POCKET_SIZE * 44.0 + (POCKET_SIZE - 1) * 6.0
	pocket = Rect2(W - 12.0 - pw, H - 96.0 - ph, pw, ph)
	dash_c = Vector2(W - 12.0 - DASH_R, H - 10.0 - DASH_R)
	view_btn = Rect2(W - 14.0 - 146.0, 30.0, 146.0, 26.0)
	loop_slots.clear()
	var gap := 6.0
	var n := maxi(1, n_slots)
	var cw := (bar.size.x - 16.0 - 4.0 - gap * (n - 1)) / n
	for i in n:
		loop_slots.append(Rect2(bar.position.x + 10.0 + i * (cw + gap), bar.position.y + 31.0, cw, 52.0))
	pocket_slots.clear()
	for i in POCKET_SIZE:
		pocket_slots.append(Rect2(pocket.position.x, pocket.position.y + 23.0 + i * 50.0, pw, 44.0))


func slot_rect(zone: String, i: int) -> Rect2:
	var rs := loop_slots if zone == "loop" else pocket_slots
	return rs[i] if i >= 0 and i < rs.size() else Rect2()


## The slot under a point, as { zone, i }, or null.
func card_at(p: Vector2):
	for i in loop_slots.size():
		if loop_slots[i].grow(0.5).has_point(p):
			return {"zone": "loop", "i": i}
	for i in pocket_slots.size():
		if pocket_slots[i].grow(0.5).has_point(p):
			return {"zone": "pocket", "i": i}
	return null


func in_cards_area(p: Vector2) -> bool:
	return bar.grow(0.5).has_point(p) or pocket.grow(0.5).has_point(p)


func on_view_btn(p: Vector2) -> bool:
	return view_btn.grow(4.0).has_point(p)


func on_dash(p: Vector2) -> bool:
	return p.distance_to(dash_c) <= DASH_R
