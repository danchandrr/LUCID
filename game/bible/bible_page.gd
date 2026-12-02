## The "visual bible" page: every placeholder side by side, for the readability gate on a phone.
## Toggles: Silhouette (everything drawn solid black on a light page) and Grayscale (a screen
## shader over the content). Reachable from the title screen; Back / Escape / B closes it.
## Works with touch (drag to scroll), mouse + keyboard and controller (D-pad moves between sections).
class_name BiblePage
extends CanvasLayer

signal closed

const BAR_H := 48.0
const PAD := 16.0
const GRAY_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(vec3(l), 1.0);
}
"""
const CAST := [
	["sleeper", "Sleeper", "1.0×"], ["baku", "Baku", "0.65×"],
	["mare", "Mare", "1.1×"], ["oneiroi", "Oneiroi", "0.4× ×3"], ["alp", "Alp", "0.8×"],
	["old_hag", "Old Hag", "1.0×"], ["makura_gaeshi", "Makura", "0.5×"],
]
## The readability gate wants true black, which isn't a palette color.
const SILHOUETTE_INK := Color.BLACK # palette-exempt
const GRAMMAR := ["rain", "frost", "moth_swarm", "lamp", "avalanche"]

var db: CardDb
var silhouette := false
var gray := false
var art := Art.new()
var root: Control
var scroll: ScrollContainer
var content: VBoxContainer
var gray_rect: ColorRect
var bg: ColorRect
var buttons: Array[Button] = []
var sections: Array = []
var _width := 0.0


class Section extends Control:
	var painter: Callable
	var measure: Callable

	var scroller: ScrollContainer

	## Up / down scroll through a long section before focus moves on (keys and pads).
	func _gui_input(ev: InputEvent) -> void:
		var down := ev.is_action_pressed("ui_down")
		var up := ev.is_action_pressed("ui_up")
		if scroller == null or not (down or up):
			return
		var top := global_position.y - scroller.global_position.y
		if down and top + size.y > scroller.size.y + 2.0:
			scroller.scroll_vertical += 140
			accept_event()
		elif up and top < -2.0:
			scroller.scroll_vertical -= 140
			accept_event()

	func _draw() -> void:
		painter.call(self)
		if has_focus():
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), ArtPalette.c("ui_line"), false, 2.0)


func _init() -> void:
	layer = 20
	visible = false


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	root.add_child(col)
	# the toolbar keeps the night background in every mode, so its toggles stay readable
	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override("panel", CardTile.sb(Palette.BG, 0))
	col.add_child(bar_panel)
	var bar := HBoxContainer.new()
	bar.custom_minimum_size = Vector2(0, BAR_H)
	bar.add_theme_constant_override("separation", 8)
	bar_panel.add_child(bar)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(PAD - 8, 0)
	bar.add_child(spacer)
	buttons.append(_button("‹ Back", false, func(_on): close()))
	buttons.append(_button("Silhouette", true, func(on): silhouette = on; _refresh()))
	buttons.append(_button("Grayscale", true, func(on): gray = on; _refresh()))
	for b in buttons:
		bar.add_child(b)
	var title := Label.new()
	title.text = "Visual bible · placeholders"
	title.add_theme_font_override("font", Palette.font(700))
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Palette.MUTE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title)
	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(PAD - 8, 0)
	bar.add_child(spacer2)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Follow focus only for keys and pads; a tap or click shouldn't jump the page.
	scroll.follow_focus = false
	col.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

	_add("Palette", "Every hex value in the visual bible and character sheets. Cyan is reserved for the Sleeper's thread and lucid feedback.", _measure_palette, _draw_palette)
	_add("Cast at gameplay scale", "1× is in-game size; 2× below. The dashed line is the Sleeper's height. Shapes to keep: pillar, wide rider, cluster, dome with a hand, triangle with a spindle, square.", _measure_cast, _draw_cast)
	_add("Phase 2 roster", "Approved looks, code-drawn, in combat now. Left: idle. Right: attack tell. Shown at 2×.", _measure_roster, _draw_roster)
	_add("Card icons", "Casts are solid, Shapers frame or point, Payoffs carry a position marker (pips and a caret). Each card: normal, then inverted.", _measure_icons, _draw_icons)
	_add("Loop grammar", "Firing pulse, the link between a primed pair, a dud's quiet collapse and return tick, and a slot flip previewed before it fires.", _measure_grammar, _draw_grammar)
	_add("Status markers", "Shape only, one ink color: they read in grayscale and as silhouettes. Shown at gameplay size and 2×.", _measure_status, _draw_status)

	# explicit focus paths: along the toolbar, and between it and the first section
	for i in buttons.size():
		var b := buttons[i]
		b.focus_neighbor_left = b.get_path_to(buttons[maxi(0, i - 1)])
		b.focus_neighbor_right = b.get_path_to(buttons[mini(buttons.size() - 1, i + 1)])
		b.focus_neighbor_bottom = b.get_path_to(sections[0])
		b.focus_neighbor_top = b.get_path_to(b)
	sections[0].focus_neighbor_top = sections[0].get_path_to(buttons[0])

	gray_rect = ColorRect.new()
	gray_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	gray_rect.offset_top = BAR_H
	gray_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = GRAY_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	gray_rect.material = m
	root.add_child(gray_rect)
	root.resized.connect(_relayout)
	_refresh()


func _button(text: String, toggle: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.custom_minimum_size = Vector2(96, 34)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", Palette.font(700))
	b.add_theme_font_size_override("font_size", 14)
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, Palette.INK)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Palette.BUTTON_INK)
	b.add_theme_stylebox_override("normal", CardTile.sb(Palette.BAR, 10, 2, Palette.LINE))
	b.add_theme_stylebox_override("hover", CardTile.sb(Palette.CARD, 10, 2, Palette.LINE))
	b.add_theme_stylebox_override("pressed", CardTile.sb(Palette.BUTTON, 10, 2, Palette.BUTTON))
	b.add_theme_stylebox_override("hover_pressed", CardTile.sb(Palette.BUTTON, 10, 2, Palette.BUTTON))
	b.add_theme_stylebox_override("focus", CardTile.sb(Color.TRANSPARENT, 12, 3, Palette.INK, -1, Color.TRANSPARENT, false))
	if toggle:
		b.toggled.connect(on_press)
	else:
		b.pressed.connect(on_press.bind(false))
	return b


func _add(title: String, sub: String, measure: Callable, painter: Callable) -> void:
	var s := Section.new()
	s.focus_mode = Control.FOCUS_ALL
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	s.set_meta("title", title)
	s.set_meta("sub", sub)
	s.measure = measure
	s.scroller = scroll
	s.painter = func(ci: Control): _header(ci); painter.call(ci)
	s.focus_entered.connect(_on_section_focus.bind(s))
	content.add_child(s)
	sections.append(s)


var _last_pointer_ms := -10000


func _input(ev: InputEvent) -> void:
	if visible and (ev is InputEventMouseButton or ev is InputEventScreenTouch):
		_last_pointer_ms = Time.get_ticks_msec()


func _pointer_recent() -> bool:
	return Time.get_ticks_msec() - _last_pointer_ms < 300


func _on_section_focus(s: Control) -> void:
	if not _pointer_recent():
		scroll.ensure_control_visible(s)


func open() -> void:
	visible = true
	_relayout()
	scroll.scroll_vertical = 0
	(sections[0] as Control).grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _unhandled_input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _process(_dt: float) -> void:
	if not visible:
		return
	if not is_equal_approx(scroll.size.x, _width):
		_relayout()
	for s in sections:
		s.queue_redraw()


func _relayout() -> void:
	if scroll == null:
		return
	_width = scroll.size.x
	var w := maxf(320.0, _width)
	for s in sections:
		s.custom_minimum_size = Vector2(0, s.measure.call(w - 2.0 * PAD) + 52.0)


func _refresh() -> void:
	bg.color = _bg()
	gray_rect.visible = gray
	for s in sections:
		s.queue_redraw()


# ---------------- colors and text ----------------
func _bg() -> Color:
	return ArtPalette.swatch("moon_ivory") if silhouette else Palette.BG


func _ink() -> Color:
	return ArtPalette.swatch("void") if silhouette else Palette.INK


func _mute() -> Color:
	return Color(ArtPalette.swatch("void"), 0.75) if silhouette else Palette.MUTE


func _mono() -> Color:
	return SILHOUETTE_INK if silhouette else Color.TRANSPARENT


func _txt(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, ax := 0.0, weight := 700) -> void:
	CardTile.text(ci, pos, s, size, col, ax, 0.0, weight)


func _wrap(ci: CanvasItem, pos: Vector2, s: String, size: int, width: float, col: Color, weight := 500) -> float:
	var f := Palette.font(weight)
	ci.draw_multiline_string(f, pos + Vector2(0, f.get_ascent(size)), s, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, col)
	return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size).y


func _wrap_h(s: String, size: int, width: float, weight := 500) -> float:
	return Palette.font(weight).get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, width, size).y


func _header(ci: Control) -> void:
	_txt(ci, Vector2(PAD, 8), ci.get_meta("title"), 17, _ink())
	_wrap(ci, Vector2(PAD, 30), ci.get_meta("sub"), 12, ci.size.x - 2.0 * PAD, _mute())


func _pose(kind: String, feet: Vector2, s: float, anim: String, t: float) -> Dictionary:
	var p := {"kind": kind, "feet": feet, "lift": 0.0, "dir": Vector2.RIGHT, "anim": anim, "t": t, "s": s, "hs": 1.0, "shadow": true}
	if kind == "oneiroi":
		p.card = "rain"
		p.k = fmod(t, 1.5) / 1.5
	if silhouette:
		p.mono = _mono()
	return p


## Draw one cast member. The Oneiroi come as a swarm of three.
func _draw_member(ci: CanvasItem, kind: String, feet: Vector2, s: float, anim: String, t: float) -> void:
	if kind != "oneiroi":
		art.draw(ci, _pose(kind, feet, s, anim, t))
		return
	for k in 3:
		var off: Vector2 = [Vector2(0, 0), Vector2(-9, -5), Vector2(8, -9)][k]
		var p := _pose(kind, feet + Vector2(off.x * s, 0), s, anim if k == 0 else "idle", t)
		p.lift = -off.y * s
		p.seed = k
		art.draw(ci, p)


func _shadow(ci: CanvasItem, feet: Vector2, r: float) -> void:
	if silhouette:
		return
	var pts := PackedVector2Array()
	for k in 16:
		pts.append(feet + Vector2(cos(TAU * k / 16.0) * r, sin(TAU * k / 16.0) * r * 0.45))
	ci.draw_colored_polygon(pts, ArtPalette.c("shadow", 0.5))


func _floor(ci: CanvasItem, r: Rect2) -> void:
	if not silhouette:
		ci.draw_rect(r, ArtPalette.c("floor"))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ---------------- sections (y starts at 52 under the header) ----------------
const TOP := 52.0
const SWATCH_GROUPS := ["Visual bible", "Sleeper", "Baku", "Hypnos", "Morpheus", "Phobetor", "Phantasos"]


func _swatch_order() -> Array:
	var p := ArtPalette.get_default()
	var out := []
	for g in SWATCH_GROUPS:
		for k in p.swatches:
			if str(p.sources[k]).begins_with(g + " ·"):
				out.append(k)
	return out


func _measure_palette(w: float) -> float:
	var cols := maxi(1, floori(w / 132.0))
	return ceilf(_swatch_order().size() / float(cols)) * 42.0


func _draw_palette(ci: Control) -> void:
	var p := ArtPalette.get_default()
	var w := ci.size.x - 2.0 * PAD
	var cols := maxi(1, floori(w / 132.0))
	var order := _swatch_order()
	for i in order.size():
		var k: String = order[i]
		var at := Vector2(PAD + (i % cols) * (w / cols), TOP + floori(i / float(cols)) * 42.0)
		var col: Color = p.swatches[k]
		ci.draw_rect(Rect2(at, Vector2(30, 30)), _mono() if silhouette else col)
		ci.draw_rect(Rect2(at, Vector2(30, 30)), _mute(), false, 1.0)
		var src := str(p.sources[k]).split(" · ")
		_txt(ci, at + Vector2(36, 0), src[1] if src.size() > 1 else k, 11, _ink())
		_txt(ci, at + Vector2(36, 15), "#" + col.to_html(false).to_upper() + "  " + src[0], 10, _mute(), 0.0, 500)


func _measure_cast(_w: float) -> float:
	return 70.0 + 120.0 + 10.0


func _draw_cast(ci: Control) -> void:
	var w := ci.size.x - 2.0 * PAD
	var t := _now()
	for row in 2:
		var s := 1.0 + row
		var base := TOP + (56.0 if row == 0 else 70.0 + 108.0)
		var step := minf(70.0 * s, w / CAST.size())
		_floor(ci, Rect2(PAD, base - 6.0 * s, w, 14.0 * s))
		# the Sleeper's height, across the row
		var hy := base - Art.SLEEPER_H * s
		var x := PAD
		while x < PAD + w:
			ci.draw_line(Vector2(x, hy), Vector2(minf(x + 6, PAD + w), hy), _mute(), 1.0)
			x += 12.0
		for i in CAST.size():
			var c: Array = CAST[i]
			var feet := Vector2(PAD + step * (i + 0.5) - (6.0 * s if c[0] == "baku" else 0.0), base)
			_shadow(ci, feet, 12.0 * s if c[0] != "baku" else 16.0 * s)
			var anims: Array = Art.ANIMS[c[0]]
			_draw_member(ci, c[0], feet, s, ("run" if anims.has("run") else "walk" if anims.has("walk") else "idle") if fmod(t, 4.0) > 2.0 else "idle", t)
			if row == 0:
				_txt(ci, Vector2(feet.x, base + 10), c[1], 11, _ink(), 0.5)
				_txt(ci, Vector2(feet.x, base + 24), c[2], 10, _mute(), 0.5, 500)


func _measure_roster(w: float) -> float:
	var h := 0.0
	for p in Roster.LIST:
		h += maxf(118.0, _roster_text_h(p, w - 220.0)) + 12.0
	return h


func _roster_lines(p: Dictionary) -> Array:
	return [["Silhouette", p.silhouette], ["Attack tell", p.tell], ["Behavior", p.behavior]]


func _roster_text_h(p: Dictionary, tw: float) -> float:
	var h := 22.0
	for l in _roster_lines(p):
		h += _wrap_h("%s: %s" % l, 12, tw) + 4.0
	return h


func _draw_roster(ci: Control) -> void:
	var w := ci.size.x - 2.0 * PAD
	var t := _now()
	var y := TOP
	for p in Roster.LIST:
		var tw := w - 220.0
		var h := maxf(118.0, _roster_text_h(p, tw))
		_floor(ci, Rect2(PAD, y + 82, 200, 16))
		for k in 2:
			var feet := Vector2(PAD + 50 + k * 100, y + 92)
			_shadow(ci, feet, 22.0 if p.kind == "old_hag" else 14.0)
			_draw_member(ci, p.kind, feet, 2.0, "tell" if k == 1 else "idle", t)
		_txt(ci, Vector2(PAD + 50, y + 104), "idle", 10, _mute(), 0.5, 500)
		_txt(ci, Vector2(PAD + 150, y + 104), "tell", 10, _mute(), 0.5, 500)
		var tx := PAD + 220.0
		_txt(ci, Vector2(tx, y), "%s  ·  %s  (replaced the %s)" % [p.name, p.scale, p.replaces], 14, _ink())
		var ty := y + 22.0
		for l in _roster_lines(p):
			ty += _wrap(ci, Vector2(tx, ty), "%s: %s" % l, 12, tw, _ink() if l[0] == "Attack tell" else _mute()) + 4.0
		y += h + 12.0


func _measure_icons(w: float) -> float:
	if db == null:
		return 0.0
	var cols := maxi(1, floori(w / 214.0))
	return ceilf(db.card_ids.size() / float(cols)) * 84.0


func _draw_icons(ci: Control) -> void:
	var w := ci.size.x - 2.0 * PAD
	var cols := maxi(1, floori(w / 214.0))
	for i in db.card_ids.size():
		var id: String = db.card_ids[i]
		var c := db.card(id)
		var at := Vector2(PAD + (i % cols) * (w / cols), TOP + floori(i / float(cols)) * 84.0)
		var can_invert := not (id in CardIcons.NOT_INVERTIBLE)
		if silhouette:
			CardIcons.draw(ci, id, false, at + Vector2(24, 26), 36.0, _mono(), 2.0)
			if can_invert:
				CardIcons.draw(ci, id, true, at + Vector2(80, 26), 36.0, _mono(), 2.0)
			_txt(ci, at + Vector2(110, 14), c.name, 12, _ink())
		else:
			CardTile.draw(ci, Rect2(at, Vector2(96, 52)), c, {})
			if can_invert:
				CardTile.draw(ci, Rect2(at + Vector2(102, 0), Vector2(96, 52)), c, {"inverted": true})
			else:
				CardTile.empty(ci, Rect2(at + Vector2(102, 0), Vector2(96, 52)))
				_txt(ci, at + Vector2(150, 18), "can't invert", 10, _mute(), 0.5, 500)
		var fam: String = CardIcons.FAMILY_NAMES.get(CardIcons.FAMILY.get(id, ""), "")
		_txt(ci, at + Vector2(0, 58), "%s%s" % [c.kind.capitalize(), (" · " + fam) if fam != "" else ""], 10, _mute(), 0.0, 500)


func _measure_grammar(_w: float) -> float:
	return 110.0


func _draw_grammar(ci: Control) -> void:
	var w := ci.size.x - 2.0 * PAD
	var t := _now()
	var n := GRAMMAR.size()
	var tw := minf(120.0, (w - 6.0 * (n - 1)) / n)
	var rects: Array[Rect2] = []
	for i in n:
		rects.append(Rect2(PAD + i * (tw + 6.0), TOP + 16.0, tw, 56.0))
	var active := floori(fmod(t * 1.25, n))
	var phase := fmod(t * 1.25, 1.0)
	var flip_marked := fmod(t, 3.0) > 1.5
	var labels := ["primed (gold)", "its partner (linked)", "dud: collapse + tick", "flip: marked, fires inverted" if flip_marked else "flip: targeted (pillow in flight)", "firing pulse moves along"]
	for i in n:
		var st := {"on": i == active, "pulse": (1.0 - phase) if i == active else 0.0}
		if i == 0:
			st.prime = true
		if i == 2:
			st.dud = clampf(fmod(t, 2.2) / 0.9, 0.0, 1.0) if fmod(t, 2.2) < 0.9 else 0.0
		if i == 3:
			if flip_marked:
				st.flip = true
			else:
				st.flip_pending = 0.5 + 0.5 * sin(t * 9.0)
		if silhouette:
			ci.draw_rect(rects[i], _mono(), false, 2.0)
			CardIcons.draw(ci, GRAMMAR[i], i == 3 and flip_marked, rects[i].get_center(), 26.0, _mono(), 2.0)
			if i == 3:
				Glyphs.draw(ci, "slot_flipped", rects[i].position + Vector2(10, 12), 11.0, _mono(), _bg())
		else:
			CardTile.draw(ci, rects[i], db.card(GRAMMAR[i]), st)
		_txt(ci, Vector2(rects[i].get_center().x, rects[i].end.y + 8.0), labels[i], 10, _mute(), 0.5, 500)
	if not silhouette:
		CardTile.prime_link(ci, rects[0], rects[1], t)


func _measure_status(w: float) -> float:
	var cols := maxi(1, floori(w / 260.0))
	return ceilf(Glyphs.STATUS.size() / float(cols)) * 50.0 + 90.0


func _draw_status(ci: Control) -> void:
	var w := ci.size.x - 2.0 * PAD
	var cols := maxi(1, floori(w / 260.0))
	var ink := _mono() if silhouette else ArtPalette.c("fx_text")
	var back := _bg() if silhouette else ArtPalette.c("shadow")
	var keys := Glyphs.STATUS.keys()
	for i in keys.size():
		var at := Vector2(PAD + (i % cols) * (w / cols), TOP + floori(i / float(cols)) * 50.0)
		Glyphs.draw(ci, keys[i], at + Vector2(8, 14), 11.0, ink, back)
		Glyphs.draw(ci, keys[i], at + Vector2(36, 14), 22.0, ink, back)
		_txt(ci, at + Vector2(56, 2), str(keys[i]).replace("_", " ").capitalize(), 12, _ink())
		_wrap(ci, at + Vector2(56, 18), Glyphs.STATUS[keys[i]], 10, w / cols - 64.0, _mute())
	# in context: an enemy at gameplay scale carrying three statuses
	var y := TOP + ceilf(keys.size() / float(cols)) * 50.0 + 10.0
	var t := _now()
	_floor(ci, Rect2(PAD, y + 56, 220, 12))
	var feet := Vector2(PAD + 60, y + 62)
	_shadow(ci, feet, 13.0)
	var pose := _pose("mare", feet, 1.0, "run", t)
	art.draw(ci, pose)
	var head := feet - Vector2(0, Art.top("mare", pose))
	var st := ["soaked", "lit", "chilled"]
	for i in st.size():
		Glyphs.draw(ci, st[i], head + Vector2((i - 1) * 14.0, -9.5), 11.0, ink, back)
	_txt(ci, Vector2(PAD + 120, y + 36), "In play: soaked + lit + chilled", 11, _mute(), 0.0, 500)
