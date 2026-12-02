## The Loop engine: decides WHAT fires and WHEN, from the card order alone.
## It knows nothing about the world (enemies, positions, damage). The game reads the
## events it returns and runs each card's behavior from a registry keyed by card id.
## Pure GDScript: no scene or Node dependencies.
##
## Events are Dictionaries with a "type":
##   pulse     {slot}                       a slot fired (always first)
##   cycle     {}                           slot 0: a new Loop starts; nothing crosses the boundary
##   card      {card, kind, slot, inverted, strength, delay, echo, broken,
##              casts_before, casts_after, loop_length}   run this card's effect
##   prime     {slot, card}                 first card of a reacting pair waits (gold glow)
##   shaper    {slot, card}                 Echo/Invert readied for the next eligible card
##   silenced  {slot, card}                 the next card was silenced (silence_next)
##   flipped   {slot, card}                 a flip mark on this slot made the card fire inverted
##   dreamform {form, name, first, second, slot, primed_slot}   replaces both cards' effects
##   dud       {first, second, slot, primed_slot, reason, refund}   the second card fizzled
class_name LoopEngine
extends RefCounted

const DEFAULT_TUNING := {
	"pulse": 0.6,           # seconds between slots
	"echo_strength": 0.6,   # strength of an Echo repeat
	"echo_delay": 0.22,     # seconds after the original before the repeat lands
	"dud_refund": 15.0,     # Lucidity from a dud, at most once per Loop
	"pocket_size": 3,
}

var db: CardDb
var tuning := {}
## Card instances: { id, uid }. uid tells two copies of the same card apart.
var slots: Array = []
var pocket: Array = []

## Slot that fires on the next pulse.
var next := 0
## Seconds since the last pulse.
var timer := 0.0
## Slot that fired most recently (for the UI highlight).
var active := -1

## { slot, card, uid, echo } or null
var primed = null
var pending_echo := false
var pending_invert := false
var silenced := false
## Flip marks, keyed by slot index (Makura-gaeshi). The mark stays with the slot, not the card:
## moving a card out of a flipped slot is the counterplay. Spent the next time that slot fires.
var flips := {}
var refunded := false
var casts_this_loop := 0

var _uid := 0


func _init(card_db: CardDb, slot_ids: Array = [], pocket_ids: Array = [], tuning_overrides := {}) -> void:
	db = card_db
	tuning = DEFAULT_TUNING.duplicate()
	tuning.merge(tuning_overrides, true)
	for id in slot_ids:
		slots.append(make(id))
	for id in pocket_ids:
		pocket.append(make(id))


func make(id: String) -> Dictionary:
	assert(db.has_card(id), "Unknown card %s" % id)
	_uid += 1
	return {"id": id, "uid": _uid}


## Advance time. Returns every event from slots that fired during dt.
func tick(dt: float) -> Array:
	var out: Array = []
	if slots.is_empty():
		return out
	if next >= slots.size():
		next = 0
	timer += dt
	while timer >= tuning.pulse:
		timer -= tuning.pulse
		out.append_array(fire_next())
	return out


## Fire the next slot right now, ignoring the timer.
func fire_next() -> Array:
	if slots.is_empty():
		return []
	if next >= slots.size():
		next = 0
	var i := next
	var out := fire_at(i)
	active = i
	next = (i + 1) % slots.size()
	return out


## Fire one full Loop from the current position.
func fire_loop() -> Array:
	var out: Array = []
	for k in slots.size():
		out.append_array(fire_next())
	return out


## The next card to fire is silenced. No Phase 2 enemy uses this.
func silence_next() -> void:
	silenced = true


## Can this slot take a flip mark? Never the slot about to fire, so every flip is
## shown on the strip for at least one pulse before it takes effect. Never a Shaper.
func can_flip(i: int) -> bool:
	if i < 0 or i >= slots.size() or flips.has(i):
		return false
	if i == next % slots.size():
		return false
	return db.kind(slots[i].id) != "shaper"


## Makura-gaeshi's pillow: this slot's next firing is inverted. Returns false if refused.
func flip_slot(i: int) -> bool:
	if not can_flip(i):
		return false
	flips[i] = true
	return true


## Remove a flip mark (small Baku eats it). Returns false if the slot had none.
func clear_flip(i: int) -> bool:
	return flips.erase(i)


func is_flipped(i: int) -> bool:
	return flips.has(i)


func casts_after(i: int) -> int:
	var c := 0
	for j in range(i + 1, slots.size()):
		if db.kind(slots[j].id) == "cast":
			c += 1
	return c


func fire_at(i: int) -> Array:
	var out: Array = []
	var n := slots.size()
	if i < 0 or i >= n:
		return out
	var c: Dictionary = slots[i]

	out.append({"type": "pulse", "slot": i})
	if i == 0:
		out.append({"type": "cycle"})
		# Nothing crosses the Loop boundary. A card still primed from the last Loop fires alone.
		if primed != null:
			var pr = primed
			primed = null
			_fire_normal(pr.card, false, pr.slot, pr.echo, true, out)
		casts_this_loop = 0
		refunded = false
		pending_echo = false
		pending_invert = false

	# A flip mark is spent whenever its slot fires, whatever card sits there now.
	var flipped: bool = flips.erase(i)

	if primed != null:
		# The first card primed; this one releases the Dreamform or dud.
		var pr = primed
		primed = null
		var r = db.reaction(pr.card, c.id)
		var intact: bool = pr.slot == i - 1 and pr.slot < n and slots[pr.slot].uid == pr.uid
		# A flipped card fires inverted, and inverted cards never react: the pair breaks.
		if r != null and r.type != "normal" and intact and not flipped:
			_resolve(r, pr, c.id, i, out)
			return out
		# A reorder broke the pair: the primed card fires on its own, then this card carries on.
		_fire_normal(pr.card, false, pr.slot, pr.echo, true, out)

	if silenced:
		silenced = false
		out.append({"type": "silenced", "slot": i, "card": c.id})
		return out

	if db.kind(c.id) == "shaper":
		# Shapers wait for the next eligible card and skip over other shapers.
		if c.id == "echo":
			pending_echo = true
		else:
			pending_invert = true
		out.append({"type": "shaper", "slot": i, "card": c.id})
		return out

	var inv := pending_invert or flipped
	var echo := pending_echo
	pending_invert = false
	pending_echo = false
	if flipped:
		out.append({"type": "flipped", "slot": i, "card": c.id})

	# Inverted cards never react, so a card never primes into a flipped slot.
	# The last slot never primes (no crossing the boundary).
	if not inv and i < n - 1 and not flips.has(i + 1) and db.primes(c.id, slots[i + 1].id):
		primed = {"slot": i, "card": c.id, "uid": c.uid, "echo": echo}
		out.append({"type": "prime", "slot": i, "card": c.id})
		return out
	_fire_normal(c.id, inv, i, echo, false, out)
	return out


func _fire_normal(card: String, inverted: bool, slot: int, echo: bool, broken: bool, out: Array) -> void:
	var kind := db.kind(card)
	var before := casts_this_loop
	if kind == "cast":
		casts_this_loop += 1
	var ev := {
		"type": "card", "card": card, "kind": kind, "slot": slot, "inverted": inverted,
		"strength": 1.0, "delay": 0.0, "echo": false, "broken": broken,
		"casts_before": before, "casts_after": casts_after(slot), "loop_length": slots.size(),
	}
	out.append(ev)
	# Echo repeats the card at reduced strength. It never repeats Shapers or Dreamforms.
	if echo:
		var rep := ev.duplicate()
		rep.strength = tuning.echo_strength
		rep.delay = tuning.echo_delay
		rep.echo = true
		out.append(rep)


func _resolve(r: Dictionary, pr: Dictionary, second: String, slot: int, out: Array) -> void:
	if r.type == "dud":
		# Dec 2: the first card fires normally (with its Echo, if any); only the second fizzles.
		_fire_normal(pr.card, false, pr.slot, pr.echo, false, out)
		var refund: float = 0.0 if refunded else float(tuning.dud_refund)
		refunded = true
		out.append({
			"type": "dud", "first": pr.card, "second": second, "slot": slot,
			"primed_slot": pr.slot, "reason": r.dream_logic, "refund": refund,
		})
		return
	# Both cards of a fused pair count as Casts for Avalanche and Hallways.
	if db.kind(pr.card) == "cast":
		casts_this_loop += 1
	if db.kind(second) == "cast":
		casts_this_loop += 1
	out.append({
		"type": "dreamform", "form": r.form_id, "name": r.name, "first": pr.card,
		"second": second, "slot": slot, "primed_slot": pr.slot,
	})
	# An Echo waiting before the pair carries over to the next card after it.
	pending_echo = pr.echo


# ---------------- Reordering ----------------
# Reordering never resets the firing timer or re-fires spent slots: next/timer are untouched.

func list(zone: String) -> Array:
	return slots if zone == "loop" else pocket


## Swap a card with another card or an empty Pocket space.
## Returns false when nothing changed. Loop slots can't be left empty.
func swap(a: String, i: int, b: String, j: int) -> bool:
	if a == b and i == j:
		return false
	var A := list(a)
	var B := list(b)
	if i < 0 or i >= A.size():
		return false
	var src = A[i]
	if j < 0 or j >= B.size():
		if a == "loop" or b == "loop":
			return false
		A.remove_at(i)
		B.append(src)
		return true
	var dst = B[j]
	A[i] = dst
	B[j] = src
	return true


func add_slot(id: String) -> void:
	slots.append(make(id))


## Add to the Pocket. When it's full, the top (oldest) card is replaced.
func add_to_pocket(id: String) -> void:
	if pocket.size() >= tuning.pocket_size:
		pocket.pop_front()
	pocket.append(make(id))


## Order of card ids, for tests and saves.
func order(zone := "loop") -> Array:
	return list(zone).map(func(c): return c.id)
