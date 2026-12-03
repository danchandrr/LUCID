## Full-screen panels: title, wave cleared (pick a card), game over, and "turn sideways".
## Built from focusable Controls so every screen works with touch, mouse, keyboard only
## and controller only. Emits `action` with "start" or "pick:<card id>".
class_name Overlay
extends CanvasLayer

signal action(a: String)

var key := ""
var device := "touch"
var root: Control
var panel: VBoxContainer
var _blocks: Array = []
var _size := Vector2(844, 390)


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	add_child(root)
	var dim := ColorRect.new()
	dim.color = ArtPalette.c("ui_dim", 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)


func is_open() -> bool:
	return key != ""


func hide_overlay() -> void:
	key = ""
	root.visible = false
	_clear()


func show_overlay(k: String, blocks: Array, screen: Vector2) -> void:
	var refocus := _focused_index() if k == key else 0
	key = k
	_blocks = blocks
	_size = screen
	root.visible = true
	_clear()
	_build(maxi(0, refocus))


func set_device(d: String) -> void:
	device = d


func _clear() -> void:
	if panel != null:
		panel.queue_free()
		panel = null


func _focusables() -> Array:
	var out: Array = []
	if panel == null:
		return out
	var stack: Array = [panel]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		if n is Control and n.focus_mode == Control.FOCUS_ALL and n != panel:
			out.append(n)
		stack = n.get_children() + stack
	return out


func _focused_index() -> int:
	var f := _focusables()
	for i in f.size():
		if f[i].has_focus():
			return i
	return 0


func _label(text: String, size: int, col: Color, weight: int, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", Palette.font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", 2)
	return l


func _button(text: String, act: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_font_override("font", Palette.font(700))
	b.add_theme_font_size_override("font_size", 17)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Palette.BUTTON_INK)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Palette.BUTTON
	normal.set_corner_radius_all(12)
	normal.anti_aliasing = true
	var hover := normal.duplicate()
	hover.bg_color = Palette.BUTTON.lightened(0.12)
	var pressed := normal.duplicate()
	pressed.bg_color = Palette.BUTTON.darkened(0.12)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(14)
	focus.set_border_width_all(3 if device != "touch" else 0)
	focus.border_color = Palette.INK
	focus.expand_margin_left = 4
	focus.expand_margin_right = 4
	focus.expand_margin_top = 4
	focus.expand_margin_bottom = 4
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(func(): action.emit(act))
	return b


func _build(focus_index: int) -> void:
	var W := _size.x
	var H := _size.y
	var pw := minf(620.0, W - 28.0)
	panel = VBoxContainer.new()
	panel.add_theme_constant_override("separation", 10)
	panel.custom_minimum_size = Vector2(pw, 0)
	panel.size = Vector2(pw, 0)
	panel.modulate.a = 0.0
	root.add_child(panel)
	var buttons: Container = panel
	if key.begins_with("title:"):
		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 28)
		panel.add_child(columns)
		var cover := VBoxContainer.new()
		cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cover.alignment = BoxContainer.ALIGNMENT_CENTER
		columns.add_child(cover)
		cover.add_child(_label("L U C I D", 42, Palette.INK, 700))
		var scene := TitleArt.new()
		scene.custom_minimum_size.y = 108
		cover.add_child(scene)
		cover.add_child(_label("The Pursuit", 20, Palette.INK, 700))
		cover.add_child(_label("Five rooms to Phobetor", 15, Palette.MUTE, 500))
		buttons = VBoxContainer.new()
		buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_theme_constant_override("separation", 7)
		columns.add_child(buttons)
	for b in _blocks:
		match b.kind:
			"h1":
				panel.add_child(_label(b.text, int(clampf(W * 0.1, 34, 48)), Palette.INK, 700))
			"h2":
				panel.add_child(_label(b.text, 24, Palette.INK, 700))
			"p":
				panel.add_child(_label(b.text, b.get("size", 15), Palette.MUTE, 500))
			"list":
				var box := VBoxContainer.new()
				box.add_theme_constant_override("separation", 6)
				for item in b.items:
					var row := HBoxContainer.new()
					var dot := _label("•", 15, Palette.INK, 700, HORIZONTAL_ALIGNMENT_LEFT)
					dot.custom_minimum_size = Vector2(16, 0)
					dot.autowrap_mode = TextServer.AUTOWRAP_OFF
					dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
					row.add_child(dot)
					var t := _label(item, 15, Palette.INK, 500, HORIZONTAL_ALIGNMENT_LEFT)
					t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					row.add_child(t)
					box.add_child(row)
				panel.add_child(box)
			"button":
				if key in ["workshop", "wardrobe"] and buttons == panel:
					var grid := GridContainer.new()
					grid.columns = 2
					grid.add_theme_constant_override("h_separation", 10)
					grid.add_theme_constant_override("v_separation", 8)
					panel.add_child(grid)
					buttons = grid
				var btn := _button(b.text, b.action)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if key.begins_with("title:") and b.action != "start":
					btn.custom_minimum_size.y = 40
					var secondary: StyleBoxFlat = btn.get_theme_stylebox("normal").duplicate()
					secondary.bg_color = Palette.CARD
					btn.add_theme_stylebox_override("normal", secondary)
					btn.add_theme_color_override("font_color", Palette.INK)
					btn.add_theme_color_override("font_focus_color", Palette.INK)
				buttons.add_child(btn)
			"picks":
				var n: int = b.picks.size()
				var gap := 8.0
				var cols := n if pw >= 170.0 * n + gap * (n - 1) else 1
				var cw := (pw - gap * (cols - 1)) / cols
				var grid := GridContainer.new()
				grid.columns = cols
				grid.add_theme_constant_override("h_separation", int(gap))
				grid.add_theme_constant_override("v_separation", int(gap))
				for p in b.picks:
					var c := PickCard.new()
					c.show_focus = device != "touch"
					c.setup(p.title, p.body, p.color, cw)
					c.size_flags_vertical = Control.SIZE_EXPAND_FILL
					var act: String = p.action
					c.pressed.connect(func(): action.emit(act))
					grid.add_child(c)
				panel.add_child(grid)
	_fit_later(focus_index)


class TitleArt extends Control:
	var art := Art.new()

	func _draw() -> void:
		var feet := Vector2(size.x * 0.5, size.y - 5)
		draw_line(feet - Vector2(90, 0), feet + Vector2(90, 0), Palette.LINE, 2)
		art.draw(self, {"kind": "sleeper", "feet": feet - Vector2(52, 0), "dir": Vector2.RIGHT, "anim": "idle", "t": 0.0, "s": 1.2, "hs": 1.0})
		art.draw(self, {"kind": "phobetor", "feet": feet + Vector2(45, 0), "dir": Vector2.LEFT, "anim": "idle", "t": 0.0, "s": 1.2, "hs": 1.0})


## Labels only know their wrapped height after a layout pass, so fit the panel next frame.
func _fit_later(focus_index: int) -> void:
	var p := panel
	await get_tree().process_frame
	if p != panel or p == null:
		return
	var pw := p.size.x
	var ph := p.get_combined_minimum_size().y
	p.size.y = ph
	var sc := minf(1.0, (_size.y - 28.0) / ph)
	p.scale = Vector2(sc, sc)
	p.position = Vector2((_size.x - pw * sc) / 2.0, maxf(14.0, (_size.y - ph * sc) / 2.0))
	p.modulate.a = 1.0
	var f := _focusables()
	if not f.is_empty():
		f[clampi(focus_index, 0, f.size() - 1)].grab_focus()
