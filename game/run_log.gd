## The run log: every finished run's time, rooms and where it ended, saved to user://run_log.json
## (IndexedDB on the web), so Daniel can see where runs end. Each record is also printed as one
## JSON line to the console (Safari's Web Inspector, or the terminal on desktop).
class_name RunLog
extends RefCounted

const PATH := "user://run_log.json"
## Runs kept in full; the per-room death counts keep counting past that.
const KEEP := 50

static var path := PATH


static func empty() -> Dictionary:
	return {
		"runs": [], "deaths": {}, "clears": 0, "total": 0,
		"shards": 8, "stitches": [], "deck": World.START_LOOP + World.START_POCKET,
		"pocket": World.START_POCKET.duplicate(), "unlocks": [], "relics": [],
		"stock": ["mirror_step", "milktooth", "lotus_purse"],
	}


static func load_log() -> Dictionary:
	if not FileAccess.file_exists(path):
		return empty()
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary) or not data.has("runs"):
		return empty()
	var out := empty()
	out.merge(data, true)
	return out


## Add one finished run (World.run_summary()). Returns the updated book.
static func record(summary: Dictionary) -> Dictionary:
	var book := load_log()
	if summary.has("run_id"):
		for previous in book.runs:
			if previous.get("run_id") == summary.run_id:
				return book
	var s := summary.duplicate(true)
	s.date = Time.get_datetime_string_from_system(false, true)
	if summary.has("run_id") and s.result in ["died","cleared"]:
		var cleared := maxi(0, int(s.rooms_reached)-1)
		var payout := cleared*2 + (4 if s.result == "cleared" else 0)
		if cleared > 0 and "lotus_purse" in book.relics:
			payout += 1
		s.shards_earned = payout
		book.shards += payout
	book.runs.append(s)
	while book.runs.size() > KEEP:
		book.runs.pop_front()
	book.total += 1
	if s.result == "cleared":
		book.clears += 1
	elif s.death_room > 0:
		var k := str(s.death_room)
		book.deaths[k] = int(book.deaths.get(k, 0)) + 1
	if s.has("shards_earned"):
		NightMarket.restock(book)
	if summary.has("deck"):
		book.deck = summary.deck.duplicate()
	if not save(book):
		return load_log()
	print("[run] ", JSON.stringify(s))
	return book


## "3:07"
static func fmt_time(seconds: float) -> String:
	var s := maxi(0, roundi(seconds))
	return "%d:%02d" % [s / 60, s % 60]


## One line: deaths per room across every logged run, e.g. "1: 0 · 2: 1 · … · 6 (boss): 4 · cleared 1".
static func deaths_line(book: Dictionary, rooms: Array) -> String:
	var parts := PackedStringArray()
	for i in rooms.size():
		var label := str(i + 1) + (" (boss)" if rooms[i].get("kind", "") == "boss" else "")
		parts.append("%s: %d" % [label, int(book.deaths.get(str(i + 1), 0))])
	parts.append("cleared %d" % int(book.clears))
	return " · ".join(parts)


## One line: this run's time in each room, with hits taken, e.g. "R1 0:42 · R2 1:05 (2 hits)".
static func rooms_line(summary: Dictionary) -> String:
	var parts := PackedStringArray()
	for r in summary.rooms:
		var hits := ""
		if r.hits > 0:
			hits = " (%d hit%s)" % [r.hits, "" if r.hits == 1 else "s"]
		parts.append("%s %s%s" % ["Boss" if r.kind == "boss" else "R%d" % r.room, fmt_time(r.time), hits])
	return " · ".join(parts)


## Replace the wallet and its corresponding purchase or run in a single file operation.
static func save(book: Dictionary) -> bool:
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(JSON.stringify(book))
	file.close()
	return stored and DirAccess.rename_absolute(temporary, path) == OK


static func upgrade_cost(book: Dictionary) -> int:
	return CardStitch.COST - (1 if "weavers_bobbin" in book.relics else 0)


static func upgrade(book: Dictionary, id: String) -> bool:
	var price := upgrade_cost(book)
	if (id not in book.deck and id not in book.pocket and id not in World.START_LOOP) or id not in CardStitch.BENEFITS or id in book.stitches or book.shards < price:
		return false
	var next := book.duplicate(true)
	next.shards -= price
	next.stitches.append(id)
	return commit_purchase(book, next)


static func commit_purchase(book: Dictionary, next: Dictionary) -> bool:
	if not save(next):
		return false
	book.merge(next, true)
	return true
