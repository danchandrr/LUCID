## A focusable reward card for the "Wave cleared" screen. Works with touch, mouse,
## keyboard (arrows + Enter/Space) and controller (D-pad/stick + A).
class_name PickCard
extends PanelContainer

signal pressed

var color := Palette.CAST
var show_focus := true
var _hover := false


func setup(title: String, body: String, col: Color, width: float) -> void:
	color = col
	custom_minimum_size = Vector2(width, 56)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var t := Label.new()
	t.text = title
	t.add_theme_font_override("font", Palette.font(700))
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Palette.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(t)
	var b := Label.new()
	b.text = body
	b.add_theme_font_override("font", Palette.font(500))
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Palette.MUTE)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(b)
	focus_entered.connect(_restyle)
	focus_exited.connect(_restyle)
	mouse_entered.connect(func(): _hover = true; _restyle())
	mouse_exited.connect(func(): _hover = false; _restyle())
	_restyle()


func _restyle() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Palette.CARD.lightened(0.06) if _hover else Palette.CARD
	s.set_corner_radius_all(12)
	var lit := has_focus() and show_focus
	s.set_border_width_all(4 if lit else 2)
	s.border_color = Palette.INK if lit else color
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.anti_aliasing = true
	add_theme_stylebox_override("panel", s)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		if Rect2(Vector2.ZERO, size).has_point(ev.position):
			accept_event()
			pressed.emit()
	elif ev.is_action_pressed("ui_accept") and not ev.is_echo():
		accept_event()
		pressed.emit()
