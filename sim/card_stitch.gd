class_name CardStitch
extends RefCounted

const COST := 8
## One permanent rank. Values apply to the normal effect except Wrongway's inverted radius.
const BENEFITS := {
	"moth_swarm": [0.15, "+15% moth hit damage"],
	"rain": [0.6, "+0.6 s Wet"],
	"frost": [0.4, "+0.4 s chill"],
	"lamp": [0.5, "+0.5 s exposure"],
	"falling_piano": [0.15, "+15% impact damage"],
	"mirror_step": [20, "+20 reflection reach"],
	"avalanche": [0.15, "+15% boulder damage"],
	"first_light": [0.5, "+0.5 s first-slot exposure"],
	"updraft": [12, "+12 launch radius"],
	"freefall": [12, "+12 successful slam radius"],
	"milktooth": [0.15, "+15% tooth hazard damage"],
	"spit": [0.15, "+15% shard damage"],
	"wrongway": [15, "+15 inverted doorway radius"],
	"hallways": [0.15, "+15% damage per hop"],
	"heavyfoot": [18, "+18 slow radius"],
	"pursuit": [0.5, "+0.5 s shadow lifetime"],
	"footfall": [6, "+6 footprint radius"],
	"catchup": [0.15, "+15% cooldown recovery"],
}
