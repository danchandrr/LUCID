extends GutTest


func test_prop_footprints_push_actors_out_and_stop_shots() -> void:
	var arena := RealmDb.get_default().arena("pursuit_square")
	for prop in arena.props:
		var center := Vector2(prop.x, prop.y)
		var radius := 6.0
		# Approach from the right, with one unit of overlap.
		var half_width: float = prop.r if Arena.is_round(prop) else prop.w / 2.0
		var contact := center + Vector2.RIGHT * (half_width + radius)
		assert_true(arena.blocks(contact - Vector2.RIGHT, radius), prop.kind)
		assert_eq(arena.push_out(contact - Vector2.RIGHT, radius), contact, prop.kind)
		assert_false(arena.blocks(contact + Vector2.RIGHT, radius), prop.kind)
		assert_false(arena.blocks(arena.push_out(center, radius), radius), prop.kind)
