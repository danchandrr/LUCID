extends GutTest
## The art palette follows the visual bible and character sheets, and the code only uses roles.

const DOCS := ["res://design/art/visual-bible-v1.md", "res://design/art/character-sheets-v1.md"]


func _hexes_in(path: String) -> Array:
	var text := FileAccess.get_file_as_string(path)
	assert_ne(text, "", "can read " + path)
	var re := RegEx.new()
	re.compile("#[0-9A-Fa-f]{6}\\b")
	var out := []
	for m in re.search_all(text):
		out.append(m.get_string().to_upper())
	return out


func test_every_documented_hex_is_a_swatch() -> void:
	var p := ArtPalette.get_default()
	var have := {}
	for k in p.swatches:
		have["#" + (p.swatches[k] as Color).to_html(false).to_upper()] = true
	var total := 0
	for path in DOCS:
		for h in _hexes_in(path):
			total += 1
			assert_true(have.has(h), "%s from %s is in the palette" % [h, path.get_file()])
	assert_gt(total, 20, "found the documented hex values")


func test_every_swatch_has_a_source() -> void:
	var p := ArtPalette.get_default()
	for k in p.swatches:
		assert_true(p.sources.has(k), "swatch %s says where it comes from" % k)


func test_roles_point_at_swatches() -> void:
	var p := ArtPalette.get_default()
	assert_gt(p.roles.size(), 20)
	for r in p.roles:
		assert_true(p.swatches.has(p.roles[r]), "role %s -> %s exists" % [r, p.roles[r]])


func test_cyan_is_reserved_for_the_sleeper_and_lucid_feedback() -> void:
	var p := ArtPalette.get_default()
	var cyan := Color("#91DCE5")
	for r in p.roles:
		var col: Color = p.swatches[p.roles[r]]
		if col.is_equal_approx(cyan):
			assert_has(ArtPalette.CYAN_ROLES, r, "role %s may use lucid cyan" % r)
	for r in ArtPalette.CYAN_ROLES:
		assert_true((p.swatches[p.roles[r]] as Color).is_equal_approx(cyan), "%s is cyan" % r)


func test_role_lookup_and_alpha() -> void:
	var c := ArtPalette.c("lucid", 0.5)
	assert_almost_eq(c.a, 0.5, 0.001)
	assert_true(Color(c, 1.0).is_equal_approx(ArtPalette.swatch("lucid_cyan")))


func _gd_files(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		_gd_files(dir.path_join(sub), out)


func test_no_color_literals_outside_the_palette() -> void:
	var re := RegEx.new()
	re.compile("Color\\(\\s*\"#|Color\\.(WHITE|BLACK)|Color\\(\\s*[0-9.]+\\s*,")
	var files := []
	_gd_files("res://game", files)
	_gd_files("res://sim", files)
	assert_gt(files.size(), 10)
	for path in files:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var line: String = lines[i]
			if line.contains("palette-exempt"):
				continue
			assert_null(re.search(line), "%s:%d uses a palette role, not a literal: %s" % [path.get_file(), i + 1, line.strip_edges()])
