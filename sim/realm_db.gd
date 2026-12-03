## Realms, their rooms and their arenas, loaded from design/realms.json. Pure data.
## New realms slot in as data: a run plays run.realms in order (Phase 2: just the Pursuit).
class_name RealmDb
extends RefCounted

const DEFAULT_PATH := "res://design/realms.json"

var run_realms: Array = []
## id -> { name, boss, rooms: [{ kind, tier | boss, arena }] }
var realms := {}
## id -> Arena
var arenas := {}

static var _default: RealmDb


static func get_default() -> RealmDb:
	if _default == null:
		var f := FileAccess.open(DEFAULT_PATH, FileAccess.READ)
		assert(f != null, "Can't open %s" % DEFAULT_PATH)
		var data = JSON.parse_string(f.get_as_text())
		assert(data is Dictionary, "%s is not a JSON object" % DEFAULT_PATH)
		_default = RealmDb.new(data)
	return _default


func _init(data: Dictionary = {}) -> void:
	if data.is_empty():
		return
	run_realms = data.run.realms
	realms = data.realms
	for id in data.arenas:
		arenas[id] = Arena.from_dict(id, data.arenas[id])
	for r in realms:
		for room in realms[r].rooms:
			assert(arenas.has(room.arena), "Realm %s uses unknown arena %s" % [r, room.arena])
			for hz in room.get("hazards", []):
				assert(DreamHazards.KINDS.has(hz), "Realm %s uses unknown hazard %s" % [r, hz])


## Every room of the run, in order: [{ realm, kind, tier | boss, arena }]
func run_rooms() -> Array:
	var out: Array = []
	for r in run_realms:
		for room in realms[r].rooms:
			var q: Dictionary = room.duplicate()
			q.realm = r
			out.append(q)
	return out


func arena(id: String) -> Arena:
	return arenas[id]


## Draw without replacement in groups, independently of combat timing and rewards.
func generate_room(realm_theme: String, run_seed: int, room_index: int) -> Arena:
	var pool: Array = realms[realm_theme].templates.duplicate()
	var group := floori(float(room_index) / pool.size())
	var draw := SeededRng.new(("%s/%d/pool/%d" % [realm_theme, run_seed, group]).hash())
	for i in room_index % pool.size():
		pool.remove_at(draw.int_n(pool.size()))
	var template: Dictionary = draw.pick(pool)
	var layout := SeededRng.new(("%s/%d/room/%d" % [realm_theme, run_seed, room_index]).hash())
	return build_template(template, layout)


## Repeat the middle row/column, then mirror the entire plan, anchors included.
func build_template(plan: Dictionary, layout: SeededRng) -> Arena:
	var base := Vector2i.ZERO
	for rect in plan.floor:
		base = base.max(Vector2i(rect[0] + rect[2], rect[1] + rect[3]))
	var extra := Vector2i(layout.int_n(3), layout.int_n(2))
	var size := base + extra
	var mirror := layout.int_n(2) == 1
	var pitch := 40
	var boundary := func(x: int, y: int) -> Vector2i:
		return Vector2i(x + (extra.x if x > base.x / 2 else 0),
			y + (extra.y if y > base.y / 2 else 0))
	var anchor := func(point: Array) -> Vector2:
		var cell: Vector2i = boundary.call(point[0], point[1])
		if mirror:
			cell.x = size.x - 1 - cell.x
		return (Vector2(cell) + Vector2.ONE * 0.5) * pitch
	var a := Arena.new()
	a.id = plan.id
	a.name = plan.name
	a.size = Vector2(size) * pitch
	a.tile = pitch
	a.favoured_enemy = plan.get("favour", "")
	a.central_block = plan.get("central_block", false)
	a.treads = plan.get("treads", false)
	for rect in plan.floor:
		var lo: Vector2i = boundary.call(rect[0], rect[1])
		var hi: Vector2i = boundary.call(rect[0] + rect[2], rect[1] + rect[3])
		for y in range(lo.y, hi.y):
			for x in range(lo.x, hi.x):
				a.floor_cells[Vector2i(size.x - 1 - x if mirror else x, y)] = true
	a.build_walls(size)
	a.start = anchor.call(layout.pick(plan.entries))
	for spot in plan.exits:
		a.exits.append(anchor.call(spot))
	for spot in plan.spawns:
		var pos: Vector2 = anchor.call(spot)
		a.spawns.append({"x": pos.x, "y": pos.y, "via": "B03"})
	var prop: Vector2 = anchor.call(layout.pick(plan.furniture))
	var kind: String = layout.pick(["bench", "flower_box"])
	a.props.append({"kind": kind, "x": prop.x, "y": prop.y, "w": pitch, "d": pitch,
		"r": 0.0, "h": Arena.PROP_H[kind]})
	return a


func boss_rooms() -> Dictionary:
	var out := {}
	for realm_id in realms:
		for spec in realms[realm_id].rooms:
			if spec.kind == "boss":
				var room: Dictionary = spec.duplicate()
				room.realm = realm_id
				out[room.boss] = room
	return out
