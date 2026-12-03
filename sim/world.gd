## The dream arena, ported from src/sim/world.ts (itself from reference/feel-test-v2.html).
## Pure GDScript: no scene or Node dependencies. The game scene reads this state and draws it.
## Units are the reference's CSS pixels and seconds, so the feel matches.
class_name World
extends RefCounted

const TUNING := {
	"move_speed": 175.0,
	"dash_speed": 620.0,
	"dash_time": 0.18,
	"dash_cooldown": 1.5,
	"lurch_speed": 520.0,
	"slow_scale": 0.1,
	"lucidity_drain": 35.0,
	"lucidity_regen": 4.0,
	"lucidity_start": 60.0,
	"lucidity_per_kill": 3.0,
	"hearts": 5,
	"floor_bar": 78.0,
	"max_slots": 6,
}

## Doors after a cleared room (GAME_PLAN, "A run"): each shows its reward. Two different kinds,
## drawn by weight among the ones that would do something (Slot needs room, Rest needs a lost heart).
const EXIT_WEIGHTS := {"card": 5.0, "slot": 2.0, "rest": 3.0}
const EXIT_LABELS := {"card": "Card", "slot": "Slot", "rest": "Rest"}
const REST_HEAL := 2
## Walking within this of a door (ground units) goes through it.
const EXIT_REACH := Vector2(30.0, 34.0)

const START_LOOP :=["rain", "frost", "moth_swarm", "avalanche"]
const START_POCKET := ["lamp", "updraft", "falling_piano"]

## The Phase 2 roster (CLAUDE.md, "Cast and Phase 2 roster"). "knot" is the Old Hag's circle center.
const TYPES := {
	"mare": {"hp": 26.0, "sp": 55.0, "r": 14.0, "role": "enemy_body"},
	"oneiroi": {"hp": 7.0, "sp": 70.0, "r": 7.0, "role": "enemy_glint"},
	"alp": {"hp": 34.0, "sp": 40.0, "r": 15.0, "role": "enemy_cloth"},
	"old_hag": {"hp": 30.0, "sp": 45.0, "r": 13.0, "role": "enemy_smoke"},
	"makura_gaeshi": {"hp": 20.0, "sp": 50.0, "r": 10.0, "role": "enemy_glint"},
	"knot": {"hp": 1.0, "sp": 0.0, "r": 9.0, "role": "enemy_glint"},
	# the Pursuit realm's boss: numbers live in sim/phobetor.gd (Phobetor.STATS)
	"phobetor": Phobetor.STATS,
}

## Enemy timings. Every attack has a tell (anticipation, marked on the ground or the Loop strip)
## long enough to step or dash out of: no unavoidable damage.
const FOE := {
	"mare_range": 175.0, "mare_tell": 0.7, "mare_charge": 0.35, "mare_speed": 430.0, "mare_rest": 0.8,
	"oneiroi_hover": 150.0, "oneiroi_tell": 0.9, "oneiroi_cd": 4.0, "oneiroi_shot": 120.0, "oneiroi_group": 3,
	"alp_range": 140.0, "alp_tell": 1.0, "alp_cone_len": 170.0, "alp_cone_half": 0.25, "alp_rest": 1.2, "alp_recover_dmg": 1.5,
	"hag_range": 130.0, "hag_tell": 0.9, "hag_r": 85.0, "hag_slow": 0.55, "hag_circle_t": 10.0, "hag_rest": 1.0,
	"makura_tell": 1.0, "makura_cd": 4.5, "makura_pillow": 190.0,
}
## These never deal contact damage.
const NO_CONTACT := ["oneiroi", "knot"]

## The arena's ground size (W x FL). Rooms set it from their arena; resize() sets an open,
## prop-free arena (tests and tools).
var W := 844.0
var H := 390.0
var FL := 312.0
var db: CardDb
var realms: RealmDb
## This room's ground (walls, spawn gaps, props as light cover), or null for an open arena.
var arena: Arena = null
## The run: every room in order, the current one (1-based), and per-room stats for the run log:
## [{ room, realm, kind, time, hits, died }]
var rooms: Array = []
var room := 0
var stats: Array = []
## Real seconds since the run started (slow motion counts at full speed: it's the player's time).
var run_time := 0.0
## The room the Sleeper fell in (0 = still going, or cleared).
var death_room := 0
var rng: SeededRng
var _requested_seed: int
var _room_spawns: SeededRng
const MIN_SPAWN_TILES := 4
const FLOCK_SPREAD := 18.0
var fx: Effects

var loop: LoopEngine
var stitched_cards: Array = []
var P: SimPlayer
var enemies: Array = []
var proj: Array = []
var eproj: Array = []
var orbs: Array = []
var haz: Array = []
var zones: Array = []
var pianos: Array = []
var rings: Array = []
var parts: Array = []
var pops: Array = []
## Loop-strip feedback for the HUD: { type: pulse | fire | dud, slot, t, ... }. Presentation only.
var ui_events: Array = []
var doors: Array = []
var lines: Array = []
var allies: Array = []
## Delayed effects: { t, f: Callable }
var queue: Array = []
var spawn_q: Array = []
var trail: Array = []
var last_trail: Array = []

## { target: SimEnemy or null, point: Vector2, affected: Array }
var prev_cast = null
## Id of the last Cast card the player fired (the Oneiroi copy it). "" = none yet.
var last_cast := ""
var origin = null      # Vector2 or null
var origin_t := false
var refl = null        # Vector2 or null

var luc := 60.0
var slow := false
## Combat difficulty tier (the old wave number; combat room N uses tier N).
var wave := 0
var between := -1.0
## title, play, reward, over (fell asleep for good), cleared (realm cleared)
var phase := "title"
var practice_boss := ""
const DODGE_ENEMIES := {
	"mare": "Mare", "alp": "Alp", "oneiroi": "Oneiroi",
	"old_hag": "Old Hag", "makura_gaeshi": "Makura-gaeshi",
}
var practice_enemy := ""
var forms := {}
var shake := 0.0
var flash := 0.0
var time := 0.0
## { options: Array, slot: bool } or null
var reward = null
## Open doors after a cleared room: [{ kind: card | slot | rest, x, y, label }]. Empty while fighting.
var exits: Array = []
## The realm's hazards (sim/dream_hazards.gd): the live ones, the kinds this room uses, and the
## countdown to the next one.
var perils: Array = []
var peril_kinds: Array = []
var peril_cd := 0.0
## Seconds this room has been fought (hazards come faster the longer it goes uncleared), the
## room's gap between hazards and how many may be live at once.
var peril_time := 0.0
var peril_every: Vector2 = DreamHazards.HAZ.every
var peril_max: int = DreamHazards.HAZ.max_active
## Small Baku, the companion (sim/small_baku.gd).
var baku: SmallBaku


func _init(seed_in: int = -1, card_db: CardDb = null) -> void:
	db = card_db if card_db != null else CardDb.get_default()
	realms = RealmDb.get_default()
	_requested_seed = seed_in
	rng = SeededRng.new(seed_in)
	fx = Effects.new()
	reset()


func form_count() -> int:
	return db.forms.size()


## An open arena the size of a w x h screen (minus the Loop strip), with no walls or props.
func resize(w: float, h: float) -> void:
	_room_spawns = null
	arena = null
	W = w
	H = h
	FL = h - TUNING.floor_bar
	if P:
		P.x = clamp_x(P.x)
		P.y = clamp_y(P.y)


## Use a room's arena: its size becomes the playfield.
func use_arena(a: Arena) -> void:
	_room_spawns = null
	arena = a
	W = a.size.x
	FL = a.size.y
	H = FL + TUNING.floor_bar


func reset(pocket: Array = START_POCKET) -> void:
	stitched_cards = []
	_room_spawns = null
	practice_enemy = ""
	practice_boss = ""
	P = SimPlayer.new()
	P.x = W / 2.0
	P.y = FL * 0.55
	if arena != null:
		P.x = arena.start.x
		P.y = arena.start.y
	P.hp = TUNING.hearts
	loop = LoopEngine.new(db, START_LOOP, pocket)
	enemies = []; proj = []; eproj = []; orbs = []; haz = []
	zones = []; pianos = []; rings = []; parts = []; pops = []; ui_events = []
	doors = []; lines = []; allies = []; queue = []; spawn_q = []
	trail = []; last_trail = []
	prev_cast = null; last_cast = ""; origin = null; origin_t = false; refl = null
	luc = TUNING.lucidity_start; slow = false; wave = 0; between = -1.0
	forms = {}; shake = 0.0; flash = 0.0; time = 0.0; reward = null; exits = []
	rooms = []; room = 0; stats = []; run_time = 0.0; death_room = 0
	perils = []; peril_kinds = []; peril_cd = 0.0; peril_time = 0.0
	peril_every = DreamHazards.HAZ.every; peril_max = DreamHazards.HAZ.max_active
	baku = SmallBaku.new()
	baku.place_near(P)


## Ground anchors shared by collision, architecture and walk-up interactions.
const SANCTUARY_SIZE := Vector2(1400, 800)
const ISLAND := [Vector2(40,225), Vector2(180,65), Vector2(1060,40), Vector2(1340,150),
	Vector2(1370,510), Vector2(1230,690), Vector2(840,775), Vector2(310,745), Vector2(45,620)]
const BIG_BAKU := Vector2(680,320)
const PORTAL := Vector2(947,150)
const STATIONS := {
	"baku": BIG_BAKU, "codex": Vector2(320,305), "workshop": Vector2(1040,400),
	"alcove": Vector2(370,580), "shop": Vector2(1110,610), "portal": PORTAL,
}
const POND := Vector2(724,626)
const POND_RADII := Vector2(160,78)
var sanctuary_contact := ""


static func stone(index: int) -> Vector2:
	return POND + Vector2((index - 3) * 49, sin(index * 0.85) * 12)


static func sanctuary_walkable(p: Vector2, radius: float) -> bool:
	for i in ISLAND.size():
		var a: Vector2 = ISLAND[i]
		var edge: Vector2 = ISLAND[(i + 1) % ISLAND.size()] - a
		if edge.normalized().cross(p - a) < radius:
			return false
	if ((p - POND) / (POND_RADII + Vector2.ONE * radius)).length_squared() < 1.0:
		for i in 7:
			if ((p - stone(i)) / Vector2(31,20)).length_squared() <= 1.0:
				return true
		return false
	return true


func enter_sanctuary() -> void:
	var arrival_hp := maxi(1, P.hp)
	resize(SANCTUARY_SIZE.x, SANCTUARY_SIZE.y + TUNING.floor_bar)
	reset()
	phase = "sanctuary"
	P.hp = arrival_hp
	P.x = BIG_BAKU.x
	P.y = BIG_BAKU.y + 125
	sanctuary_contact = ""


func nearby_sanctuary_marker() -> String:
	for id: String in STATIONS:
		if P.pos().distance_to(STATIONS[id]) <= 33:
			return id
	return ""


## Start a fresh run: the realm's rooms in order (design/realms.json).
func stitch_bonus(id: String) -> float:
	return float(CardStitch.BENEFITS[id][0]) if id in stitched_cards else 0.0


func start(stitches: Array = [], pocket: Array = START_POCKET) -> void:
	reset(pocket)
	stitched_cards = stitches.duplicate()
	rng = SeededRng.new(_requested_seed)
	rooms = realms.run_rooms()
	phase = "play"
	start_room()


func start_dodge_practice(enemy_id: String) -> void:
	if not DODGE_ENEMIES.has(enemy_id):
		return
	reset()
	practice_enemy = enemy_id
	if enemy_id == "makura_gaeshi":
		# Practice flips can fire and clear without damaging the thrower.
		loop = LoopEngine.new(db, ["mirror_step", "mirror_step", "mirror_step", "mirror_step"])
	var courtyard: Dictionary = realms.run_rooms()[0].duplicate()
	courtyard.kind = "dodge_practice"
	courtyard.hazards = []
	rooms = [courtyard]
	phase = "play"
	start_room()


func start_boss_practice(boss_id: String) -> void:
	var choices := realms.boss_rooms()
	if not choices.has(boss_id):
		return
	reset()
	practice_boss = boss_id
	rooms = [choices[boss_id]]
	phase = "play"
	start_room()


## The room being played: { realm, kind, tier | boss, arena }, or {} outside a run.
func room_spec() -> Dictionary:
	if room < 1 or room > rooms.size():
		return {}
	return rooms[room - 1]


func is_boss_room() -> bool:
	return room_spec().get("kind", "") == "boss"


func is_last_room() -> bool:
	return not rooms.is_empty() and room >= rooms.size()


## Enter the next room: set its arena, put the Sleeper at the entrance, and fill it.
func start_room() -> void:
	room += 1
	var spec := room_spec()
	if spec.is_empty():
		start_wave() # outside a run (tests, tools): one more open-ended wave
		return
	if spec.kind == "combat" and realms.realms[spec.realm].has("templates"):
		use_arena(realms.generate_room(spec.realm, rng.seed_value, room - 1))
		_room_spawns = SeededRng.new(("%s/%d/spawns/%d" % [spec.realm, rng.seed_value, room]).hash())
	else:
		use_arena(realms.arena(spec.arena))
	P.x = arena.start.x
	P.y = arena.start.y
	trail = []; last_trail = []
	perils = []
	peril_kinds = spec.get("hazards", [])
	var every: Array = spec.get("hazard_every", [])
	peril_every = Vector2(every[0], every[1]) if every.size() == 2 else DreamHazards.HAZ.every
	peril_max = int(spec.get("hazard_max", DreamHazards.HAZ.max_active))
	peril_cd = DreamHazards.HAZ.first
	peril_time = 0.0
	baku.hungry = practice_enemy != "makura_gaeshi" # let the first practice pillow demonstrate the flip
	baku.eat_t = 0.0
	baku.place_near(P)
	stats.append({"room": room, "realm": spec.realm, "template": arena.name, "kind": spec.kind, "time": 0.0, "hits": 0, "died": false})
	if practice_enemy != "":
		spawn(practice_enemy, P.pos() + Vector2(-145, -45))
		if practice_enemy == "oneiroi":
			do_card({"kind": "cast", "card": "lamp", "inverted": false, "strength": 1.0, "echo": false})
	elif spec.kind == "boss":
		spawn_q = [{"t": 1.0, "type": spec.boss}]
		between = -1.0
		pop(W / 2.0, FL * 0.3, "Phobetor, the Pursuer", ArtPalette.c("fx_text"), true)
	else:
		wave = int(spec.tier) - 1
		start_wave()


# ---------------- helpers ----------------
func rnd(a: float, b: float) -> float:
	return rng.range_f(a, b)


func clamp_x(x: float) -> float:
	return clampf(x, 14.0, W - 14.0)


func clamp_y(y: float) -> float:
	return clampf(y, 14.0, FL - 14.0)


static func dist(a, b) -> float:
	return Vector2(a.x - b.x, a.y - b.y).length()


static func at(p) -> Vector2:
	return Vector2(p.x, p.y)


## Can be targeted and hit: not dead, not banished, not mid-leap (Phobetor's pounce).
func live(e: SimEnemy) -> bool:
	return not e.dead and not (e.ban > 0.0) and not e.leap


func alive() -> Array:
	return enemies.filter(func(e): return live(e))


func immob(e: SimEnemy) -> bool:
	return e.fr > 0.0 or e.air > 0.0 or e.pin > 0.0 or e.stun > 0.0


func part(x: float, y: float, col: Color, sp := 80.0, n := 1) -> void:
	for k in n:
		var a := rnd(0.0, 6.28)
		var s := rnd(0.3, 1.0) * sp
		parts.append({"x": x, "y": y, "vx": cos(a) * s, "vy": sin(a) * s, "t": rnd(0.3, 0.7), "col": col})


func pop(x: float, y: float, text: String, col = null, big := false) -> void:
	if col == null:
		col = ArtPalette.c("fx_text")
	pops.append({"x": x, "y": y, "rise": 0.0, "text": text, "col": col, "big": big, "t": 1.7 if big else 0.9})


func nearest(from = null, filter: Callable = Callable()):
	if from == null:
		from = P
	var best = null
	var bd := 1e9
	for e in enemies:
		if not live(e) or (filter.is_valid() and not filter.call(e)):
			continue
		var d := dist(from, e)
		if d < bd:
			bd = d
			best = e
	return best


func within(pt, r: float, filter: Callable = Callable()) -> Array:
	var out: Array = []
	for e in enemies:
		if live(e) and Vector2(e.x - pt.x, e.y - pt.y).length() < r + e.r and (not filter.is_valid() or filter.call(e)):
			out.append(e)
	return out


func hurt(e: SimEnemy, d: float, area := false) -> void:
	if not live(e):
		return
	if e.expo > 0.0:
		d *= 1.5
		e.expo = 0.0
	if area and e.wet > 0.0:
		d *= 1.5
		e.wet = 0.0
	if area and e.type == "oneiroi":
		d = maxf(d, e.hp) # area damage clears the swarm
	if e.type == "alp" and e.st == "rest":
		d *= FOE.alp_recover_dmg # punish its recovery
	if e.boss and e.st == "rest":
		d *= Phobetor.RECOVER_DMG # his recovery is the window to land Casts
	e.hp -= d
	e.flash = 0.1
	pop(e.x + rnd(-6, 6), e.y - e.r - 6.0 - (14.0 if e.air > 0.0 else 0.0), str(roundi(d)), ArtPalette.c("fx_text"))
	if e.boss:
		Phobetor.check_phase(self, e)
	if e.hp <= 0.0:
		kill(e)


func kill(e: SimEnemy) -> void:
	if e.dead:
		return
	e.dead = true
	luc = minf(100.0, luc + TUNING.lucidity_per_kill)
	part(e.x, e.y, e.col, 120.0, 10)
	if e.boss:
		part(e.x, e.y, ArtPalette.c("enemy_glint"), 200.0, 30)
		shake = 0.4
		pop(W / 2.0, FL * 0.3, "Phobetor loses the trail", ArtPalette.c("fx_text"), true)
	if e.type == "knot":
		# Striking the knot unravels the Old Hag's circle.
		zones = zones.filter(func(z): return z.get("knot") != e)
		rings.append({"x": e.x, "y": e.y, "r": FOE.hag_r, "t": 0.35, "col": ArtPalette.c("enemy_smoke")})


func ring(x: float, y: float, r: float, dmg: float, col: Color) -> Array:
	rings.append({"x": x, "y": y, "r": r, "t": 0.35, "col": col})
	var hit := within(Vector2(x, y), r)
	for e in hit:
		hurt(e, dmg, true)
	return hit


func hit_player() -> void:
	if P.inv > 0.0 or P.dt > 0.0:
		return
	if P.shield > 0:
		P.shield = 0
		P.shield_t = 0.0
		P.inv = 0.4
		pop(P.x, P.y - 24, "shield!", ArtPalette.c("lucid"))
		return
	P.hp -= 1
	P.inv = 0.9
	shake = 0.3
	if not stats.is_empty():
		stats.back().hits += 1
	part(P.x, P.y, ArtPalette.c("fx_hurt"), 140.0, 12)
	if P.hp <= 0:
		game_over()


## Give the Sleeper a shield. duration 0 = lasts until hit; >0 = fades after that many seconds.
func give_shield(duration := 0.0) -> void:
	if P.shield > 0 and P.shield_t == 0.0:
		return # already holding a lasting shield
	P.shield = 1
	P.shield_t = 0.0 if duration <= 0.0 else maxf(P.shield_t, duration)


func door(x: float, y: float) -> void:
	doors.append({"x": x, "y": y, "t": 0.6})


func prev_targets() -> Array:
	if prev_cast == null:
		return []
	return prev_cast.affected.filter(func(e): return live(e))


## The previous Cast's target. Falls back to the nearest enemy when it's gone.
func prev_target(o):
	if prev_cast != null and prev_cast.target != null and live(prev_cast.target):
		return prev_cast.target
	var a := prev_targets()
	return a[0] if not a.is_empty() else nearest(o)


func shoot(x: float, y: float, tx: float, ty: float, o: Dictionary) -> void:
	var sp: float = o.get("sp", 360.0)
	var d := Vector2(tx - x, ty - y).length()
	if d == 0.0:
		d = 1.0
	var p := {"x": x, "y": y, "vx": (tx - x) / d * sp, "vy": (ty - y) / d * sp, "t": 1.6, "hit": {}, "r": 5.0, "col": ArtPalette.c("fx_ivory")}
	p.merge(o, true)
	p.erase("sp")
	proj.append(p)


func sample_pts(tr: Array, n: int) -> Array:
	if tr.size() <= n:
		return tr.duplicate()
	var out: Array = []
	for j in n:
		out.append(tr[floori(j * (tr.size() - 1) / float(n - 1))])
	return out


# ---------------- player ----------------
func dash() -> void:
	if phase != "play" or P.dcd > 0.0:
		return
	P.dt = TUNING.dash_time
	P.dcd = TUNING.dash_cooldown
	P.inv = maxf(P.inv, 0.25)
	part(P.x, P.y, ArtPalette.c("sleeper_thread"), 60.0, 8)


## Slow time if there's Lucidity to spend.
func begin_slow() -> void:
	if luc > 1.0:
		slow = true


func end_slow() -> void:
	slow = false


# ---------------- the Loop ----------------
func handle(ev: Dictionary) -> void:
	match ev.type:
		"pulse":
			last_trail = trail # Footfall path since the previous firing
			ui_events.append({"type": "pulse", "slot": ev.slot, "t": 0.3})
			trail = [Vector2(P.x, P.y)]
		"cycle":
			# Dec 2: effects that lasted "until the next card fires" now last until the Loop ends.
			for e in enemies:
				e.heavy = 0
		"card":
			ui_events.append({"type": "fire", "slot": ev.slot, "inverted": ev.inverted, "t": 0.45})
			if ev.delay > 0.0:
				queue.append({"t": ev.delay, "f": do_card.bind(ev)})
			else:
				do_card(ev)
		"prime":
			pop(P.x, P.y - 26, db.card(ev.card).name + " primes…", ArtPalette.c("fx_dreamform"))
		"shaper":
			pop(P.x, P.y - 26, db.card(ev.card).name + "…", ArtPalette.c("fx_dreamform"))
		"silenced":
			pop(P.x, P.y - 28, db.card(ev.card).name + " silenced", ArtPalette.c("fx_shush"))
		"flipped":
			pop(P.x, P.y - 28, db.card(ev.card).name + " flipped", ArtPalette.c("loop_flip"))
		"dud":
			ui_events.append({"type": "dud", "slot": ev.slot, "primed_slot": ev.primed_slot, "t": 0.9})
			if ev.refund > 0.0:
				luc = minf(100.0, luc + ev.refund)
				pop(P.x, P.y - 14, "+%d Lucidity" % roundi(ev.refund), ArtPalette.c("lucid_text"))
			pop(P.x, P.y - 32, "%s fizzled: %s" % [db.card(ev.second).name, str(ev.reason).trim_suffix(".")], ArtPalette.c("fx_shush"))
			part(P.x, P.y, ArtPalette.c("fx_dud"), 50.0, 8)
		"dreamform":
			var is_new := not forms.has(ev.form)
			forms[ev.form] = true
			pop(W / 2.0, FL * 0.3, ("New Dreamform: " if is_new else "") + str(ev.name), ArtPalette.c("fx_dreamform"), true)
			var o := take_origin("")
			assert(fx.forms.has(ev.form), "No Dreamform behavior registered for %s" % ev.form)
			var res = fx.forms[ev.form].call(self, o)
			if res != null:
				prev_cast = res


func take_origin(id: String) -> Vector2:
	if id == "mirror_step":
		return Vector2(P.x, P.y)
	if origin != null:
		var o: Vector2 = origin
		origin = null
		refl = null
		return o
	if origin_t:
		origin_t = false
		var t = nearest(P)
		if t != null:
			door(t.x, t.y)
			return Vector2(t.x, t.y)
	return Vector2(P.x, P.y)


func do_card(ev: Dictionary) -> void:
	var id: String = ev.card
	var inv: bool = ev.inverted
	var k: float = ev.strength
	if ev.kind == "cast":
		assert(fx.casts.has(id), "No Cast behavior registered for %s" % id)
		var o := take_origin(id)
		if not ev.echo:
			last_cast = id
		var res = fx.casts[id].call(self, inv, k, o)
		if res != null:
			prev_cast = res
		if inv and not ev.echo:
			pop(P.x, P.y - 40, "Inverted " + db.card(id).name, ArtPalette.c("fx_dreamform"))
	else:
		assert(fx.payoffs.has(id), "No Payoff behavior registered for %s" % id)
		fx.payoffs[id].call(self, inv, k, ev)


# ---------------- waves ----------------
func start_wave() -> void:
	wave += 1
	var n := wave
	var cnt := 4 + n * 2
	spawn_q = []
	for k in cnt:
		var t := "mare"
		var roster_rng := _room_spawns if _room_spawns != null else rng
		var r := roster_rng.next()
		if n == 1:
			# Wave 1 teaches the two ground tells: the Mare's lane and the Alp's cone.
			t = "alp" if k == 3 or k == 5 else "mare"
		elif n == 2:
			# Wave 2 introduces the rest, one at a time.
			t = ["mare", "oneiroi", "mare", "makura_gaeshi", "alp", "old_hag", "mare", "oneiroi"][k % 8]
		else:
			if r < 0.3: t = "mare"
			elif r < 0.48: t = "oneiroi"
			elif r < 0.66: t = "alp"
			elif r < 0.82: t = "old_hag"
			else: t = "makura_gaeshi"
			if arena != null and not arena.favoured_enemy.is_empty() and roster_rng.next() < 0.2:
				t = arena.favoured_enemy
		spawn_q.append({"t": k * 0.45, "type": t})
	between = -1.0


## One wave entry. The Oneiroi arrive as a small swarm from one side.
func spawn_entry(type: String) -> void:
	var lead := spawn(type)
	if type == "oneiroi":
		for k in FOE.oneiroi_group - 1:
			var placement := _room_spawns if _room_spawns != null else rng
			spawn(type, lead.pos() + Vector2(placement.range_f(-FLOCK_SPREAD, FLOCK_SPREAD),
				placement.range_f(-FLOCK_SPREAD, FLOCK_SPREAD)))


func spawn(type: String, at_pos = null) -> SimEnemy:
	var T: Dictionary = TYPES[type]
	var x: float
	var y: float
	if at_pos != null:
		x = at_pos.x
		y = at_pos.y
	elif _room_spawns != null:
		# Opposite arcade mouths are more than two exclusion radii apart.
		# Reserve room for even the furthest diagonal member of a flock.
		var clearance := arena.tile * MIN_SPAWN_TILES
		if type == "oneiroi":
			clearance += Vector2.ONE.length() * FLOCK_SPREAD
		var eligible := arena.spawns.filter(func(s): return P.pos().distance_to(Vector2(s.x, s.y)) >= clearance)
		var gap: Dictionary = _room_spawns.pick(eligible)
		x = gap.x
		y = gap.y
	elif arena != null and not arena.spawns.is_empty():
		# walls: enemies walk in through the doors, gate and arches
		var gaps := arena.spawns_via("B04") if type == "phobetor" else arena.spawns
		if type == "phobetor":
			var safe_gap := func(s): return P.pos().distance_to(Vector2(s.x, s.y)) >= arena.tile * MIN_SPAWN_TILES + 14.0
			gaps = gaps.filter(safe_gap)
			if gaps.is_empty():
				gaps = arena.spawns.filter(safe_gap)
		var s: Dictionary = gaps[rng.int_n(gaps.size())]
		var along := rnd(-14, 14)
		x = s.x + (along if s.y < 0.0 or s.y > FL else 0.0)
		y = s.y + (along if s.x < 0.0 or s.x > W else 0.0)
	else:
		var side := rng.int_n(4)
		if side == 0:
			x = rnd(0, W); y = -14.0
		elif side == 1:
			x = W + 14.0; y = rnd(0, FL)
		elif side == 2:
			x = rnd(0, W); y = FL + 10.0
		else:
			x = -14.0; y = rnd(0, FL)
	var hp: float = T.hp if type == "knot" else roundf(T.hp * (1.0 + 0.12 * (maxi(1, wave) - 1)))
	var e := SimEnemy.new()
	e.type = type; e.x = x; e.y = y; e.r = T.r; e.sp = T.sp; e.col = ArtPalette.c(T.role)
	e.hp = hp; e.max_hp = hp
	e.wa = rnd(0, 6.28); e.cd = rnd(1.5, 2.5)
	if type == "phobetor":
		Phobetor.make(e)
	enemies.append(e)
	return e


## The boss this room, or null.
func boss() -> SimEnemy:
	for e in enemies:
		if e.boss and not e.dead:
			return e
	return null


## slot = false: pick 1 of 3 new cards for the Pocket.
## slot = true (the Slot door, Daniel, Dec 2): no new card. The Loop gets one more slot and the
## player moves one of their own Pocket cards into it, so the Pocket loses that card.
func show_reward(slot := false) -> void:
	phase = "reward"
	slow = false
	var options: Array = []
	if slot and loop.slots.size() < TUNING.max_slots and not loop.pocket.is_empty():
		for c in loop.pocket:
			if not options.has(c.id):
				options.append(c.id)
		reward = {"options": options, "slot": true}
		return
	while options.size() < 3:
		var c = rng.pick(db.card_ids)
		if not options.has(c):
			options.append(c)
	reward = {"options": options, "slot": false}


func pick_reward(id: String) -> void:
	if reward == null:
		return
	if reward.slot:
		var i := loop.order("pocket").find(id)
		if i < 0:
			return
		loop.pocket.remove_at(i)
		loop.add_slot(id)
	else:
		loop.add_to_pocket(id)
	reward = null
	phase = "play"
	start_room()


## Door kinds that would do something right now.
func exit_kinds() -> Array:
	var out := ["card"]
	if loop.slots.size() < TUNING.max_slots and not loop.pocket.is_empty():
		out.append("slot")
	if P.hp < TUNING.hearts:
		out.append("rest")
	return out


## Open the doors on the north wall: up to two different kinds, drawn by weight (seeded).
func open_exits() -> void:
	slow = false
	var pool := exit_kinds()
	var kinds: Array = []
	while kinds.size() < 2 and not pool.is_empty():
		var total := 0.0
		for k in pool:
			total += EXIT_WEIGHTS[k]
		var roll := rng.next() * total
		var chosen: String = pool.back()
		for k in pool:
			roll -= EXIT_WEIGHTS[k]
			if roll < 0.0:
				chosen = k
				break
		kinds.append(chosen)
		pool.erase(chosen)
	var spots: Array = arena.exits if arena != null and arena.exits.size() >= 2 else [Vector2(W * 0.3, 72.0), Vector2(W * 0.7, 72.0)]
	exits = []
	for i in kinds.size():
		var at: Vector2 = spots[i] if kinds.size() > 1 else spots[0].lerp(spots[1], 0.5)
		exits.append({"kind": kinds[i], "x": at.x, "y": at.y, "label": EXIT_LABELS[kinds[i]]})
	pop(W / 2.0, FL * 0.3, "Choose a door", ArtPalette.c("fx_text"), true)


## The door the Sleeper is standing in, or null.
func exit_at(pt: Vector2):
	for ex in exits:
		var dy: float = pt.y - ex.y
		if absf(pt.x - ex.x) <= EXIT_REACH.x and dy >= -14.0 and dy <= EXIT_REACH.y:
			return ex
	return null


## Go through a door: claim its reward, then the next room (a card pick comes first).
func take_exit(ex: Dictionary) -> void:
	exits = []
	match ex.kind:
		"slot":
			show_reward(true)
		"rest":
			P.hp = mini(TUNING.hearts, P.hp + REST_HEAL)
			start_room()
			pop(P.x, P.y - 30.0, "Rested +%d" % REST_HEAL, ArtPalette.c("fx_text"))
		_:
			show_reward(false)


## The room is empty: open its doors, or, after the last room, the realm is cleared.
func room_cleared() -> void:
	proj = []; eproj = []; haz = []; allies = []; perils = []
	if is_last_room():
		phase = "cleared"
		slow = false
	else:
		open_exits()


func game_over() -> void:
	phase = "over"
	slow = false
	death_room = room
	if not stats.is_empty():
		stats.back().died = true


## A plain summary of the run for the run log: { result, rooms_reached, time, death_room, rooms }.
func run_summary() -> Dictionary:
	var spec := room_spec()
	return {
		"result": "cleared" if phase == "cleared" else ("died" if phase == "over" else "quit"),
		"seed": rng.seed_value,
		"realm": spec.get("realm", ""),
		"rooms_reached": room,
		"time": snappedf(run_time, 0.1),
		"death_room": death_room,
		"death_kind": room_spec().get("kind", "") if death_room > 0 else "",
		"rooms": stats.map(func(s): return {"room": s.room, "kind": s.kind, "template": s.template, "time": snappedf(s.time, 0.1), "hits": s.hits, "died": s.died}),
	}


# ---------------- update ----------------
## Share movement and facing between rooms and the Sanctuary.
func _move_player(dt: float, mv: Vector2) -> void:
	# player
	var m := mv.length()
	if m > 0.15:
		P.fx = mv.x / m
		P.fy = mv.y / m
	var sp: float = TUNING.move_speed
	var dx := mv.x
	var dy := mv.y
	if P.dt > 0.0:
		sp = TUNING.dash_speed; dx = P.fx; dy = P.fy
	elif P.lurch > 0.0:
		sp = TUNING.lurch_speed; dx = P.lx; dy = P.ly
	elif in_hag_circle(P):
		sp *= FOE.hag_slow # walking only: a dash still carries you out
	var previous_pos := P.pos()
	P.x = clamp_x(P.x + dx * sp * dt)
	P.y = clamp_y(P.y + dy * sp * dt)
	if phase == "sanctuary":
		if not sanctuary_walkable(Vector2(P.x, previous_pos.y), P.r):
			P.x = previous_pos.x
		if not sanctuary_walkable(P.pos(), P.r):
			P.y = previous_pos.y
	elif arena != null:
		var pushed := arena.push_out(P.pos(), P.r) # props are solid
		P.x = clamp_x(pushed.x)
		P.y = clamp_y(pushed.y)
	P.observe_walk((P.pos() - previous_pos) / dt if dt > 0.0 else Vector2.ZERO, dt)


func update(rdt: float, mv: Vector2) -> void:
	if phase == "sanctuary":
		_move_player(rdt, mv)
		return
	if phase != "play":
		return
	if slow:
		luc -= TUNING.lucidity_drain * rdt
		if luc <= 0.0:
			luc = 0.0
			slow = false
	else:
		luc = minf(100.0, luc + TUNING.lucidity_regen * rdt)
	var dt := rdt * (TUNING.slow_scale if slow else 1.0)
	time += dt
	# the run clock stops once the room is cleared: walking to a door isn't fighting time
	if exits.is_empty():
		run_time += rdt
		if not stats.is_empty():
			stats.back().time += rdt
	shake = maxf(0.0, shake - rdt)
	flash = maxf(0.0, flash - rdt)

	var keep: Array = []
	var due: Array = []
	for q in queue:
		q.t -= dt
		if q.t <= 0.0:
			due.append(q)
		else:
			keep.append(q)
	queue = keep
	for q in due:
		q.f.call()
	if phase != "play":
		return
	if not spawn_q.is_empty():
		for s in spawn_q:
			s.t -= dt
		while not spawn_q.is_empty() and spawn_q[0].t <= 0.0:
			spawn_entry(spawn_q.pop_front().type)

	# the Loop rests while the doors are open (nothing left to fire at)
	if exits.is_empty() and practice_enemy in ["", "makura_gaeshi"]:
		for ev in loop.tick(dt):
			handle(ev)
			if phase != "play":
				return

	_move_player(dt, mv)
	if P.dt > 0.0:
		P.dt -= dt
		part(P.x, P.y, ArtPalette.c("sleeper_thread", 0.33), 10.0)
	P.lurch = maxf(0.0, P.lurch - dt)
	P.dcd = maxf(0.0, P.dcd - dt)
	P.inv = maxf(0.0, P.inv - dt)
	P.hidden = maxf(0.0, P.hidden - dt)
	if P.shield_t > 0.0:
		P.shield_t -= dt
		if P.shield_t <= 0.0:
			P.shield_t = 0.0
			P.shield = 0
	var lt = trail.back() if not trail.is_empty() else null
	if lt == null or Vector2(lt.x - P.x, lt.y - P.y).length() > 8.0:
		trail.append(Vector2(P.x, P.y))
	zones = _tick_list(zones, dt)
	baku.update(self, dt)
	if exits.is_empty():
		DreamHazards.update(self, dt)
		if phase != "play":
			return

	_update_enemies(dt)
	if phase != "play":
		return
	_update_projectiles(dt)
	if phase != "play":
		return

	var keep_p: Array = []
	for p in pianos:
		p.t -= dt
		if p.t <= 0.0:
			for e in within(p, p.r):
				hurt(e, p.dmg * (2.0 if immob(e) else 1.0), true)
			rings.append({"x": p.x, "y": p.y, "r": p.r, "t": 0.35, "col": ArtPalette.c("fx_stone")})
			shake = 0.2
			part(p.x, p.y, ArtPalette.c("fx_stone"), 160.0, 14)
		else:
			keep_p.append(p)
	pianos = keep_p
	rings = _tick_list(rings, dt)
	doors = _tick_list(doors, dt)
	lines = _tick_list(lines, dt)
	var keep_parts: Array = []
	for p in parts:
		p.t -= dt
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.vx *= 0.92
		p.vy *= 0.92
		if p.t > 0.0:
			keep_parts.append(p)
	parts = keep_parts
	enemies = enemies.filter(func(e): return not e.dead)
	if not exits.is_empty():
		var ex = exit_at(P.pos())
		if ex != null:
			take_exit(ex)
		return
	if enemies.is_empty() and spawn_q.is_empty() and between < 0.0:
		between = 2.2 if is_boss_room() else 1.1
	if between > 0.0:
		between -= rdt
		if between <= 0.0:
			between = -1.0
			room_cleared()


## Is this point inside an Old Hag's shadow circle?
func in_hag_circle(pt) -> bool:
	for z in zones:
		if z.type == "hag_circle" and Vector2(pt.x - z.x, pt.y - z.y).length() < z.r:
			return true
	return false


## Loop slots a Makura-gaeshi is about to flip: its target during the tell and while the pillow
## flies. The HUD previews these on the strip before anything happens.
func flip_targets() -> Array:
	var out: Array = []
	for e in enemies:
		if e.type == "makura_gaeshi" and live(e) and e.st == "tell" and e.slot >= 0 and not out.has(e.slot):
			out.append(e.slot)
	for q in eproj:
		if q.get("kind", "") == "pillow" and q.t > 0.0 and not out.has(q.slot):
			out.append(q.slot)
	return out


## Is pt inside a cone from o along unit dir? pad widens it (the target's radius).
static func in_cone(o: Vector2, dir: Vector2, length: float, half: float, pt: Vector2, pad := 0.0) -> bool:
	var v := pt - o
	var along := v.dot(dir)
	if along < -pad or along > length + pad:
		return false
	var perp := absf(v.cross(dir))
	return perp <= maxf(0.0, along) * tan(half) + pad


## Pops float in real time, even while the game is paused on a menu.
func update_pops(rdt: float) -> void:
	var keep: Array = []
	for p in pops:
		p.t -= rdt
		p.rise += (8.0 if p.big else 28.0) * rdt
		if p.t > 0.0:
			keep.append(p)
	pops = keep
	ui_events = _tick_list(ui_events, rdt)


## Count down each item's "t" and drop the expired ones.
func _tick_list(arr: Array, dt: float) -> Array:
	var keep: Array = []
	for it in arr:
		it.t -= dt
		if it.t > 0.0:
			keep.append(it)
	return keep


func _update_enemies(dt: float) -> void:
	var decoy = null
	for a in allies:
		if a.type == "decoy":
			decoy = a
			break
	for e: SimEnemy in enemies:
		if e.dead:
			continue
		# Bosses shrug off crowd control: it lasts Phobetor.CC.scale as long on them.
		var cc := Phobetor.control(self, e, dt) if e.boss else 1.0
		if e.ban > 0.0:
			e.ban -= dt * cc
			if e.ban <= 0.0:
				e.x = e.ban_to.x; e.y = e.ban_to.y
				door(e.x, e.y)
				hurt(e, 15.0)
			continue
		e.flash = maxf(0.0, e.flash - dt)
		e.wet = maxf(0.0, e.wet - dt); e.expo = maxf(0.0, e.expo - dt); e.air = maxf(0.0, e.air - dt * cc)
		e.pin = maxf(0.0, e.pin - dt * cc); e.fr = maxf(0.0, e.fr - dt * cc); e.chill = maxf(0.0, e.chill - dt * cc)
		e.stun = maxf(0.0, e.stun - dt * cc); e.slide = maxf(0.0, e.slide - dt * cc)
		var s := e.sp
		if e.boss:
			s = Phobetor.speed(e)
		else:
			if e.chill > 0.0:
				s *= 0.5
			if e.heavy:
				s *= 0.3
		if e.type == "knot":
			# The knot doesn't move or bite. It unravels with its circle.
			if not zones.any(func(z): return z.get("knot") == e):
				e.dead = true
			continue
		if immob(e):
			# Freezing, lifting, pinning or stunning an enemy cancels its attack.
			if e.boss:
				Phobetor.knocked(e)
			elif e.st != "move":
				e.st = "move"
				e.slot = -1
			continue
		var in_ice := false
		for z in zones:
			if z.type == "ice" and Vector2(e.x - z.x, e.y - z.y).length() < z.r:
				in_ice = true
				break
		var tg = decoy if decoy != null else (null if P.hidden > 0.0 else P)
		var tx: float = tg.x if tg != null else e.x + cos(e.wa) * 50.0
		var ty: float = tg.y if tg != null else e.y + sin(e.wa) * 50.0
		if tg == null:
			e.wa += rnd(-1, 1) * dt
		var d := Vector2(tx - e.x, ty - e.y).length()
		if d == 0.0:
			d = 1.0
		var ux := (tx - e.x) / d
		var uy := (ty - e.y) / d
		# A committed boss attack owns its motion and clock. Ice must not carry a leap
		# away from its landing circle or suspend it in midair.
		var can_slide := not e.boss or e.st == "move"
		if in_ice and can_slide and e.slide <= 0.0:
			e.slide = 1.2
			e.svx = ux * maxf(60.0, e.sp) * 1.6
			e.svy = uy * maxf(60.0, e.sp) * 1.6
		if e.slide > 0.0 and can_slide:
			e.x += e.svx * dt; e.y += e.svy * dt
			if e.x < 12.0 or e.x > W - 12.0: e.svx *= -1.0
			if e.y < 12.0 or e.y > FL - 12.0: e.svy *= -1.0
			for o in enemies:
				if o != e and live(o) and dist(o, e) < o.r + e.r and e.oc <= time:
					hurt(o, 8.0); hurt(e, 8.0); e.oc = time + 0.5
		elif e.type == "mare":
			_mare(e, s, ux, uy, d, tg != null, dt)
		elif e.type == "oneiroi":
			_oneiroi(e, s, ux, uy, d, tg == P, dt)
		elif e.type == "alp":
			_alp(e, s, ux, uy, d, tg != null, dt)
		elif e.type == "old_hag":
			_old_hag(e, s, ux, uy, d, tg == P, dt)
		elif e.type == "makura_gaeshi":
			_makura(e, s, ux, uy, d, tg == P, dt)
		elif e.boss:
			Phobetor.update(self, e, s, ux, uy, d, tg, dt)
		else:
			e.x += ux * s * dt; e.y += uy * s * dt
		if phase != "play":
			return
		# light cover: walkers can't pass through props (fliers and a leaping Phobetor can)
		if arena != null and e.type != "oneiroi" and e.type != "knot" and not e.leap:
			var pushed := arena.push_out(e.pos(), e.r)
			if pushed != e.pos():
				e.x = pushed.x; e.y = pushed.y
				if e.type == "mare" and e.st == "act":
					e.st = "rest"; e.wt = FOE.mare_rest # a charge stops on cover
		elif arena != null and e.type == "oneiroi" and not arena.floor_cells.is_empty():
			# A flier clears furniture, but still belongs inside the room outline.
			var feet := arena.constrain_to_floor(e.pos(), e.r)
			e.x = feet.x
			e.y = feet.y
		var dp := dist(e, P)
		var biting := not (e.type in NO_CONTACT) and not (e.type == "alp" and e.st == "rest")
		if e.boss:
			biting = Phobetor.biting(e)
		if biting and dp < e.r + P.r:
			hit_player()
			if phase != "play":
				return
			var mm := dp if dp > 0.0 else 1.0
			e.x -= (P.x - e.x) / mm * 18.0; e.y -= (P.y - e.y) / mm * 18.0
		e.x = clampf(e.x, -20.0, W + 20.0)
		e.y = clampf(e.y, -20.0, FL + 10.0)
	# separation
	var es := enemies
	for a in es.size():
		for b in range(a + 1, es.size()):
			var A: SimEnemy = es[a]
			var B: SimEnemy = es[b]
			if not live(A) or not live(B) or A.type == "knot" or B.type == "knot":
				continue
			var d := dist(A, B)
			var m := A.r + B.r
			if d > 0.0 and d < m:
				var k := (m - d) / d / 2.0
				var ddx := (B.x - A.x) * k
				var ddy := (B.y - A.y) * k
				A.x -= ddx; A.y -= ddy
				B.x += (B.x - A.x) * k; B.y += (B.y - A.y) * k


# ---------------- the Phase 2 roster ----------------
# Each takes the enemy, its speed this frame, the unit vector to its target, the distance,
# whether it has a target, and dt.

## Mare, the Shadow Rider: the reins snap taut (tell, lane marked), then a straight-line charge.
func _mare(e: SimEnemy, s: float, ux: float, uy: float, d: float, has_target: bool, dt: float) -> void:
	match e.st:
		"move":
			e.x += ux * s * dt; e.y += uy * s * dt
			if has_target and d < FOE.mare_range:
				e.st = "tell"; e.wt = FOE.mare_tell; e.lx = ux; e.ly = uy
		"tell":
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "act"; e.wt = FOE.mare_charge
		"act":
			# The lane was fixed at the tell: the charge never turns.
			e.wt -= dt
			var k: float = FOE.mare_speed * (s / e.sp) * dt
			e.x += e.lx * k; e.y += e.ly * k
			if e.wt <= 0.0:
				e.st = "rest"; e.wt = FOE.mare_rest
		_:
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "move"


## Oneiroi: hover at range; after a visible wind-up, mimic a small version of the last Cast.
func _oneiroi(e: SimEnemy, s: float, ux: float, uy: float, d: float, sees_player: bool, dt: float) -> void:
	if e.st == "tell":
		e.wt -= dt
		if e.wt <= 0.0:
			e.st = "move"
			e.cd = FOE.oneiroi_cd + rnd(0.0, 1.5)
			eproj.append({"x": e.x, "y": e.y, "vx": ux * FOE.oneiroi_shot, "vy": uy * FOE.oneiroi_shot,
				"t": 3.0, "kind": "mimic", "card": e.copy, "r": 5.0})
		return
	var hover: float = FOE.oneiroi_hover
	var toward := 1.0 if d > hover + 20.0 else (-1.0 if d < hover - 20.0 else 0.0)
	var side := 0.5 if sin(e.wa) > 0.0 else -0.5
	e.x += (ux * toward - uy * side) * s * dt
	e.y += (uy * toward + ux * side) * s * dt
	e.cd -= dt
	if e.cd <= 0.0 and sees_player and d < 260.0:
		e.st = "tell"; e.wt = FOE.oneiroi_tell; e.copy = last_cast


## Alp, the Crouching Weight: the hand rises (tell, narrow cone marked), presses, then a
## long recovery where it can't move and takes extra damage.
func _alp(e: SimEnemy, s: float, ux: float, uy: float, d: float, has_target: bool, dt: float) -> void:
	match e.st:
		"move":
			e.x += ux * s * dt; e.y += uy * s * dt
			if has_target and d < FOE.alp_range:
				e.st = "tell"; e.wt = FOE.alp_tell; e.lx = ux; e.ly = uy
		"tell":
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "act"; e.wt = 0.2
				shake = maxf(shake, 0.12)
				if alp_cone_hits(e, P.pos()):
					hit_player()
		"act":
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "rest"; e.wt = FOE.alp_rest
		_:
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "move"


func alp_cone_hits(e: SimEnemy, pt: Vector2) -> bool:
	return in_cone(e.pos(), Vector2(e.lx, e.ly), FOE.alp_cone_len, FOE.alp_cone_half, pt, P.r)


## Old Hag, the Spinner: plants the spindle (tell, circle marked where you stood), then spins a
## shadow circle that slows walking until its center knot is struck. One circle at a time.
func _old_hag(e: SimEnemy, s: float, ux: float, uy: float, d: float, sees_player: bool, dt: float) -> void:
	var has_circle := zones.any(func(z): return z.get("owner") == e)
	match e.st:
		"move":
			if d > 60.0:
				e.x += ux * s * dt; e.y += uy * s * dt
			e.cd -= dt
			if sees_player and not has_circle and e.cd <= 0.0 and d < FOE.hag_range:
				e.st = "tell"; e.wt = FOE.hag_tell; e.ax = P.x; e.ay = P.y
		"tell":
			e.wt -= dt
			if e.wt <= 0.0:
				var knot := spawn("knot", Vector2(e.ax, e.ay))
				zones.append({"type": "hag_circle", "x": e.ax, "y": e.ay, "r": FOE.hag_r,
					"t": FOE.hag_circle_t, "max": FOE.hag_circle_t, "owner": e, "knot": knot})
				e.st = "rest"; e.wt = FOE.hag_rest; e.cd = 2.0
		_:
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "move"


## Makura-gaeshi: keeps its distance; lifts and spins its pillow (tell: the target slot is
## previewed on the Loop strip), then throws it. On a hit, that slot fires inverted once.
func _makura(e: SimEnemy, s: float, ux: float, uy: float, d: float, sees_player: bool, dt: float) -> void:
	match e.st:
		"move":
			if d < 170.0:
				e.x -= ux * s * dt; e.y -= uy * s * dt
			elif d > 230.0:
				e.x += ux * s * dt; e.y += uy * s * dt
			e.cd -= dt
			if e.cd <= 0.0 and sees_player:
				var taken := flip_targets()
				var open: Array = []
				for i in loop.slots.size():
					if loop.can_flip(i) and not taken.has(i):
						open.append(i)
				if open.is_empty():
					e.cd = 1.0
				else:
					e.st = "tell"; e.wt = FOE.makura_tell; e.slot = open[rng.int_n(open.size())]
		"tell":
			e.wt -= dt
			if e.wt <= 0.0:
				eproj.append({"x": e.x, "y": e.y, "vx": ux * FOE.makura_pillow, "vy": uy * FOE.makura_pillow,
					"t": 2.0, "kind": "pillow", "slot": e.slot, "r": 7.0})
				e.slot = -1
				e.st = "rest"; e.wt = 0.5; e.cd = FOE.makura_cd
		_:
			e.wt -= dt
			if e.wt <= 0.0:
				e.st = "move"


## A pillow reached the Sleeper: mark its slot. Refused (the slot fires next, or a Shaper sits
## there now) means it simply bursts. It never deals damage and never touches movement.
func _pillow_hits(q: Dictionary) -> void:
	part(P.x, P.y - 10.0, ArtPalette.c("loop_flip"), 70.0, 8)
	if loop.flip_slot(q.slot):
		if baku.hungry:
			# small Baku eats the flip mark straight off the slot: this room's bite
			loop.clear_flip(q.slot)
			baku.eat(baku.pos())
			part(baku.x, baku.y, ArtPalette.c("baku_glow"), 60.0, 10)
			pop(baku.x, baku.y - 26, "Baku ate the flip", ArtPalette.c("baku_glow"))
			return
		pop(P.x, P.y - 30, "Slot %d flipped" % (q.slot + 1), ArtPalette.c("loop_flip"))


## A dream hazard reaches the Sleeper. Dashing (invulnerable) slips through it untouched.
## Otherwise small Baku eats it if it hasn't eaten this room, or it costs a heart.
func peril_strikes(h: Dictionary) -> void:
	if P.inv > 0.0 or P.dt > 0.0:
		return
	h.hit = true
	if baku.hungry:
		h.eaten = true
		var at := DreamHazards.bite_point(self, h)
		baku.eat(at)
		part(at.x, at.y, ArtPalette.c("baku_glow"), 90.0, 14)
		pop(at.x, at.y - 30, "Baku ate the " + DreamHazards.LABELS[h.kind], ArtPalette.c("baku_glow"))
		return
	hit_player()


func _update_projectiles(dt: float) -> void:
	# player projectiles
	for p in proj:
		p.t -= dt
		if p.get("homing", false):
			var t = p.home
			if t == null or not live(t):
				t = nearest(p, func(e): return e.expo > 0.0)
				if t == null:
					t = nearest(p)
				p.home = t
			if t != null:
				var d := Vector2(t.x - p.x, t.y - p.y).length()
				if d == 0.0:
					d = 1.0
				p.vx += ((t.x - p.x) / d * 300.0 - p.vx) * minf(1.0, 5.0 * dt)
				p.vy += ((t.y - p.y) / d * 300.0 - p.vy) * minf(1.0, 5.0 * dt)
		p.x += p.vx * dt; p.y += p.vy * dt
		for e in enemies:
			if not live(e) or p.hit.has(e):
				continue
			if Vector2(e.x - p.x, e.y - p.y).length() < e.r + p.r:
				hurt(e, p.dmg)
				if p.get("chill", 0.0) > 0.0:
					e.chill = p.chill
				p.hit[e] = true
				if not p.get("pierce", false):
					p.t = 0.0
					break
		if p.get("block", false):
			for q in eproj:
				if Vector2(q.x - p.x, q.y - p.y).length() < 10.0:
					q.t = 0.0; p.t = 0.0
	proj = proj.filter(func(p): return p.t > 0.0 and p.x > -40.0 and p.x < W + 40.0 and p.y > -40.0 and p.y < FL + 40.0)
	# orbiting guards
	for o in orbs:
		o.t -= dt
		o.a += (4.0 if o.kind == "moth" else 3.0) * dt
		o.x = P.x + cos(o.a) * o.rad; o.y = P.y + sin(o.a) * o.rad
		for e in enemies:
			if live(e) and dist(e, o) < e.r + 6.0 and e.oc <= time:
				hurt(e, o.dmg); e.oc = time + 0.4
		for q in eproj:
			if q.t > 0.0 and Vector2(q.x - o.x, q.y - o.y).length() < 11.0:
				q.t = 0.0
				o.hp -= 1
				if o.hp <= 0:
					o.t = 0.0
				part(o.x, o.y, ArtPalette.c("fx_ivory"), 60.0, 4)
	orbs = orbs.filter(func(o): return o.t > 0.0)
	# enemy projectiles
	for q in eproj:
		q.t -= dt; q.x += q.vx * dt; q.y += q.vy * dt
		if q.t > 0.0 and arena != null and arena.blocks(Vector2(q.x, q.y), q.get("r", 4.0)):
			q.t = 0.0 # light cover stops enemy shots (and pillows: no flip)
			part(q.x, q.y, ArtPalette.c("fx_stone"), 50.0, 5)
			continue
		if q.t > 0.0 and Vector2(q.x - P.x, q.y - P.y).length() < P.r + 6.0:
			if q.get("kind", "") == "pillow":
				if P.inv > 0.0 or P.dt > 0.0:
					continue # dashed through it
				q.t = 0.0
				_pillow_hits(q)
				continue
			q.t = 0.0
			hit_player()
			if phase != "play":
				return
	eproj = eproj.filter(func(q): return q.t > 0.0 and q.x > -30.0 and q.x < W + 30.0 and q.y > -30.0 and q.y < FL + 30.0)
	# hazards
	for h in haz:
		h.t -= dt
		if h.type == "tooth":
			for e in enemies:
				if live(e) and not (e.air > 0.0) and Vector2(e.x - h.x, e.y - h.y).length() < e.r + 6.0:
					hurt(e, h.dmg); h.t = 0.0
					break
		elif h.type == "foot" and h.t <= 0.0:
			ring(h.x, h.y, 40.0, h.dmg, ArtPalette.c("fx_light"))
		elif h.type == "whirl":
			for e in enemies:
				if not live(e):
					continue
				var d := Vector2(e.x - h.x, e.y - h.y).length()
				if d < h.r and d > 4.0:
					e.x += (h.x - e.x) / d * 90.0 * dt; e.y += (h.y - e.y) / d * 90.0 * dt
					e.wh += 6.0 * dt
					if e.wh >= 3.0:
						hurt(e, 3.0); e.wh = 0.0
	haz = haz.filter(func(h): return h.t > 0.0)
	# allies
	for a in allies:
		a.t -= dt
		if a.type == "shadow":
			if a.target == null or not live(a.target):
				a.target = nearest(a)
			var t = a.target
			if t != null:
				var d := dist(a, t)
				if d == 0.0:
					d = 1.0
				a.x += (t.x - a.x) / d * 210.0 * dt; a.y += (t.y - a.y) / d * 210.0 * dt
				if d < t.r + 10.0 and t.oc <= time:
					hurt(t, a.dmg); t.oc = time + 0.45
		elif a.type == "giant":
			var t = nearest(a)
			if t != null:
				var d := dist(a, t)
				if d == 0.0:
					d = 1.0
				a.x += (t.x - a.x) / d * 120.0 * dt; a.y += (t.y - a.y) / d * 120.0 * dt
			for e in enemies:
				if live(e) and dist(e, a) < e.r + 28.0 and e.oc <= time:
					hurt(e, 15.0); e.chill = 1.0; e.oc = time + 0.6
		elif a.type == "decoy":
			var t = nearest(a)
			if t != null:
				var d := dist(a, t)
				if d == 0.0:
					d = 1.0
				a.x = clamp_x(a.x - (t.x - a.x) / d * 120.0 * dt); a.y = clamp_y(a.y - (t.y - a.y) / d * 120.0 * dt)
		elif a.type == "fairy":
			a.x += (P.x + 20.0 - a.x) * minf(1.0, 4.0 * dt)
			a.y += (P.y - 34.0 - a.y) * minf(1.0, 4.0 * dt)
			a.cd -= dt
			if a.cd <= 0.0:
				var t = nearest(a, func(e): return e.expo > 0.0)
				if t == null:
					t = nearest(a)
				if t != null:
					a.cd = 0.35
					t.expo = maxf(t.expo, 1.0)
					shoot(a.x, a.y, t.x, t.y, {"kind": "shard", "dmg": 10.0, "col": ArtPalette.c("fx_light"), "sp": 420.0})
	allies = allies.filter(func(a): return a.t > 0.0)
