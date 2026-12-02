## Colors and fonts shared by the scenes (same palette as the reference build).
class_name Palette
extends RefCounted

const BG := Color("#14102a")
const BAR := Color("#1d1838")
const LINE := Color("#352d63")
const INK := Color("#efe9ff")
const MUTE := Color("#a99fd6")
const CAST := Color("#8fb0ff")
const SHAPER := Color("#ffd166")
const PAYOFF := Color("#ff86b0")
const LUC := Color("#b59cff")
const CARD := Color("#2b2452")
const SHUSH := Color("#c9a3ff")
const KIND := {"cast": CAST, "shaper": SHAPER, "payoff": PAYOFF}

const FONT_PATH := "res://assets/fonts/Quicksand.ttf"
static var _fonts := {}


## Quicksand is a variable font (weights 300-700). 700 = bold, 500 = body text.
static func font(weight := 700) -> Font:
	if not _fonts.has(weight):
		var v := FontVariation.new()
		v.base_font = load(FONT_PATH)
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = v
	return _fonts[weight]
