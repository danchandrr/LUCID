## Read-only lookup tables built from design/cards.json.
## Pure data: no scene or Node dependencies.
class_name CardDb
extends RefCounted

const DEFAULT_PATH := "res://design/cards.json"
const KINDS := ["cast", "shaper", "payoff"]
const REACTION_TYPES := ["dreamform", "dud", "normal"]

## id -> { id, name, kind, dream, effect, inverted, code_id, fallback }
var cards := {}
## "first>then" -> { first, then, type, name, result, dream_logic, form_id }
var reactions := {}
var forms: Array = []
var duds: Array = []
var normals: Array = []
var rules: Array = []
var card_ids: Array = []

static var _default: CardDb


## The shared database loaded from design/cards.json.
static func get_default() -> CardDb:
	if _default == null:
		_default = from_file(DEFAULT_PATH)
	return _default


static func from_file(path: String) -> CardDb:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "Can't open %s" % path)
	var data = JSON.parse_string(f.get_as_text())
	assert(data is Dictionary, "%s is not a JSON object" % path)
	return CardDb.new(data)


static func slug(s: String) -> String:
	var re := RegEx.create_from_string("[^a-z0-9]+")
	return re.sub(s.to_lower(), "_", true).trim_prefix("_").trim_suffix("_")


static func pair_key(first: String, then: String) -> String:
	return first + ">" + then


func _init(data: Dictionary = {}) -> void:
	if data.is_empty():
		return
	for c in data.get("cards", []):
		assert(KINDS.has(c.kind), "Card %s: unknown kind %s" % [c.id, c.kind])
		assert(not cards.has(c.id), "Duplicate card id %s" % c.id)
		cards[c.id] = {
			"id": c.id, "name": c.name, "kind": c.kind, "dream": c.get("dream", ""),
			"effect": c.get("effect", ""), "inverted": c.get("inverted", ""),
			"code_id": c.get("code_id", ""), "fallback": c.get("fallback", ""),
		}
		card_ids.append(c.id)
	for r in data.get("reactions", []):
		assert(REACTION_TYPES.has(r.type), "Reaction %s>%s: unknown type" % [r.first, r.then])
		assert(cards.has(r.first) and cards.has(r.then), "Reaction %s>%s: unknown card" % [r.first, r.then])
		var form_id = null
		if r.type == "dreamform" and r.name != null:
			form_id = slug(r.name)
		var def := {
			"first": r.first, "then": r.then, "type": r.type, "name": r.name,
			"result": r.result, "dream_logic": r.dream_logic, "form_id": form_id,
		}
		var key := pair_key(r.first, r.then)
		assert(not reactions.has(key), "Duplicate reaction %s" % key)
		reactions[key] = def
		match r.type:
			"dreamform": forms.append(def)
			"dud": duds.append(def)
			_: normals.append(def)
	rules = data.get("combat_rules", []).duplicate()


func has_card(id: String) -> bool:
	return cards.has(id)


func card(id: String) -> Dictionary:
	assert(cards.has(id), "Unknown card %s" % id)
	return cards[id]


func kind(id: String) -> String:
	return card(id).kind


func reaction(first: String, then: String):
	return reactions.get(pair_key(first, then))


## True if `first` primes when `then` sits right after it. Normal pairs never prime.
func primes(first: String, then: String) -> bool:
	var r = reaction(first, then)
	return r != null and r.type != "normal"


func form(form_id: String):
	for f in forms:
		if f.form_id == form_id:
			return f
	return null
