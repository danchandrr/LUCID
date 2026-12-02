## The art palette: every hex value from design/art/visual-bible-v1.md and
## design/art/character-sheets-v1.md (swatches), and the roles the game uses them for.
## The data lives in design/art/palette.tres. Game and sim code ask for roles, never hex values.
## Lucid cyan is reserved for the Sleeper and lucid feedback; test_palette.gd enforces it.
class_name ArtPalette
extends Resource

const PATH := "res://design/art/palette.tres"
## Roles allowed to use the reserved lucid cyan.
const CYAN_ROLES := ["lucid", "lucid_text", "sleeper_thread"]

## swatch name -> Color. Prefix = source: none for the bible, else the character sheet.
@export var swatches: Dictionary = {}
## swatch name -> where it comes from, e.g. "Visual bible · Night".
@export var sources: Dictionary = {}
## role -> swatch name.
@export var roles: Dictionary = {}

static var _default: ArtPalette


static func get_default() -> ArtPalette:
	if _default == null:
		_default = load(PATH)
	return _default


## The color for a role, with an optional alpha.
static func c(role: String, alpha := 1.0) -> Color:
	var p := get_default()
	assert(p.roles.has(role), "No palette role '%s'" % role)
	var col: Color = p.swatches[p.roles[role]]
	col.a = alpha
	return col


static func swatch(name: String) -> Color:
	return get_default().swatches[name]
