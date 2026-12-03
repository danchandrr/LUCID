## Code-drawn pendopo and lotus court. The same ground anchors drive the walk-up interactions.
class_name SanctuaryArt
extends RefCounted


static func draw(canvas: WorldView, t: float) -> void:
	var v := canvas.view
	var w := canvas.world
	var amber := ArtPalette.c("baku_glow")
	var lavender := ArtPalette.c("baku_mane")
	canvas.draw_set_transform_matrix(v.ground_xform())
	var floor_rect := Rect2(Vector2.ZERO, World.SANCTUARY_SIZE)
	canvas.draw_rect(floor_rect, ArtPalette.c("env_floor_lo"))
	canvas.draw_rect(floor_rect.grow(-6), ArtPalette.c("env_wall_top", 0.7), false, 2)
	for x in range(24, 640, 24):
		canvas.draw_line(Vector2(x, 10), Vector2(x, 290), ArtPalette.c("env_inlay", 0.09))
	for y in range(24, 300, 24):
		canvas.draw_line(Vector2(10, y), Vector2(630, y), ArtPalette.c("env_inlay", 0.09))
	# Amber-edged timber dais and woven runner up to its open front.
	canvas.draw_rect(Rect2(218, 88, 204, 103), ArtPalette.c("env_wood"))
	canvas.draw_rect(Rect2(218, 88, 204, 103), amber, false, 2)
	canvas.draw_rect(Rect2(289, 192, 62, 103), ArtPalette.c("env_wall", 0.65))
	for y in range(200, 286, 16):
		for x in [302, 320, 338]:
			canvas.draw_polyline(PackedVector2Array([Vector2(x-6,y), Vector2(x,y-4), Vector2(x+6,y), Vector2(x,y+4), Vector2(x-6,y)]), lavender, 1)
	# Lotus pool, pads and blossoms at the western edge.
	var pond := Vector2(110, 156)
	canvas.draw_set_transform(v.ground(pond), 0, Vector2(1, 0.52))
	canvas.draw_circle(Vector2.ZERO, 59, ArtPalette.c("env_wall_top"))
	canvas.draw_circle(Vector2.ZERO, 55, ArtPalette.c("fx_water"))
	for pad in [Vector2(-26,-4), Vector2(12,16), Vector2(28,-15)]:
		canvas.draw_circle(pad, 12, ArtPalette.c("env_leaf"))
		for petal in 5:
			canvas.draw_circle(pad + Vector2(4,0).rotated(petal * TAU / 5), 3.4, ArtPalette.c("env_paper"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var feet := v.ground(World.BIG_BAKU)
	_pendopo(canvas, feet, amber)
	var gate := v.ground(World.PORTAL)
	canvas.draw_set_transform(gate - Vector2(0,28), 0, Vector2(0.68,1))
	canvas.draw_circle(Vector2.ZERO, 32, ArtPalette.c("shadow"))
	canvas.draw_arc(Vector2.ZERO, 32, 0, TAU, 48, amber, 4, true)
	canvas.draw_arc(Vector2.ZERO, 25, t, t + PI * 1.6, 40, lavender, 2, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var resident := canvas._pose("baku", World.BIG_BAKU, 0, Vector2.RIGHT, "idle", t)
	resident.s = 1.85
	var sleeper := canvas._pose("sleeper", w.P.pos(), 0, Vector2(w.P.fx,w.P.fy), "run" if w.P.velocity.length() > 1 else "idle", t)
	if sleeper.feet.y < feet.y:
		canvas.art.draw(canvas, sleeper)
	canvas.art.draw(canvas, resident)
	if sleeper.feet.y >= feet.y:
		canvas.art.draw(canvas, sleeper)
	WorldView.draw_exit_marker(canvas, feet + Vector2(0, 18), "rest", "Big Baku", 1.0, 1.0, feet + Vector2(0, 47))
	WorldView.draw_exit_marker(canvas, gate - Vector2(0,27), "portal", "Exit")


static func _pendopo(canvas: CanvasItem, feet: Vector2, amber: Color) -> void:
	canvas.draw_set_transform(feet)
	for x in [-84, 84]:
		canvas.draw_rect(Rect2(x-3,-72,6,72), ArtPalette.c("env_wood"))
		canvas.draw_rect(Rect2(x-5,-6,10,6), amber)
		canvas.draw_circle(Vector2(x,-39), 12, ArtPalette.c("env_lamp",0.16))
		canvas.draw_circle(Vector2(x,-39), 4, ArtPalette.c("env_lamp"))
	# Steep upper joglo roof rising from a broad, lower eave.
	var eaves := PackedVector2Array([Vector2(-107,-62),Vector2(-53,-83),Vector2(53,-83),Vector2(107,-62)])
	canvas.draw_colored_polygon(eaves, ArtPalette.c("env_wall"))
	canvas.draw_line(eaves[0],eaves[3],amber,3)
	var crown := PackedVector2Array([Vector2(-58,-83),Vector2(-31,-99),Vector2(-17,-127),Vector2(17,-127),Vector2(31,-99),Vector2(58,-83)])
	canvas.draw_colored_polygon(crown, ArtPalette.c("env_wall_top"))
	canvas.draw_polyline(crown, amber, 2, true)
	canvas.draw_line(crown[0],crown[5],amber,2)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
