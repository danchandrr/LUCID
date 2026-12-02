## Reordering the Loop, independent of device. Touch drags, mouse drags, number keys and the
## controller cursor all become the same calls: pick a card up, put it down on another slot (swap).
## Time slows while a card is held, while slow time is held (Q / right mouse) and while the
## controller's trigger is held.
class_name LoopControl
extends RefCounted

const POCKET_SIZE := 3

var world: World
## The card picked up: { zone, i } or null.
var held = null
## The controller cursor (only shown while the trigger is held).
var cursor := {"zone": "loop", "i": 0}
var cursor_on := false
var _slow := {}


func _init(w: World) -> void:
	world = w


func has_card(zone: String, i: int) -> bool:
	return i >= 0 and i < world.loop.list(zone).size()


func is_slowing() -> bool:
	return not _slow.is_empty()


## Pick up the card in this slot, or, when one is held, drop it here (swapping).
## Selecting the held card again puts it back.
func select(zone: String, i: int) -> void:
	if world.phase != "play":
		return
	if held == null:
		if has_card(zone, i):
			held = {"zone": zone, "i": i}
			_set_slow("held", true)
		return
	if held.zone != zone or held.i != i:
		world.loop.swap(held.zone, held.i, zone, i)
	_drop()


func begin_drag(zone: String, i: int) -> void:
	held = null
	select(zone, i)


## Release a drag over a slot (or null for empty space, which cancels).
func end_drag(target) -> void:
	if held != null and target != null:
		select(target.zone, target.i)
	_drop()


func cancel() -> void:
	_drop()


func begin_hold() -> void:
	_set_slow("hold", true)


func end_hold() -> void:
	_set_slow("hold", false)


func begin_cursor() -> void:
	cursor_on = true
	_clamp_cursor()
	_set_slow("cursor", true)


func end_cursor() -> void:
	cursor_on = false
	_drop()
	_set_slow("cursor", false)


## Move the controller cursor. The Pocket column sits up and to the right of the Loop strip.
func move_cursor(dir: Vector2i) -> void:
	var n := world.loop.slots.size()
	if cursor.zone == "loop":
		if dir.x < 0:
			cursor.i = maxi(0, cursor.i - 1)
		elif dir.x > 0:
			if cursor.i < n - 1:
				cursor.i += 1
			else:
				cursor = {"zone": "pocket", "i": POCKET_SIZE - 1}
		elif dir.y < 0:
			cursor = {"zone": "pocket", "i": POCKET_SIZE - 1}
	else:
		if dir.y < 0:
			cursor.i = maxi(0, cursor.i - 1)
		elif dir.y > 0:
			if cursor.i < POCKET_SIZE - 1:
				cursor.i += 1
			else:
				cursor = {"zone": "loop", "i": n - 1}
		elif dir.x < 0:
			cursor = {"zone": "loop", "i": n - 1}
	_clamp_cursor()


func confirm_cursor() -> void:
	select(cursor.zone, cursor.i)


## Drop everything (menus opening, game over). The world ends slow time itself.
func reset() -> void:
	held = null
	cursor_on = false
	_slow.clear()


func _drop() -> void:
	held = null
	_set_slow("held", false)


func _clamp_cursor() -> void:
	var n := world.loop.slots.size() if cursor.zone == "loop" else POCKET_SIZE
	cursor.i = clampi(cursor.i, 0, n - 1)


func _set_slow(source: String, on: bool) -> void:
	var was := is_slowing()
	if on:
		_slow[source] = true
	else:
		_slow.erase(source)
	if is_slowing() and not was:
		world.begin_slow()
	elif was and not is_slowing():
		world.end_slow()
