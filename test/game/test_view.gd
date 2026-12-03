extends GutTest
## The camera test: the same flat arena seen top-down or in three-quarter views.

const W := 844.0
const FL := 312.0


func test_top_down_is_the_old_view() -> void:
	var v := ViewProjection.new("top")
	v.update_camera(W, FL, Vector2(400, 150), 0.016, true)
	assert_eq(v.ground(Vector2(123, 45)), Vector2(123, 45))
	assert_eq(v.screen_dir_to_ground(Vector2(0.6, -0.8)), Vector2(0.6, -0.8))
	assert_eq(v.point(Vector2(10, 10), 20.0), Vector2(10, -10))


func test_iso_uses_the_bibles_angles() -> void:
	var v := ViewProjection.new("iso")
	assert_almost_eq(v.gy, sin(deg_to_rad(40.0)), 0.0001)
	assert_almost_eq(v.hs, cos(deg_to_rad(40.0)), 0.0001)
	assert_almost_eq(rad_to_deg(v.yaw), 45.0, 0.0001)
	# ground +x goes down-right on screen, +y down-left
	var x := v.dir_to_screen(Vector2.RIGHT)
	var y := v.dir_to_screen(Vector2.DOWN)
	assert_gt(x.x, 0.0)
	assert_gt(x.y, 0.0)
	assert_lt(y.x, 0.0)
	assert_gt(y.y, 0.0)


func test_ground_round_trip() -> void:
	for m in ViewProjection.MODES:
		var v := ViewProjection.new(m)
		v.update_camera(W, FL, Vector2(700, 40), 0.016, true)
		for p in [Vector2(14, 14), Vector2(422, 156), Vector2(830, 298)]:
			assert_almost_eq(v.to_ground(v.ground(p)).distance_to(p), 0.0, 0.001, "%s round trip" % m)


func test_input_moves_the_way_the_stick_points_at_the_same_speed() -> void:
	for m in ViewProjection.MODES:
		var v := ViewProjection.new(m)
		for s in [Vector2.UP, Vector2.RIGHT, Vector2(0.5, 0.5), Vector2(-0.3, 0.9)]:
			var g := v.screen_dir_to_ground(s)
			assert_almost_eq(g.length(), s.length(), 0.0001, "%s keeps the stick's magnitude" % m)
			var on_screen := v.dir_to_screen(g).normalized()
			assert_almost_eq(on_screen.angle_to(s.normalized()), 0.0, 0.0001, "%s moves where the stick points" % m)
	assert_eq(ViewProjection.new("iso").screen_dir_to_ground(Vector2.ZERO), Vector2.ZERO)


func test_contact_shadow_is_the_collision_circle() -> void:
	# A ground circle of radius r projects to an ellipse r wide and r*gy tall (any yaw).
	for m in ViewProjection.MODES:
		var v := ViewProjection.new(m)
		var r := 12.0
		var max_x := 0.0
		var max_y := 0.0
		for k in 360:
			var q := v.dir_to_screen(Vector2.from_angle(deg_to_rad(k)) * r)
			max_x = maxf(max_x, q.x)
			max_y = maxf(max_y, q.y)
		assert_almost_eq(max_x, r, 0.05, "%s shadow width" % m)
		assert_almost_eq(max_y, r * v.gy, 0.05, "%s shadow depth" % m)


func test_camera_centers_what_fits_and_follows_what_doesnt() -> void:
	var tq := ViewProjection.new("three_quarter")
	tq.update_camera(W, FL, Vector2(10, 10), 0.016, true)
	var b := tq.arena_bounds(W, FL)
	var view := tq.view_rect(W, FL)
	# fits: centered no matter where the Sleeper is
	assert_almost_eq(tq.ground(Vector2.ZERO).y, view.position.y + (view.size.y - b.size.y) / 2.0, 0.01)
	var iso := ViewProjection.new("iso")
	var vis := iso.visible_fraction(W, FL)
	assert_eq(vis.x, 1.0, "iso fits the phone's width")
	assert_lt(vis.y, 1.0, "iso needs to scroll vertically")
	# follows: the Sleeper stays on screen at both ends of the arena
	for p in [Vector2(14, 14), Vector2(830, 298), Vector2(14, 298), Vector2(830, 14)]:
		iso.update_camera(W, FL, p, 0.016, true)
		assert_true(iso.view_rect(W, FL).grow(1.0).has_point(iso.ground(p)), "Sleeper at %s on screen" % p)
	# and never shows past the arena edge
	iso.update_camera(W, FL, Vector2(14, 14), 0.016, true)
	var top := iso.ground(Vector2.ZERO).y
	assert_almost_eq(top, iso.view_rect(W, FL).position.y, 0.01, "far corner sits at the top of the view")


func test_modes_cycle() -> void:
	var v := ViewProjection.new("top")
	var seen := []
	for i in ViewProjection.MODES.size():
		seen.append(v.mode)
		v.set_mode(v.next_mode())
	assert_eq(v.mode, "top")
	assert_eq(seen, ViewProjection.MODES)


func test_depth_sort_is_by_feet() -> void:
	# Nearer to the camera = lower on screen = drawn later.
	var v := ViewProjection.new("iso")
	var far := v.ground(Vector2(100, 20)).y
	var near := v.ground(Vector2(100, 200)).y
	assert_lt(far, near)
	# a tall thing behind a short thing still sorts behind it
	assert_lt(v.ground(Vector2(300, 100)).y, v.ground(Vector2(310, 110)).y)


func test_generated_corridor_ends_stay_visible_at_landscape_phone_size() -> void:
	var db := RealmDb.get_default()
	var a := db.build_template(db.realms.pursuit.templates[0], SeededRng.new(41))
	for mode in ViewProjection.MODES:
		var v := ViewProjection.new(mode)
		v.screen_size = Vector2(667, 375 - World.TUNING.floor_bar)
		var viewport := v.view_rect(a.size.x, a.size.y)
		for cell: Vector2i in a.floor_cells:
			var focus := (Vector2(cell) + Vector2.ONE * 0.5) * a.tile
			v.update_camera(a.size.x, a.size.y, focus, 1.0, true)
			assert_true(viewport.has_point(v.ground(focus)), mode)
			var bounds := v.arena_bounds(a.size.x, a.size.y)
			bounds.position += v.cam
			for axis in 2:
				if bounds.size[axis] > viewport.size[axis]:
					assert_lte(bounds.position[axis], viewport.position[axis] + 0.001)
					assert_gte(bounds.end[axis], viewport.end[axis] - 0.001)
