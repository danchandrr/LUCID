## Shortcuts to the art palette roles the UI uses most, plus the shared font.
## Colors come from design/art/palette.tres via ArtPalette; never write hex values here.
class_name Palette
extends RefCounted

static var BG: Color = ArtPalette.c("ui_backdrop")
static var BAR: Color = ArtPalette.c("ui_panel")
static var LINE: Color = ArtPalette.c("ui_line")
static var INK: Color = ArtPalette.c("ui_ink")
static var MUTE: Color = ArtPalette.c("ui_mute")
static var CAST: Color = ArtPalette.c("kind_cast")
static var SHAPER: Color = ArtPalette.c("kind_shaper")
static var PAYOFF: Color = ArtPalette.c("kind_payoff")
## Lucid cyan: Lucidity, lucid feedback and the Sleeper's thread only.
static var LUC: Color = ArtPalette.c("lucid")
static var CARD: Color = ArtPalette.c("ui_card")
static var SHUSH: Color = ArtPalette.c("fx_shush")
static var BUTTON: Color = ArtPalette.c("ui_button")
static var BUTTON_INK: Color = ArtPalette.c("ui_button_ink")
static var KIND := {"cast": CAST, "shaper": SHAPER, "payoff": PAYOFF}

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
