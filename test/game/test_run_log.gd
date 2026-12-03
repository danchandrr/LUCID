extends GutTest

var previous_path: String


func before_each() -> void:
	previous_path = RunLog.path
	RunLog.path = "user://gut_run_log_%s.json" % ResourceUID.create_id()


func after_each() -> void:
	if FileAccess.file_exists(RunLog.path):
		DirAccess.remove_absolute(RunLog.path)
	RunLog.path = previous_path


func test_record_reloads_room_stats_and_retains_lifetime_totals() -> void:
	var w := World.new(1)
	w.start()
	w.P.hp = 1
	w.hit_player()
	var death := w.run_summary()
	assert_eq(RunLog.load_log(), RunLog.empty())
	RunLog.record(death)
	assert_false(death.has("date"))
	var saved := RunLog.load_log()
	assert_eq(int(saved.runs[0].seed), 1)
	assert_true(saved.runs[0].rooms[0].died)
	assert_eq(int(saved.runs[0].rooms[0].hits), 1)
	var clear := {"result": "cleared", "death_room": 0}
	for i in RunLog.KEEP:
		RunLog.record(clear)
	saved = RunLog.load_log()
	assert_eq(saved.runs.size(), RunLog.KEEP)
	assert_eq(saved.runs.front().result, "cleared")
	assert_eq(int(saved.total), RunLog.KEEP + 1)
	assert_eq(int(saved.clears), RunLog.KEEP)
	assert_eq(int(saved.deaths["1"]), 1)
