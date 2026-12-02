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


func boss_rooms() -> Dictionary:
	var out := {}
	for realm_id in realms:
		for spec in realms[realm_id].rooms:
			if spec.kind == "boss":
				var room: Dictionary = spec.duplicate()
				room.realm = realm_id
				out[room.boss] = room
	return out
