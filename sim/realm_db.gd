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
	return build_template(template, layout.pick([40, 44]), layout.int_n(2) == 1,
		layout.int_n(template.furniture.size()), layout.pick(template.entries), layout.int_n(2))


## Reflect the authored plan and scale its tile pitch uniformly. All solid footprints
## stay on tile boundaries, including the single furnishing selected for the room.
func build_template(plan: Dictionary, pitch: int, mirror: bool, furnishing: int, entry: int, arcade: int) -> Arena:
	var width := int(plan.size[0])
	var depth := int(plan.size[1])
	var center := width * 0.5
	var furniture: Array = plan.furniture[furnishing]
	var blocks: Array = plan.blocks.duplicate()
	blocks.append([furniture[0], furniture[1], 1, 1])
	var props := []
	for i in blocks.size():
		var b: Array = blocks[i]
		var x := float(b[0]) + float(b[2]) / 2
		var kind := "plinth"
		if i == blocks.size() - 1:
			kind = "bench" if furnishing == 0 else "flower_box"
		props.append({"kind": kind, "x": (width - x if mirror else x) * pitch,
			"y": (float(b[1]) + float(b[3]) / 2) * pitch, "w": b[2] * pitch, "d": b[3] * pitch})
	var gap_y := (depth * 0.5 + (0.5 if arcade else -0.5)) * pitch
	return Arena.from_dict(plan.id, {
		"name": plan.name, "size": [width * pitch, depth * pitch], "tile": pitch,
		"start": [(entry + 0.5) * pitch, (depth - 1.5) * pitch],
		"edges": {"north": ["B01","B02","B04","B02","B01"], "west": ["B03"], "east": ["B03"], "south": ["edge"]},
		"exits": [[(center - 1) * pitch, 1.5 * pitch], [(center + 1) * pitch, 1.5 * pitch]],
		"spawns": [{"x": 1.5 * pitch, "y": gap_y, "via": "B03"}, {"x": (width - 1.5) * pitch, "y": gap_y, "via": "B03"}],
		"props": props})


func boss_rooms() -> Dictionary:
	var out := {}
	for realm_id in realms:
		for spec in realms[realm_id].rooms:
			if spec.kind == "boss":
				var room: Dictionary = spec.duplicate()
				room.realm = realm_id
				out[room.boss] = room
	return out
